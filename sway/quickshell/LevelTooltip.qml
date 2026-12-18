import QtQuick
import Quickshell

Popover {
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
  implicitWidth: 250
  implicitHeight: content.implicitHeight + 32
  mask: Region { item: root.pinned ? root.frame : null }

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
        color: Theme.base0
        font.family: Theme.font
        font.pixelSize: 14
      }

      Text {
        anchors.right: parent.right
        text: Math.round(root.percentage) + "%"
        color: root.muted ? Theme.red : Theme.blue
        font.family: Theme.font
        font.pixelSize: 14
      }
    }

    Rectangle {
      width: parent.width
      height: 6
      radius: 3
      color: Theme.base02

      Rectangle {
        width: parent.width * root.displayedPercentage / 100
        height: parent.height
        radius: 3
        color: root.muted ? Theme.base01 : Theme.blue
      }
    }

    Text {
      visible: text.length > 0
      width: parent.width
      text: root.detail
      wrapMode: Text.Wrap
      color: Theme.base0
      font.family: Theme.font
      font.pixelSize: 12
    }

    Text {
      visible: text.length > 0
      width: parent.width
      text: root.note
      wrapMode: Text.Wrap
      color: Theme.base01
      font.family: Theme.font
      font.pixelSize: 12
    }

    Rectangle {
      visible: root.showProfiles
      width: parent.width
      height: 46
      radius: 6
      color: Theme.base02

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
            readonly property bool available: root.profiles.indexOf(modelData.name) >= 0
            width: (profileRow.width - profileRow.spacing * 2) / 3
            height: profileRow.height
            radius: 4
            color: active ? Theme.blue : segmentMouse.containsMouse ? "#105a6b" : "#0b4552"
            opacity: available ? 1 : 0.35

            Column {
              anchors.centerIn: parent
              spacing: 2

              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData.icon
                color: active ? Theme.base03 : Theme.base0
                font.family: Theme.font
                font.pixelSize: 15
              }

              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData.label
                color: active ? Theme.base03 : Theme.base0
                font.family: Theme.font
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
