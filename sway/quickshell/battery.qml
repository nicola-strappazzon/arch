import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
  id: root
  property bool opened
  property string status: ""

  visible: opened && status.length > 0
  anchors { top: true; right: true }
  margins { top: 37; right: 5 }
  implicitWidth: label.implicitWidth + 36
  implicitHeight: label.implicitHeight + 24
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Top

  Process {
    id: probe
    command: [Quickshell.env("HOME") + "/.config/sway/scripts/battery.sh"]
    stdout: SplitParser { onRead: function(line) { root.status = String(line).trim() } }
  }

  Timer {
    interval: 5000
    running: root.opened
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!probe.running) probe.running = true
  }

  Timer {
    id: hideTimer
    interval: 800
    onTriggered: root.opened = false
  }

  IpcHandler {
    target: "battery"
    function open(): void { hideTimer.stop(); root.opened = true }
    function hideDelayed(): void { hideTimer.restart() }
  }

  Rectangle {
    anchors.fill: parent
    color: "#002b36"
    border.color: "#268bd2"
    border.width: 2
    radius: 8

    Text {
      id: label
      anchors.centerIn: parent
      text: root.status
      color: "#839496"
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: 14
    }
  }
}
