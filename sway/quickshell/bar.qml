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
  // Sway's own events, through its i3-compatible IPC.
  readonly property int focusedWorkspace: I3.focusedWorkspace ? I3.focusedWorkspace.number : 1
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
  readonly property string networkType: activeNetwork.type
  // The battery, from UPower's events. Its percentage is of the charge the
  // battery holds today; the firmware's own (sysfs capacity) is of its
  // design capacity, so a worn battery never reads 100% there.
  readonly property var batteryDevice: UPower.displayDevice
  readonly property bool batteryPresent: batteryDevice.ready && batteryDevice.isLaptopBattery
  // 0-100, or -1 without a battery.
  readonly property int batteryPercent: batteryPresent ? Math.round(batteryDevice.percentage * 100) : -1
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

  // PipeWire's default sink and source, followed as they change. Levels
  // are 0-100 (or more when boosted), -1 until the node is ready.
  readonly property var audioSink: Pipewire.defaultAudioSink
  readonly property var audioSource: Pipewire.defaultAudioSource
  PwObjectTracker { objects: [root.audioSink, root.audioSource] }

  function levelOf(node) { return node && node.ready && node.audio ? Math.round(node.audio.volume * 100) : -1 }
  function mutedOf(node) { return node && node.ready && node.audio ? node.audio.muted : false }
  function toggleMute(node) { if (node && node.ready && node.audio) node.audio.muted = !node.audio.muted }

  readonly property int volume: levelOf(audioSink)
  readonly property bool volumeMuted: mutedOf(audioSink)
  readonly property int microphone: levelOf(audioSource)
  readonly property bool microphoneMuted: mutedOf(audioSource)

  // A change shows the level popup; the first reading does not.
  property bool volumeSeen: false
  property bool microphoneSeen: false
  onVolumeChanged: { if (volumeSeen && volume >= 0) audioLevelChanged("volume"); volumeSeen = volume >= 0 }
  onVolumeMutedChanged: if (volumeSeen) audioLevelChanged("volume")
  onMicrophoneChanged: { if (microphoneSeen && microphone >= 0) audioLevelChanged("microphone"); microphoneSeen = microphone >= 0 }
  onMicrophoneMutedChanged: if (microphoneSeen) audioLevelChanged("microphone")

  // What the level popup shows for each kind.
  function levelInfo(kind) {
    switch (kind) {
      case "brightness": return { "title": "Brightness", "value": brightnessValue, "muted": false, "detail": "", "note": "" }
      case "volume": return { "title": "Volume", "value": volume, "muted": volumeMuted, "detail": volumeMuted ? "Muted" : "", "note": "" }
      case "microphone": return { "title": "Microphone", "value": microphone, "muted": microphoneMuted, "detail": microphoneMuted ? "Muted" : "", "note": "" }
      default: return {
        "title": batteryState === "Charging" ? "Charging" : "Battery",
        "value": batteryPercent,
        "muted": false,
        "detail": batteryDetail(),
        "note": batteryHealth >= 0 ? "Health " + batteryHealth + "%" : ""
      }
    }
  }

  function setBatteryProfile(name) {
    var index = profileNames.indexOf(name)
    if (index >= 0 && name !== batteryProfile) PowerProfiles.profile = index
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
        readonly property var info: root.levelInfo(panel.tooltipKind)
        screen: panel.screen
        title: info.title
        value: Math.max(0, info.value)
        muted: info.muted
        detail: info.detail
        note: info.note
        hideDelay: panel.tooltipKind === "brightness" ? 1000 : 1800
        showProfiles: panel.tooltipKind === "battery"
        profile: root.batteryProfile
        profiles: root.batteryProfiles
        onProfileSelected: function(name) { root.setBatteryProfile(name) }
      }

      Loader {
        id: networkTooltip
        source: "NetworkPopover.qml"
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
        spacing: 4

        Text {
          text: "󰣇"
          color: Theme.blue
          font.family: Theme.font
          font.pixelSize: 17
          leftPadding: 4
          rightPadding: 8

          MouseArea {
            anchors.fill: parent
            onClicked: Actions.launcher("applications")
          }
        }

        Repeater {
          model: 10
          delegate: Text {
            required property int index
            readonly property int workspaceNumber: index + 1
            text: "●"
            color: root.focusedWorkspace === workspaceNumber ? Theme.blue : Theme.base01
            font.pixelSize: 12
            leftPadding: 5
            rightPadding: 5
            transform: Translate { y: 2 }

            MouseArea {
              anchors.fill: parent
              onClicked: I3.dispatch("workspace number " + parent.workspaceNumber)
            }
          }
        }
      }

      Text {
        anchors.centerIn: parent
        text: Qt.formatDateTime(clock.date, "HH:mm")
        color: Theme.base0
        font.family: Theme.font
        font.pixelSize: 14

        MouseArea {
          anchors.fill: parent
          anchors.margins: -8
          onClicked: Actions.calendar()
        }
      }

      Row {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16

        Text {
          text: root.networkType === "wifi" ? "" : root.networkType === "ethernet" ? "󰈀" : "󰖪"
          color: Theme.base0
          font.family: Theme.font
          font.pixelSize: 14
          anchors.verticalCenter: parent.verticalCenter

          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            onClicked: panel.togglePopup("network")
          }
        }

        Text {
          id: volumeIcon
          visible: root.volume >= 0
          text: root.volumeMuted ? "" : ""
          color: Theme.base0
          font.family: Theme.font
          font.pixelSize: 14
          anchors.verticalCenter: parent.verticalCenter

          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
              if (mouse.button === Qt.RightButton)
                root.toggleMute(root.audioSink)
              else
                panel.togglePopup("volume")
            }
          }
        }

        Text {
          id: microphoneIcon
          visible: root.microphone >= 0
          text: root.microphoneMuted ? "" : ""
          color: root.microphoneMuted ? Theme.red : Theme.base0
          font.family: Theme.font
          font.pixelSize: 14
          anchors.verticalCenter: parent.verticalCenter

          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
              if (mouse.button === Qt.RightButton)
                root.toggleMute(root.audioSource)
              else
                panel.togglePopup("microphone")
            }
          }
        }

        // Drawn rather than a Nerd Font glyph: at this size the glyphs'
        // outline is too thin to tell 30% from full.
        Item {
          id: batteryIcon
          visible: root.batteryPercent >= 0
          readonly property real level: Math.max(0, Math.min(100, root.batteryPercent)) / 100
          readonly property color tint: root.batteryState === "Charging" ? Theme.green
                                       : root.batteryState === "Discharging" && level <= 0.15 ? Theme.red
                                       : Theme.base0
          // Same footprint as the other icons' glyphs.
          width: sizer.implicitWidth
          height: sizer.implicitHeight
          anchors.verticalCenter: parent.verticalCenter

          Text {
            id: sizer
            text: "󰁹"
            color: "transparent"
            font.family: Theme.font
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
      }
    }
  }
}
