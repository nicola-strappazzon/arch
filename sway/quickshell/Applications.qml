import QtQuick
import Quickshell

Item {
  id: root
  property var entries: []
  readonly property int visibleRows: Math.max(4, Math.min(7, entries.length))
  readonly property int rowHeight: 38
  readonly property int rowSpacing: 3
  implicitHeight: 38 + 10 + visibleRows * rowHeight + (visibleRows - 1) * rowSpacing
  signal dismissed()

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

  function activate() {
    search.text = ""
    rebuild()
    Qt.callLater(function() { search.forceActiveFocus() })
  }

  function launch(index) {
    if (index < 0 || index >= entries.length) return
    var id = entries[index].id
    dismissed()
    Quickshell.execDetached(["gtk-launch", id + ".desktop"])
  }

  Connections {
    target: DesktopEntries.applications
    function onValuesChanged() { root.rebuild() }
  }

  TextInput {
    id: search
    anchors { left: parent.left; right: parent.right; top: parent.top }
    height: 38
    color: "#839496"
    font.family: "JetBrainsMono Nerd Font"
    font.pixelSize: 16
    leftPadding: 10
    rightPadding: 10
    clip: true
    verticalAlignment: TextInput.AlignVCenter
    onTextChanged: root.rebuild()
    Keys.onEscapePressed: root.dismissed()
    Keys.onDownPressed: apps.currentIndex = Math.min(apps.count - 1, apps.currentIndex + 1)
    Keys.onUpPressed: apps.currentIndex = Math.max(0, apps.currentIndex - 1)
    Keys.onReturnPressed: root.launch(apps.currentIndex)
    Keys.onEnterPressed: root.launch(apps.currentIndex)

    Rectangle { anchors.fill: parent; z: -1; color: "#073642"; radius: 6 }
    Text {
      anchors.fill: parent
      leftPadding: 10
      verticalAlignment: Text.AlignVCenter
      text: "Search applications…"
      visible: search.text.length === 0
      color: "#586e75"
      font: search.font
    }
  }

  ListView {
    id: apps
    anchors { left: parent.left; right: parent.right; top: search.bottom; topMargin: 10; bottom: parent.bottom }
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
        anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
        text: modelData.name
        elide: Text.ElideRight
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

    Text {
      anchors.centerIn: parent
      visible: root.entries.length === 0
      text: "No applications found"
      color: "#586e75"
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: 14
    }
  }
}
