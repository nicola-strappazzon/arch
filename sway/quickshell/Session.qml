import QtQuick
import Quickshell
import Quickshell.Io

Item {
  id: root
  implicitHeight: 110
  signal dismissed()
  readonly property var actions: [
    { "label": "Lock",       "key": "l", "icon": "󰌾", "command": [Quickshell.env("HOME") + "/.config/sway/scripts/lock.sh"], "waitForExit": true },
    { "label": "Suspend",    "key": "s", "icon": "󰤄", "command": ["systemctl", "suspend"] },
    { "label": "Hibernate",  "key": "h", "icon": "󰋊", "command": ["systemctl", "hibernate"] },
    { "label": "Log out",    "key": "o", "icon": "󰍃", "command": ["swaymsg", "exit"] },
    { "label": "Restart",    "key": "r", "icon": "󰜉", "command": ["systemctl", "reboot"] },
    { "label": "Shut down",  "key": "d", "icon": "󰐥", "command": ["systemctl", "poweroff"] }
  ]

  function activate() {
    actionsView.currentIndex = 0
    Qt.callLater(function() { actionsView.forceActiveFocus() })
  }

  function run(index) {
    if (index < 0 || index >= actions.length || waiter.running) return
    var action = actions[index]
    if (action.waitForExit) {
      waiter.command = action.command
      waiter.running = true
      return
    }
    root.dismissed()
    Quickshell.execDetached(action.command)
  }

  // lock.sh returns only once the session is locked: keep the launcher up
  // until then, so the desktop does not show between the two.
  Process {
    id: waiter
    onExited: root.dismissed()
  }

  function shortcutIndex(text) {
    return actions.findIndex(function(action) { return action.key === text.toLowerCase() })
  }

  function shortcutLabel(action) {
    var index = action.label.toLowerCase().indexOf(action.key)
    return action.label.slice(0, index) + "<u>" + action.label[index] + "</u>" + action.label.slice(index + 1)
  }

  ListView {
    id: actionsView
    anchors.fill: parent
    orientation: ListView.Horizontal
    interactive: false
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: 0
    model: root.actions
    spacing: 8
    currentIndex: 0

    Keys.onEscapePressed: root.dismissed()
    Keys.onLeftPressed: currentIndex = Math.max(0, currentIndex - 1)
    Keys.onRightPressed: currentIndex = Math.min(count - 1, currentIndex + 1)
    Keys.onReturnPressed: root.run(currentIndex)
    Keys.onEnterPressed: root.run(currentIndex)
    Keys.onPressed: function(event) {
      if (event.isAutoRepeat || event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
      var index = root.shortcutIndex(event.text)
      if (index >= 0) {
        event.accepted = true
        root.run(index)
      }
    }

    delegate: Rectangle {
      required property int index
      required property var modelData
      width: (actionsView.width - actionsView.spacing * (root.actions.length - 1)) / root.actions.length
      height: actionsView.height
      radius: 5
      color: ListView.isCurrentItem ? "#073642" : "transparent"

      Column {
        anchors.centerIn: parent
        spacing: 8
        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: modelData.icon
          color: modelData.label === "Shut down" ? "#dc322f" : "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 32
        }
        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: root.shortcutLabel(modelData)
          textFormat: Text.RichText
          color: "#839496"
          font.family: "JetBrainsMono Nerd Font"
          font.pixelSize: 18
        }
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: actionsView.currentIndex = index
        onClicked: root.run(index)
      }
    }
  }
}
