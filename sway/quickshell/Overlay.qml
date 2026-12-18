import QtQuick
import Quickshell
import Quickshell.Wayland

// A dialog in the middle of a dimmed screen, with the keyboard: the
// launcher, the emoji picker, the calendar and the polkit prompt. A click
// outside the dialog emits dismissed(). Children go inside the dialog.
PanelWindow {
  id: overlay
  property real dialogWidth: 400
  property real dialogHeight: 300
  default property alias contents: dialog.data
  signal dismissed()

  anchors { top: true; bottom: true; left: true; right: true }
  color: Theme.dim
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  MouseArea { anchors.fill: parent; onClicked: overlay.dismissed() }

  Rectangle {
    id: dialog
    width: Math.min(overlay.dialogWidth, overlay.width - 40)
    height: Math.min(overlay.dialogHeight, overlay.height - 80)
    anchors.centerIn: parent
    color: Theme.base03
    border.color: Theme.blue
    border.width: 2
    radius: 8

    // Clicks inside the dialog do not reach the dimmed area.
    MouseArea { anchors.fill: parent }
  }
}
