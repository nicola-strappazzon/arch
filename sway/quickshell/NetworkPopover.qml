import QtQuick
import Quickshell
import Quickshell.Io

Popover {
  id: root
  property bool opened
  property var info: ({})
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
  implicitWidth: 400
  implicitHeight: 228

  Process {
    id: infoProbe
    command: [Quickshell.env("HOME") + "/.config/sway/scripts/network.sh"]
    // One "key<TAB>value" line per detail.
    stdout: StdioCollector {
      onStreamFinished: {
        var next = {}
        text.trim().split("\n").forEach(function(line) {
          var parts = line.split("\t")
          if (parts.length >= 2) next[parts[0]] = parts.slice(1).join(" ")
        })
        if (Object.keys(next).length > 0) root.info = next
      }
    }
  }

  // The details (addresses, DNS, signal) come from network.sh, read only
  // while the popover is open: at once, then every 5 seconds.
  Timer {
    interval: 5000
    running: root.opened
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!infoProbe.running) infoProbe.running = true
  }

  function showPopover() {
    opened = true
  }

  function hide() {
    opened = false
  }

  Column {
    anchors.fill: parent
    anchors.margins: 18
    spacing: 4

    Text {
      text: "Network information"
      color: Theme.blue
      font.family: Theme.font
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
          color: Theme.blue
          font.family: Theme.font
          font.pixelSize: 14
        }

        Text {
          anchors.left: parent.left
          anchors.leftMargin: 160
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: modelData.value
          color: Theme.base0
          elide: Text.ElideRight
          font.family: Theme.font
          font.pixelSize: 14
        }
      }
    }
  }
}
