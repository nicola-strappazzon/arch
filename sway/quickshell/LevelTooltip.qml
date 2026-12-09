import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: root
  property string title: ""
  property real value: 0
  property bool muted: false
  property string detail: ""
  property bool hovered: false
  property bool opened: false
  property int hideDelay: 1800
  readonly property real percentage: Math.max(0, Math.min(100, value))
  property real displayedPercentage: percentage

  Behavior on displayedPercentage {
    enabled: root.opened
    NumberAnimation { id: percentageAnimation; duration: 140; easing.type: Easing.OutCubic }
  }

  visible: opened
  anchors { top: true; right: true }
  margins { top: 37; right: 5 }
  implicitWidth: 250
  implicitHeight: content.implicitHeight + 32
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  mask: Region {}

  function show() {
    if (!opened) percentageAnimation.complete()
    opened = true
    hideTimer.restart()
  }

  function hide() {
    hovered = false
    hideTimer.stop()
    opened = false
  }

  onHoveredChanged: {
    if (hovered) hideTimer.stop()
    else hideTimer.restart()
  }

  Timer {
    id: hideTimer
    interval: root.hideDelay
    onTriggered: if (!root.hovered) root.opened = false
  }

  Rectangle {
    anchors.fill: parent
    color: "#002b36"
    border.color: "#268bd2"
    border.width: 2
    radius: 8

    Column {
      id: content
      anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
      spacing: 10

      Item {
        width: parent.width
        height: heading.implicitHeight

        Text {
          id: heading
          text: root.title
          color: "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 14
        }

        Text {
          anchors.right: parent.right
          text: Math.round(root.percentage) + "%"
          color: root.muted ? "#dc322f" : "#268bd2"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 14
        }
      }

      Rectangle {
        width: parent.width
        height: 6
        radius: 3
        color: "#073642"

        Rectangle {
          width: parent.width * root.displayedPercentage / 100
          height: parent.height
          radius: 3
          color: root.muted ? "#586e75" : "#268bd2"
        }
      }

      Text {
        visible: text.length > 0
        width: parent.width
        text: root.detail
        wrapMode: Text.Wrap
        color: "#839496"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 12
      }
    }
  }
}
