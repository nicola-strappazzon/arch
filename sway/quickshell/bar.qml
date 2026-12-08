import QtQuick
import Quickshell
import Quickshell.Io

Item {
  id: root
  property int focusedWorkspace: 1
  property string networkStatus: ""
  property string networkType: "offline"
  property string volumeStatus: ""
  property bool volumeMuted: false
  property string microphoneStatus: ""
  property bool microphoneMuted: false
  property string batteryStatus: ""

  Process {
    id: workspaceProbe
    command: ["bash", "-c", "swaymsg -t get_workspaces -r | jq -r '.[] | select(.focused).num'"]
    stdout: SplitParser {
      onRead: function(line) {
        var value = parseInt(String(line).trim())
        if (!isNaN(value)) root.focusedWorkspace = value
      }
    }
  }

  Process {
    id: networkProbe
    command: ["bash", "-c", "nmcli -t -f TYPE,STATE,CONNECTION device status 2>/dev/null | awk -F: '$2 == \"connected\" && ($1 == \"wifi\" || $1 == \"ethernet\") { print $1 \"\\t\" $3; found=1; exit } END { if (!found) print \"offline\\tOffline\" }'"]
    stdout: SplitParser {
      onRead: function(line) {
        var parts = String(line).trim().split("\t")
        root.networkType = parts[0] || "offline"
        root.networkStatus = parts.slice(1).join(" ") || "Offline"
      }
    }
  }

  Process {
    id: volumeProbe
    command: ["bash", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{ printf \"%d%%\\t%s\\n\", $2 * 100, /MUTED/ ? \"muted\" : \"active\" }'"]
    stdout: SplitParser {
      onRead: function(line) {
        var parts = String(line).trim().split("\t")
        root.volumeStatus = parts[0] || ""
        root.volumeMuted = parts[1] === "muted"
      }
    }
  }

  Process {
    id: microphoneProbe
    command: ["bash", "-c", "wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | awk '{ printf \"%d%%\\t%s\\n\", $2 * 100, /MUTED/ ? \"muted\" : \"active\" }'"]
    stdout: SplitParser {
      onRead: function(line) {
        var parts = String(line).trim().split("\t")
        root.microphoneStatus = parts[0] || ""
        root.microphoneMuted = parts[1] === "muted"
      }
    }
  }

  Process {
    id: batteryProbe
    command: [Quickshell.env("HOME") + "/.config/sway/scripts/battery.sh", "--percent"]
    stdout: SplitParser { onRead: function(line) { root.batteryStatus = String(line).trim() } }
  }

  Timer {
    interval: 100
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!workspaceProbe.running) workspaceProbe.running = true
  }

  Timer {
    interval: 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      if (!networkProbe.running) networkProbe.running = true
      if (!batteryProbe.running) batteryProbe.running = true
    }
  }

  Timer {
    interval: 100
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      if (!volumeProbe.running) volumeProbe.running = true
      if (!microphoneProbe.running) microphoneProbe.running = true
    }
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; left: true; right: true }
      implicitHeight: 28
      color: "#002b36"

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
            hoverEnabled: true
            onEntered: Quickshell.execDetached(["qs", "ipc", "call", "network", "open"])
            onExited: Quickshell.execDetached(["qs", "ipc", "call", "network", "hideDelayed"])
            onClicked: Quickshell.execDetached(["qs", "ipc", "call", "network", "open"])
          }
        }

        Text {
          visible: root.volumeStatus.length > 0
          text: (root.volumeMuted ? "  " : "  ") + root.volumeStatus
          color: "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 14
          transform: Translate { y: 4 }

          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            onClicked: {
              root.volumeMuted = !root.volumeMuted
              Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
            }
          }
        }

        Text {
          visible: root.microphoneStatus.length > 0
          text: (root.microphoneMuted ? "  " : "  ") + root.microphoneStatus
          color: root.microphoneMuted ? "#dc322f" : "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 14
          transform: Translate { y: 4 }

          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            onClicked: {
              root.microphoneMuted = !root.microphoneMuted
              Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"])
            }
          }
        }

        Text {
          visible: root.batteryStatus.length > 0
          text: "󰁹 " + root.batteryStatus
          color: "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 14
          transform: Translate { y: 4 }
          MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            onEntered: Quickshell.execDetached(["qs", "ipc", "call", "battery", "open"])
            onExited: Quickshell.execDetached(["qs", "ipc", "call", "battery", "hideDelayed"])
          }
        }

        Text {
          text: "󰌌"
          color: "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 16
          transform: Translate { y: 3 }
          MouseArea {
            anchors.fill: parent
            onClicked: Quickshell.execDetached(["qs", "ipc", "call", "help", "toggle"])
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
