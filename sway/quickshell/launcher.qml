import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
  id: root
  property bool opened: false
  property var entries: []
  readonly property int visibleRows: Math.max(4, Math.min(7, entries.length))
  readonly property int rowHeight: 38
  readonly property int rowSpacing: 3

  visible: opened
  anchors { top: true; bottom: true; left: true; right: true }
  color: "#99002b36"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  function rebuild() {
    var query = search.text.toLowerCase()
    var values = DesktopEntries.applications.values || []
    var matches = []
    for (var i = 0; i < values.length; ++i) {
      var entry = values[i]
      if (entry.runInTerminal) continue
      var name = String(entry.name || entry.id || "")
      if (!query || name.toLowerCase().indexOf(query) >= 0)
        matches.push({ "name": name, "id": String(entry.id || "") })
    }
    matches.sort(function(a, b) { return a.name.localeCompare(b.name) })
    entries = matches
    apps.currentIndex = entries.length ? 0 : -1
    apps.positionViewAtBeginning()
  }

  function openOverlay() {
    opened = true
    search.text = ""
    rebuild()
    Qt.callLater(function() { search.forceActiveFocus() })
  }

  function hide() { opened = false }
  function toggle() { opened ? hide() : openOverlay() }

  function launch(index) {
    if (index < 0 || index >= entries.length) return
    var id = entries[index].id
    hide()
    Quickshell.execDetached(["gtk-launch", id + ".desktop"])
  }

  Connections {
    target: DesktopEntries.applications
    function onValuesChanged() {
      if (root.opened) root.rebuild()
    }
  }

  IpcHandler {
    target: "launcher"
    function toggle(): void { root.toggle() }
  }

  MouseArea { anchors.fill: parent; onClicked: root.hide() }

  Rectangle {
    width: Math.min(560, root.width - 40)
    // Margins, search field and spacing, followed by 4 to 7 result rows.
    height: Math.min(28 + 38 + 10 + root.visibleRows * root.rowHeight
      + (root.visibleRows - 1) * root.rowSpacing, root.height - 80)
    anchors.centerIn: parent
    color: "#002b36"
    border.color: "#268bd2"
    border.width: 2
    radius: 8

    MouseArea { anchors.fill: parent; onClicked: function(mouse) { mouse.accepted = true } }

    Column {
      anchors.fill: parent
      anchors.margins: 14
      spacing: 10

      TextInput {
        id: search
        width: parent.width
        height: 38
        color: "#839496"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 16
        leftPadding: 10
        verticalAlignment: TextInput.AlignVCenter
        onTextChanged: root.rebuild()
        Keys.onEscapePressed: root.hide()
        Keys.onDownPressed: apps.currentIndex = Math.min(apps.count - 1, apps.currentIndex + 1)
        Keys.onUpPressed: apps.currentIndex = Math.max(0, apps.currentIndex - 1)
        Keys.onReturnPressed: root.launch(apps.currentIndex)

        Rectangle { anchors.fill: parent; z: -1; color: "#073642"; radius: 6 }
      }

      ListView {
        id: apps
        width: parent.width
        height: parent.height - search.height - parent.spacing
        model: root.entries
        clip: true
        spacing: root.rowSpacing
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
          required property int index
          required property var modelData
          width: apps.width
          height: root.rowHeight
          radius: 4
          color: ListView.isCurrentItem ? "#073642" : "transparent"

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: modelData.name
            color: "#839496"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: apps.currentIndex = index
            onClicked: root.launch(index)
          }
        }
      }
    }
  }
}
