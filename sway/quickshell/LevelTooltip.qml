import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: root
  property string title: ""
  property real value: 0
  property bool muted: false
  property string detail: ""
  // A second, quieter line under the detail (the battery's health).
  property string note: ""
  // Opened by a click on the bar: stays until closed. Otherwise (volume keys,
  // brightness keys) it hides after hideDelay and lets clicks pass through.
  property bool pinned: false
  property bool opened: false
  property bool showProfiles: false
  property string profile: ""
  property var profiles: []
  signal profileSelected(string name)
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
  mask: Region { item: root.pinned ? frame : null }

  function show() {
    if (!opened) percentageAnimation.complete()
    opened = true
    if (pinned) hideTimer.stop()
    else hideTimer.restart()
  }

  function hide() {
    pinned = false
    hideTimer.stop()
    opened = false
  }

  Timer {
    id: hideTimer
    interval: root.hideDelay
    onTriggered: if (!root.pinned) root.opened = false
  }

  Rectangle {
    id: frame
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

      Text {
        visible: text.length > 0
        width: parent.width
        text: root.note
        wrapMode: Text.Wrap
        color: "#586e75"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 12
      }

      Rectangle {
        visible: root.showProfiles
        width: parent.width
        height: 46
        radius: 6
        color: "#073642"

        Row {
          id: profileRow
          anchors.fill: parent
          anchors.margins: 3
          spacing: 3

          Repeater {
            model: [
              { "name": "power-saver", "icon": "󰾆", "label": "Saver" },
              { "name": "balanced", "icon": "󰾅", "label": "Balanced" },
              { "name": "performance", "icon": "󰓅", "label": "Performance" }
            ]

            delegate: Rectangle {
              required property var modelData
              readonly property bool active: root.profile === modelData.name
              readonly property bool available: root.profiles.length === 0 || root.profiles.indexOf(modelData.name) >= 0
              width: (profileRow.width - profileRow.spacing * 2) / 3
              height: profileRow.height
              radius: 4
              color: active ? "#268bd2" : segmentMouse.containsMouse ? "#105a6b" : "#0b4552"
              opacity: available ? 1 : 0.35

              Column {
                anchors.centerIn: parent
                spacing: 2

                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: modelData.icon
                  color: active ? "#002b36" : "#839496"
                  font.family: "JetBrainsMono Nerd Font"
                  font.pixelSize: 15
                }

                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: modelData.label
                  color: active ? "#002b36" : "#839496"
                  font.family: "JetBrainsMono Nerd Font"
                  font.pixelSize: 10
                }
              }

              MouseArea {
                id: segmentMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: available && !active
                cursorShape: Qt.PointingHandCursor
                onClicked: root.profileSelected(modelData.name)
              }
            }
          }
        }
      }
    }
  }
}
