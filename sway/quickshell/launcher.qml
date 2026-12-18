import QtQuick
import Quickshell
import Quickshell.Io

Overlay {
  id: root
  property bool opened: false
  property int activeTab: 0
  readonly property var tabs: [
    { "id": "applications", "label": "Applications", "source": "Applications.qml" },
    { "id": "update", "label": "Update", "source": "Update.qml" },
    { "id": "session", "label": "Session", "source": "Session.qml" },
    { "id": "help", "label": "Help", "source": "Help.qml" }
  ]

  visible: opened
  dialogWidth: 760
  dialogHeight: 28 + header.height + 14 + (content.item ? content.item.implicitHeight : 0)
  onDismissed: hide()

  function selectTab(index) {
    if (index < 0 || index >= tabs.length) return
    var unchanged = activeTab === index
    activeTab = index
    if (unchanged && content.item && opened) content.item.activate()
  }

  function openTab(tab) {
    var index = tabs.findIndex(function(entry) { return entry.id === tab })
    if (index < 0) return
    opened = true
    selectTab(index)
  }

  function hide() { opened = false }

  function toggleTab(tab) {
    if (opened && tabs[activeTab].id === tab) hide()
    else openTab(tab)
  }

  IpcHandler {
    target: "launcher"
    function isOpen(): bool { return root.opened }
    function toggle(): void { root.toggleTab("applications") }
    function activate(tab: string): void { root.toggleTab(tab) }
  }

  Connections {
    target: Actions
    function onLauncher(tab) { root.toggleTab(tab) }
  }

  // Super+Shift+E.
  IpcHandler {
    target: "power"
    function toggle(): void { root.toggleTab("session") }
  }

  FocusScope {
    anchors.fill: parent
    anchors.margins: 14
    focus: true
    Keys.onEscapePressed: root.hide()
    Keys.onPressed: function(event) {
      if ((event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) && (event.modifiers & Qt.ControlModifier)) {
        var step = event.modifiers & Qt.ShiftModifier ? -1 : 1
        root.selectTab((root.activeTab + step + root.tabs.length) % root.tabs.length)
        event.accepted = true
      }
    }

    Item {
      id: header
      anchors { left: parent.left; right: parent.right; top: parent.top }
      height: 34

      Row {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        spacing: 8

        Repeater {
          model: root.tabs
          delegate: Rectangle {
            required property int index
            required property var modelData
            width: tabLabel.implicitWidth + 24
            height: header.height
            radius: 5
            color: root.activeTab === index ? Theme.base02 : "transparent"

            Text {
              id: tabLabel
              anchors.centerIn: parent
              text: modelData.label
              color: root.activeTab === index ? Theme.blue : Theme.base0
              font.family: Theme.font
              font.pixelSize: 14
            }

            Rectangle {
              anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 12; rightMargin: 12 }
              height: 2
              visible: root.activeTab === index
              color: Theme.blue
            }

            MouseArea { anchors.fill: parent; onClicked: root.selectTab(index) }
          }
        }
      }
    }

    Loader {
      id: content
      anchors { left: parent.left; right: parent.right; top: header.bottom; topMargin: 14; bottom: parent.bottom }
      source: root.tabs[root.activeTab].source
      onLoaded: if (root.opened) item.activate()
    }

    Connections {
      target: content.item
      function onDismissed() { root.hide() }
    }
  }
}
