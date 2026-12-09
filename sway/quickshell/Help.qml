import QtQuick

Item {
  id: root
  implicitHeight: 520
  signal dismissed()
  readonly property var shortcuts: [
    { "key": "Super+Return",          "description": "Open terminal" },
    { "key": "Super+Space / F3 / F4", "description": "Launcher: Applications" },
    { "key": "F1",                    "description": "Launcher: Help" },
    { "key": "Ctrl+Tab / Ctrl+Shift+Tab", "description": "Next / previous Launcher tab" },
    { "key": "Super+.",               "description": "Emoji selector" },
    { "key": "Super+Shift+E",         "description": "Session and power menu" },
    { "key": "Super+Shift+Q",         "description": "Close window" },
    { "key": "Super+Shift+C",         "description": "Reload Sway" },
    { "key": "Super+H/J/K/L",         "description": "Move focus with Vim keys" },
    { "key": "Super+Arrow keys",      "description": "Move focus" },
    { "key": "Super+Tab / Super+Shift+Tab", "description": "Next / previous window globally" },
    { "key": "Super+` / Super+Shift+`", "description": "Next / previous window of same app" },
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

  function activate() {
    list.currentIndex = 0
    list.positionViewAtBeginning()
    Qt.callLater(function() { list.forceActiveFocus() })
  }

  ListView {
    id: list
    anchors.fill: parent
    model: root.shortcuts
    clip: true
    currentIndex: 0
    boundsBehavior: Flickable.StopAtBounds
    keyNavigationWraps: false
    Keys.onEscapePressed: root.dismissed()

    delegate: Rectangle {
      required property int index
      required property var modelData
      width: list.width
      height: Math.max(34, keyLabel.implicitHeight + 12, description.implicitHeight + 12)
      color: ListView.isCurrentItem ? "#073642" : "transparent"
      radius: 4

      Text {
        id: keyLabel
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        width: Math.floor(parent.width * 0.44) - 20
        text: modelData.key
        wrapMode: Text.Wrap
        color: "#268bd2"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 13
      }

      Text {
        id: description
        anchors { left: parent.left; leftMargin: Math.floor(parent.width * 0.44); right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        text: modelData.description
        wrapMode: Text.Wrap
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
