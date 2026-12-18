import QtQuick
import Quickshell
import Quickshell.Wayland

// A panel under the right end of the bar: the level and network popovers.
// Children go inside its frame.
PanelWindow {
  id: popover
  property alias frame: frame
  default property alias contents: frame.data

  anchors { top: true; right: true }
  margins { top: Theme.barHeight + 9; right: 5 }
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay

  Rectangle {
    id: frame
    anchors.fill: parent
    color: Theme.base03
    border.color: Theme.blue
    border.width: 2
    radius: 8
  }
}
