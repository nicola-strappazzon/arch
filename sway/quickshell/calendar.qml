import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
  id: root
  property bool opened: false
  property date shownMonth: new Date()
  property date today: new Date()
  readonly property int year: shownMonth.getFullYear()
  readonly property int month: shownMonth.getMonth()
  readonly property int firstWeekday: (new Date(year, month, 1).getDay() + 6) % 7
  readonly property int daysInMonth: new Date(year, month + 1, 0).getDate()
  readonly property int weekCount: Math.ceil((firstWeekday + daysInMonth) / 7)
  readonly property var monthNames: [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
  ]
  readonly property var weekdayNames: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

  visible: opened
  anchors { top: true; bottom: true; left: true; right: true }
  color: "#99002b36"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  function dayAt(index) {
    var day = index - firstWeekday + 1
    return day >= 1 && day <= daysInMonth ? day : 0
  }

  function moveMonth(offset) {
    shownMonth = new Date(year, month + offset, 1)
  }

  function toggle() {
    opened = !opened
    if (opened) {
      today = new Date()
      shownMonth = today
      Qt.callLater(function() { keys.forceActiveFocus() })
    }
  }

  IpcHandler {
    target: "calendar"
    function toggle(): void { root.toggle() }
  }

  MouseArea { anchors.fill: parent; onClicked: root.opened = false }

  Rectangle {
    width: Math.min(390, root.width - 40)
    height: content.implicitHeight + 32
    anchors.centerIn: parent
    color: "#002b36"
    border.color: "#268bd2"
    border.width: 2
    radius: 8

    MouseArea { anchors.fill: parent; onClicked: function(mouse) { mouse.accepted = true } }

    Item {
      id: keys
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: root.opened = false
      Keys.onLeftPressed: root.moveMonth(-1)
      Keys.onRightPressed: root.moveMonth(1)
      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Home || event.key === Qt.Key_Space) root.shownMonth = new Date()
      }
    }

    Column {
      id: content
      anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
      spacing: 10

      Item {
        width: parent.width
        height: 38

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "‹"
          color: "#268bd2"
          font.pixelSize: 28
          MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.moveMonth(-1) }
        }

        Text {
          anchors.centerIn: parent
          text: root.monthNames[root.month] + " " + root.year
          color: "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 16
          font.bold: true
        }

        Text {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: "›"
          color: "#268bd2"
          font.pixelSize: 28
          MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: root.moveMonth(1) }
        }
      }

      Grid {
        width: parent.width
        columns: 7
        rowSpacing: 4
        columnSpacing: 4

        Repeater {
          model: root.weekdayNames
          delegate: Text {
            required property var modelData
            required property int index
            width: (parent.width - 24) / 7
            height: 28
            text: modelData
            color: "#268bd2"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
            font.bold: index >= 5
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
          }
        }

        Repeater {
          model: root.weekCount * 7
          delegate: Rectangle {
            required property int index
            readonly property int day: root.dayAt(index)
            readonly property bool isWeekend: index % 7 >= 5
            readonly property bool isToday: day > 0 && root.year === root.today.getFullYear()
              && root.month === root.today.getMonth() && day === root.today.getDate()
            width: (parent.width - 24) / 7
            height: 38
            radius: 5
            color: isToday ? "#dc322f" : "transparent"

            Text {
              anchors.centerIn: parent
              text: parent.day > 0 ? String(parent.day) : ""
              color: parent.isToday ? "#002b36" : "#839496"
              font.family: "JetBrainsMono Nerd Font"
              font.pixelSize: 13
              font.bold: parent.isWeekend || parent.isToday
            }
          }
        }
      }
    }
  }
}
