import QtQuick
import Quickshell
import Quickshell.Io

Overlay {
  id: root
  property bool opened: false
  property var allEmojis: []
  property var matches: []

  visible: opened
  dialogWidth: 560
  dialogHeight: 560
  onDismissed: hide()

  Process {
    running: true
    command: ["awk", "-F# ", "/; fully-qualified/ { value=$2; sub(/ E[0-9.]+ /, \"\\t\", value); print value }", "/usr/share/unicode/emoji/emoji-test.txt"]
    stdout: StdioCollector {
      onStreamFinished: {
        var lines = text.trim().split("\n")
        var emojis = []
        for (var i = 0; i < lines.length; ++i) {
          var parts = lines[i].split("\t")
          if (parts.length < 2) continue
          emojis.push({ "emoji": parts[0], "name": parts.slice(1).join(" ") })
        }
        root.allEmojis = emojis
      }
    }
  }

  function rebuild() {
    var query = search.text.trim().toLowerCase()
    var result = []
    for (var i = 0; i < allEmojis.length; ++i) {
      var item = allEmojis[i]
      if (!query || item.name.toLowerCase().indexOf(query) >= 0) result.push(item)
    }
    matches = result
    grid.currentIndex = matches.length ? 0 : -1
    grid.positionViewAtBeginning()
  }

  onAllEmojisChanged: if (opened) rebuild()

  function openOverlay() {
    opened = true
    search.text = ""
    rebuild()
    Qt.callLater(function() { search.forceActiveFocus() })
  }

  function hide() { opened = false }
  function toggle() { opened ? hide() : openOverlay() }

  function moveSelection(direction, byPage) {
    if (grid.count === 0) return
    var columns = Math.max(1, Math.floor(grid.width / grid.cellWidth))
    var rows = byPage ? Math.max(1, Math.floor(grid.height / grid.cellHeight)) : 1
    var previousY = grid.contentY
    grid.currentIndex = Math.max(0, Math.min(grid.count - 1, grid.currentIndex + direction * columns * rows))
    if (byPage) {
      var maximumY = Math.max(0, grid.contentHeight - grid.height)
      grid.contentY = Math.max(0, Math.min(maximumY, previousY + direction * rows * grid.cellHeight))
    }
    grid.positionViewAtIndex(grid.currentIndex, GridView.Contain)
  }

  function copy(index) {
    if (index < 0 || index >= matches.length) return
    Quickshell.execDetached(["wl-copy", matches[index].emoji])
    hide()
  }

  IpcHandler {
    target: "emojis"
    function toggle(): void { root.toggle() }
  }

  Column {
    anchors.fill: parent
    anchors.margins: 14
    spacing: 10

    TextInput {
      id: search
      width: parent.width
      height: 38
      color: Theme.base0
      font.family: Theme.font
      font.pixelSize: 16
      leftPadding: 10
      verticalAlignment: TextInput.AlignVCenter
      onTextChanged: root.rebuild()
      Keys.onEscapePressed: root.hide()
      Keys.onLeftPressed: grid.currentIndex = Math.max(0, grid.currentIndex - 1)
      Keys.onRightPressed: grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 1)
      Keys.onUpPressed: function(event) { root.moveSelection(-1, Boolean(event.modifiers & Qt.ShiftModifier)) }
      Keys.onDownPressed: function(event) { root.moveSelection(1, Boolean(event.modifiers & Qt.ShiftModifier)) }
      Keys.onReturnPressed: root.copy(grid.currentIndex)
      Rectangle { anchors.fill: parent; z: -1; color: Theme.base02; radius: 6 }
    }

    GridView {
      id: grid
      width: parent.width
      height: parent.height - search.height - parent.spacing
      model: root.matches
      clip: true
      cellWidth: 58
      cellHeight: 58
      reuseItems: true
      boundsBehavior: Flickable.StopAtBounds

      delegate: Rectangle {
        required property int index
        required property var modelData
        width: grid.cellWidth
        height: grid.cellHeight
        radius: 5
        color: GridView.isCurrentItem ? Theme.base02 : "transparent"

        Text {
          anchors.centerIn: parent
          text: modelData.emoji
          font.family: "Noto Color Emoji"
          font.pixelSize: 28
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          onEntered: grid.currentIndex = index
          onClicked: root.copy(index)
        }
      }
    }
  }
}
