import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
  id: root
  property bool opened
  property var info: ({})
  property var pendingInfo: ({})
  readonly property var rows: [
    { "label": "Connection",     "value": info.connection || "—" },
    { "label": "Type",           "value": info.type || "—" },
    { "label": "Interface",      "value": info.interfaceName || "—" },
    { "label": "IP address",     "value": info.ip || "—" },
    { "label": "MAC address",    "value": info.mac || "—" },
    { "label": "Gateway",        "value": info.gateway || "—" },
    { "label": "DNS",            "value": info.dns || "—" },
    { "label": info.type === "wifi" ? "Signal quality" : "Link speed",
      "value": info.quality || "—" }
  ]

  visible: opened
  anchors { top: true; right: true }
  margins { top: 37; right: 5 }
  implicitWidth: 400
  implicitHeight: 228
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Top

  Process {
    id: infoProbe
    command: [Quickshell.env("HOME") + "/.config/sway/scripts/network.sh"]
    stdout: SplitParser {
      onRead: function(line) {
        var parts = String(line).trim().split("\t")
        if (parts.length < 2) return
        var next = Object.assign({}, root.pendingInfo)
        next[parts[0]] = parts.slice(1).join(" ")
        root.pendingInfo = next
      }
    }
    onRunningChanged: {
      if (running) root.pendingInfo = ({})
      else if (Object.keys(root.pendingInfo).length > 0) root.info = root.pendingInfo
    }
  }

  Timer {
    interval: 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!infoProbe.running) infoProbe.running = true
  }

  Timer {
    id: hideTimer
    interval: 800
    onTriggered: root.opened = false
  }

  function showPopover() {
    hideTimer.stop()
    opened = true
  }

  function hideDelayed() {
    hideTimer.restart()
  }

  IpcHandler {
    target: "network"
    function open(): void { root.showPopover() }
    function hideDelayed(): void { root.hideDelayed() }
  }

  Rectangle {
    anchors.fill: parent
    color: "#002b36"
    border.color: "#268bd2"
    border.width: 2
    radius: 8

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      onEntered: hideTimer.stop()
      onExited: root.hideDelayed()
    }

    Column {
      anchors.fill: parent
      anchors.margins: 18
      spacing: 4

      Text {
        text: "Network information"
        color: "#268bd2"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 18
        font.bold: true
      }

      Repeater {
        model: root.rows
        delegate: Item {
          required property var modelData
          width: parent.width
          height: 16

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 150
            text: modelData.label
            color: "#268bd2"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 160
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.value
            color: "#839496"
            elide: Text.ElideRight
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
          }
        }
      }
    }
  }
}
