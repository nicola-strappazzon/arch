import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.I3
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Item {
  id: root
  property int focusedWorkspace: 1
  // The connection shown in the bar, from NetworkManager's own events: a
  // wired one first, then wifi. Its name is the wifi network or the wired
  // connection, else the interface.
  readonly property var activeNetwork: {
    var wired = null
    var wifi = null
    var devices = Networking.devices.values
    for (var i = 0; i < devices.length; i++) {
      var device = devices[i]
      if (!device.connected) continue
      if (device.type === DeviceType.Wired && !wired) wired = device
      else if (device.type === DeviceType.Wifi && !wifi) wifi = device
    }
    var active = wired || wifi
    if (!active) return { "type": "offline", "name": "Offline" }
    var name = ""
    if (active === wired) {
      if (active.network) name = active.network.name
    } else {
      var networks = active.networks.values
      for (var j = 0; j < networks.length; j++)
        if (networks[j].connected) { name = networks[j].name; break }
    }
    return { "type": active === wired ? "ethernet" : "wifi", "name": name || active.name }
  }
  readonly property string networkStatus: activeNetwork.name
  readonly property string networkType: activeNetwork.type
  property string volumeStatus: ""
  property bool volumeMuted: false
  property string microphoneStatus: ""
  property bool microphoneMuted: false
  // The battery, from UPower's events. Its percentage is of the charge the
  // battery holds today; the firmware's own (sysfs capacity) is of its
  // design capacity, so a worn battery never reads 100% there.
  readonly property var batteryDevice: UPower.displayDevice
  readonly property bool batteryPresent: batteryDevice.ready && batteryDevice.isLaptopBattery
  readonly property string batteryStatus: batteryPresent ? Math.round(batteryDevice.percentage * 100) + "%" : ""
  readonly property string batteryState: {
    switch (batteryDevice.state) {
      case UPowerDeviceState.Charging: return "Charging"
      case UPowerDeviceState.Discharging: return "Discharging"
      case UPowerDeviceState.FullyCharged: return "Full"
      case UPowerDeviceState.PendingCharge: return "Plugged"
      default: return ""
    }
  }
  readonly property int batteryMinutes: {
    var seconds = batteryState === "Charging" ? batteryDevice.timeToFull
                : batteryState === "Discharging" ? batteryDevice.timeToEmpty : 0
    return seconds > 0 ? Math.round(seconds / 60) : -1
  }
  // Health is reported by the battery itself, not by the display device.
  readonly property int batteryHealth: {
    var devices = UPower.devices.values
    for (var i = 0; i < devices.length; i++)
      if (devices[i].isLaptopBattery && devices[i].healthSupported) return Math.round(devices[i].healthPercentage)
    return -1
  }

  // power-profiles-daemon, through UPower's PowerProfiles.
  readonly property var profileNames: ["power-saver", "balanced", "performance"]
  readonly property string batteryProfile: profileNames[PowerProfiles.profile] || ""
  readonly property var batteryProfiles: PowerProfiles.hasPerformanceProfile ? profileNames : profileNames.slice(0, 2)
  property real brightnessValue: 0
  signal audioLevelChanged(string kind)
  signal brightnessLevelChanged()

  function batteryDetail() {
    if (batteryState === "Full") return "Fully charged"
    if (batteryState === "Plugged") return "Plugged in, not charging"
    if (batteryMinutes < 0)
      return batteryState === "Charging" ? "Charging · estimating time" : "Time remaining unavailable"
    var hours = Math.floor(batteryMinutes / 60)
    var time = hours > 0 ? hours + " h " + String(batteryMinutes % 60).padStart(2, "0") + " min" : batteryMinutes + " min"
    return time + (batteryState === "Charging" ? " until full" : " remaining")
  }

  // Sway's own events, through its i3-compatible IPC: no polling.
  function readWorkspace() {
    if (I3.focusedWorkspace) focusedWorkspace = I3.focusedWorkspace.number
  }

  Connections {
    target: I3
    function onFocusedWorkspaceChanged() { root.readWorkspace() }
  }

  // PipeWire's default sink and source, followed as they change.
  readonly property var audioSink: Pipewire.defaultAudioSink
  readonly property var audioSource: Pipewire.defaultAudioSource
  PwObjectTracker { objects: [root.audioSink, root.audioSource] }

  // Show the level popup on a change, not when first read.
  function readAudio(kind) {
    var node = kind === "volume" ? audioSink : audioSource
    var ready = node && node.ready && node.audio
    var status = ready ? Math.round(node.audio.volume * 100) + "%" : ""
    var muted = ready ? node.audio.muted : false
    if (kind === "volume") {
      var changed = volumeStatus.length > 0 && status.length > 0 && (status !== volumeStatus || muted !== volumeMuted)
      volumeStatus = status
      volumeMuted = muted
    } else {
      changed = microphoneStatus.length > 0 && status.length > 0 && (status !== microphoneStatus || muted !== microphoneMuted)
      microphoneStatus = status
      microphoneMuted = muted
    }
    if (changed) audioLevelChanged(kind)
  }

  onAudioSinkChanged: readAudio("volume")
  onAudioSourceChanged: readAudio("microphone")

  Connections {
    target: root.audioSink
    function onReadyChanged() { root.readAudio("volume") }
  }
  Connections {
    target: root.audioSink ? root.audioSink.audio : null
    function onVolumesChanged() { root.readAudio("volume") }
    function onMutedChanged() { root.readAudio("volume") }
  }
  Connections {
    target: root.audioSource
    function onReadyChanged() { root.readAudio("microphone") }
  }
  Connections {
    target: root.audioSource ? root.audioSource.audio : null
    function onVolumesChanged() { root.readAudio("microphone") }
    function onMutedChanged() { root.readAudio("microphone") }
  }

  function setBatteryProfile(name) {
    var index = profileNames.indexOf(name)
    if (index >= 0 && name !== batteryProfile) PowerProfiles.profile = index
  }

  Component.onCompleted: {
    readWorkspace()
    readAudio("volume")
    readAudio("microphone")
  }

  Process {
    id: brightnessProbe
    command: ["brightnessctl", "--class=backlight", "--machine-readable"]
    stdout: SplitParser {
      onRead: function(line) {
        var value = parseFloat(String(line).split(",")[3])
        if (isNaN(value)) return
        root.brightnessValue = value
        root.brightnessLevelChanged()
      }
    }
  }

  IpcHandler {
    target: "brightness"
    function display(): void { if (!brightnessProbe.running) brightnessProbe.running = true }
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
      id: panel
      required property var modelData
      property string tooltipKind: "volume"
      // The tooltip opened by a click ("network", "volume", "microphone",
      // "battery"), or "" when none is. It stays until clicked again.
      property string openKind: ""
      screen: modelData

      function showLevel(kind, pinned) {
        if (tooltipKind !== kind) levelTooltip.hide()
        tooltipKind = kind
        var icon = kind === "volume" ? volumeIcon : kind === "microphone" ? microphoneIcon : batteryIcon
        var position = kind === "brightness" ? { x: panel.width / 2 } : icon.mapToItem(panel.contentItem, icon.width / 2, 0)
        levelTooltip.margins.right = Math.max(5, Math.min(panel.width - levelTooltip.implicitWidth - 5,
                                                        panel.width - position.x - levelTooltip.implicitWidth / 2))
        levelTooltip.pinned = pinned
        levelTooltip.show()
      }

      function closePopup() {
        openKind = ""
        if (networkTooltip.item) networkTooltip.item.hide()
        levelTooltip.hide()
      }

      function togglePopup(kind) {
        var wasOpen = openKind === kind
        closePopup()
        if (wasOpen) return
        openKind = kind
        if (kind === "network") {
          if (networkTooltip.item) networkTooltip.item.showPopover()
        } else {
          showLevel(kind, true)
        }
      }

      // Key-driven changes flash the tooltip briefly, unless one is open by click.
      Connections {
        target: root
        function onAudioLevelChanged(kind) { if (panel.openKind === "") panel.showLevel(kind, false) }
        function onBrightnessLevelChanged() { if (panel.openKind === "") panel.showLevel("brightness", false) }
      }

      LevelTooltip {
        id: levelTooltip
        screen: panel.screen
        title: panel.tooltipKind === "brightness" ? "Brightness" : panel.tooltipKind === "volume" ? "Volume" : panel.tooltipKind === "microphone" ? "Microphone" : root.batteryState === "Charging" ? "Charging" : "Battery"
        value: panel.tooltipKind === "brightness" ? root.brightnessValue : parseInt(panel.tooltipKind === "volume" ? root.volumeStatus : panel.tooltipKind === "microphone" ? root.microphoneStatus : root.batteryStatus) || 0
        hideDelay: panel.tooltipKind === "brightness" ? 1000 : 1800
        muted: panel.tooltipKind === "volume" ? root.volumeMuted : panel.tooltipKind === "microphone" ? root.microphoneMuted : false
        detail: panel.tooltipKind === "battery" ? root.batteryDetail() : muted ? "Muted" : ""
        note: panel.tooltipKind === "battery" && root.batteryHealth >= 0 ? "Health " + root.batteryHealth + "%" : ""
        showProfiles: panel.tooltipKind === "battery" && root.batteryProfile.length > 0
        profile: root.batteryProfile
        profiles: root.batteryProfiles
        onProfileSelected: function(name) { root.setBatteryProfile(name) }
      }

      Loader {
        id: networkTooltip
        source: "network.qml"
        onLoaded: item.screen = panel.screen
      }

      // While a tooltip is open by click, a click anywhere below the bar or Escape
      // closes it. The bar stays outside, so its icons still switch tooltips, and
      // the tooltips sit above this layer, so they stay usable.
      PanelWindow {
        screen: panel.screen
        visible: panel.openKind !== ""
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: if (visible) Qt.callLater(function() { dismissKeys.forceActiveFocus() })

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          onPressed: panel.closePopup()
        }

        Item {
          id: dismissKeys
          anchors.fill: parent
          focus: true
          Keys.onEscapePressed: panel.closePopup()
        }
      }

      anchors { top: true; left: true; right: true }
      implicitHeight: 28
      color: "#e6002b36"

      Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color: "#001f27"
        z: 1
      }

      Row {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 1
        spacing: 4

        Text {
          text: "󰣇"
          color: "#268bd2"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 17
          leftPadding: 4
          rightPadding: 8

          MouseArea {
            anchors.fill: parent
            onClicked: Quickshell.execDetached(["qs", "ipc", "call", "launcher", "toggle"])
          }
        }

        Repeater {
          model: 10
          delegate: Text {
            required property int index
            readonly property int workspaceNumber: index + 1
            text: "●"
            color: root.focusedWorkspace === workspaceNumber ? "#268bd2" : "#586e75"
            font.pixelSize: 12
            leftPadding: 5
            rightPadding: 5
            transform: Translate { y: 2 }

            MouseArea {
              anchors.fill: parent
              onClicked: {
                root.focusedWorkspace = parent.workspaceNumber
                Quickshell.execDetached(["swaymsg", "workspace", "number", String(parent.workspaceNumber)])
              }
            }
          }
        }
      }

      Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 1
        text: Qt.formatDateTime(clock.date, "HH:mm")
        color: "#839496"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 14

        MouseArea {
          anchors.fill: parent
          anchors.margins: -8
          onClicked: Quickshell.execDetached(["qs", "ipc", "call", "calendar", "toggle"])
        }
      }

      Row {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 3
        spacing: 16

        Text {
          visible: root.networkStatus.length > 0
          text: (root.networkType === "wifi" ? "  " : root.networkType === "ethernet" ? "󰈀 " : "󰖪 ").trim()
          color: "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 14
          transform: Translate { y: 4 }

          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            onClicked: panel.togglePopup("network")
          }
        }

        Text {
          id: volumeIcon
          visible: root.volumeStatus.length > 0
          text: root.volumeMuted ? "" : ""
          color: "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 14
          transform: Translate { y: 4 }

          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
              if (mouse.button === Qt.RightButton)
                Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
              else
                panel.togglePopup("volume")
            }
          }
        }

        Text {
          id: microphoneIcon
          visible: root.microphoneStatus.length > 0
          text: root.microphoneMuted ? "" : ""
          color: root.microphoneMuted ? "#dc322f" : "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 14
          transform: Translate { y: 4 }

          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
              if (mouse.button === Qt.RightButton)
                Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"])
              else
                panel.togglePopup("microphone")
            }
          }
        }

        // Drawn rather than a Nerd Font glyph: at this size the glyphs'
        // outline is too thin to tell 30% from full.
        Item {
          id: batteryIcon
          visible: root.batteryStatus.length > 0
          readonly property real level: Math.max(0, Math.min(100, parseInt(root.batteryStatus) || 0)) / 100
          readonly property color tint: root.batteryState === "Charging" ? "#859900"
                                       : root.batteryState === "Discharging" && level <= 0.15 ? "#dc322f"
                                       : "#839496"
          // Same footprint as the other icons' glyphs.
          width: sizer.implicitWidth
          height: sizer.implicitHeight
          transform: Translate { y: 4 }

          Text {
            id: sizer
            text: "󰁹"
            color: "transparent"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
          }

          Rectangle {
            id: cap
            anchors { horizontalCenter: body.horizontalCenter; bottom: body.top }
            width: 4
            height: 2
            color: batteryIcon.tint
          }

          Rectangle {
            id: body
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1
            width: 8
            height: 12
            radius: 1.5
            color: "transparent"
            border.color: batteryIcon.tint
            border.width: 1.5

            Rectangle {
              anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2.5 }
              height: (parent.height - 5) * batteryIcon.level
              color: batteryIcon.tint
            }
          }

          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            onClicked: panel.togglePopup("battery")
          }
        }

        Text {
          text: "⏻"
          color: "#dc322f"
          font.pixelSize: 18
          MouseArea {
            anchors.fill: parent
            onClicked: Quickshell.execDetached(["qs", "ipc", "call", "power", "toggle"])
          }
        }
      }
    }
  }
}
