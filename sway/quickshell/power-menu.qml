import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
  id: root
  property bool opened: false
  readonly property var actions: [
    { "label": "Lock",       "key": "l", "icon": "󰌾", "command": [Quickshell.env("HOME") + "/.config/sway/scripts/lock.sh"] },
    { "label": "Suspend",    "key": "s", "icon": "󰤄", "command": ["systemctl", "suspend"] },
    { "label": "Hibernate",  "key": "h", "icon": "󰋊", "command": ["systemctl", "hibernate"] },
    { "label": "Log out",    "key": "o", "icon": "󰍃", "command": ["swaymsg", "exit"] },
    { "label": "Restart",    "key": "r", "icon": "󰜉", "command": ["systemctl", "reboot"] },
    { "label": "Shut down",  "key": "d", "icon": "󰐥", "command": ["systemctl", "poweroff"] }
  ]

  visible: opened
  anchors { top: true; bottom: true; left: true; right: true }
  color: "#99002b36"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  function toggle() {
    opened = !opened
    if (opened) Qt.callLater(function() { keys.forceActiveFocus() })
  }

  function run(index) {
    if (index < 0 || index >= actions.length) return
    var command = actions[index].command
    opened = false
    Quickshell.execDetached(command)
  }

  function shortcutIndex(text) {
    return actions.findIndex(function(action) { return action.key === text.toLowerCase() })
  }

  function shortcutLabel(action) {
    var index = action.label.toLowerCase().indexOf(action.key)
    return action.label.slice(0, index) + "<u>" + action.label[index] + "</u>" + action.label.slice(index + 1)
  }

  IpcHandler {
    target: "power"
    function toggle(): void { root.toggle() }
  }

  MouseArea { anchors.fill: parent; onClicked: root.opened = false }

  Rectangle {
    width: actionsView.count * 110 + (actionsView.count - 1) * actionsView.spacing + 32
    height: 128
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
      Keys.onLeftPressed: actionsView.currentIndex = Math.max(0, actionsView.currentIndex - 1)
      Keys.onRightPressed: actionsView.currentIndex = Math.min(actionsView.count - 1, actionsView.currentIndex + 1)
      Keys.onReturnPressed: root.run(actionsView.currentIndex)
      Keys.onEnterPressed: root.run(actionsView.currentIndex)
      Keys.onPressed: function(event) {
        if (event.isAutoRepeat || event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
        var index = root.shortcutIndex(event.text)
        if (index >= 0) {
          event.accepted = true
          root.run(index)
        }
      }
    }

    ListView {
      id: actionsView
      anchors.fill: parent
      anchors.margins: 16
      orientation: ListView.Horizontal
      interactive: false
      boundsBehavior: Flickable.StopAtBounds
      highlightMoveDuration: 0
      model: root.actions
      spacing: 8
      currentIndex: 0

      delegate: Rectangle {
        required property int index
        required property var modelData
        width: 110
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
}
