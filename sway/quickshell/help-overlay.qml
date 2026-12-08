import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
  id: root
  property bool opened: false
  readonly property var shortcuts: [
    { "key": "Super+Return",          "description": "Open terminal" },
    { "key": "Super+Space / F3 / F4", "description": "Application launcher" },
    { "key": "F1",                    "description": "Show this help" },
    { "key": "Super+.",               "description": "Emoji selector" },
    { "key": "Super+Shift+E",         "description": "Session and power menu" },
    { "key": "Super+Shift+Q",         "description": "Close window" },
    { "key": "Super+Shift+C",         "description": "Reload Sway" },
    { "key": "Super+H/J/K/L",         "description": "Move focus with Vim keys" },
    { "key": "Super+Arrow keys",      "description": "Move focus" },
    { "key": "Super+Shift+H/J/K/L",   "description": "Reorder windows in this workspace" },
    { "key": "Super+Shift+Arrows",    "description": "Reorder windows in this workspace" },
    { "key": "Super+[1-0]",           "description": "Go to workspace" },
    { "key": "Super+Shift+[1-0]",     "description": "Send window to another workspace" },
    { "key": "Super+B / Super+Shift+V", "description": "Next window: right / below" },
    { "key": "Super+Shift+S",         "description": "Stacking layout" },
    { "key": "Super+Shift+W",         "description": "Tabbed layout" },
    { "key": "Super+E",               "description": "Toggle split layout" },
    { "key": "Super+Shift+F",         "description": "Toggle fullscreen" },
    { "key": "Super+Shift+Space",     "description": "Toggle floating" },
    { "key": "Super+Shift+A",         "description": "Focus parent container" },
    { "key": "Super+Shift+-",         "description": "Send window to scratchpad" },
    { "key": "Super+-",               "description": "Show scratchpad" },
    { "key": "Super+Shift+R",         "description": "Resize mode" },
    { "key": "H/J/K/L or Arrows",     "description": "Resize in resize mode" },
    { "key": "Return / Escape",       "description": "Leave resize mode" },
    { "key": "Imp Pt",                "description": "Take screenshot" },
    { "key": "Super+Shift+P",         "description": "Take screenshot" },
    { "key": "Super+Shift+O",         "description": "Select screen region" },
    { "key": "Brightness keys",       "description": "Change screen brightness" },
    { "key": "Keyboard light keys",   "description": "Change keyboard brightness" },
    { "key": "Volume up/down",        "description": "Change output volume" },
    { "key": "Volume mute",           "description": "Toggle output mute" },
    { "key": "Microphone mute",       "description": "Toggle microphone mute" },
    { "key": "Shift+Volume mute",     "description": "Toggle microphone mute" },
    { "key": "Shift+Volume up/down",  "description": "Change microphone volume" },
    { "key": "Media play",            "description": "Play or pause media" },
    { "key": "Media next/previous",   "description": "Change media track" }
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

  IpcHandler {
    target: "help"
    function toggle(): void { root.toggle() }
  }

  MouseArea { anchors.fill: parent; onClicked: root.opened = false }

  Rectangle {
    width: Math.min(620, root.width - 40)
    height: Math.min(650, root.height - 80)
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
      Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
      Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
    }

    Column {
      anchors.fill: parent
      anchors.margins: 16
      spacing: 12

      Text {
        id: helpTitle
        text: "Keyboard shortcuts"
        color: "#268bd2"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 18
        font.bold: true
      }

      Text {
        id: helpNote
        width: parent.width
        text: "Split sets the direction for the next window you open. Move reorders existing windows; with one window, no change is visible. Close Help with Escape before trying these shortcuts."
        color: "#839496"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 12
        wrapMode: Text.WordWrap
      }

      ListView {
        id: list
        width: parent.width
        height: parent.height - helpTitle.height - helpNote.height - 2 * parent.spacing
        model: root.shortcuts
        clip: true
        currentIndex: 0

        delegate: Rectangle {
          required property int index
          required property var modelData
          width: list.width
          height: 34
          color: ListView.isCurrentItem ? "#073642" : "transparent"
          radius: 4

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 230
            text: modelData.key
            color: "#268bd2"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 250
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.description
            color: "#839496"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: list.currentIndex = index
          }
        }
      }
    }
  }
}
