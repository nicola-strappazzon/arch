import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Matrix "digital rain" screensaver. swayidle shows it with
// `quickshell ipc call screensaver start` and hides it on resume; any key,
// click or mouse movement also dismisses it.
Scope {
  id: root
  property bool active: false

  IpcHandler {
    target: "screensaver"
    function start(): void { root.active = true }
    function stop(): void { root.active = false }
    function active(): bool { return root.active }
  }

  Variants {
    model: root.active ? Quickshell.screens : []

    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "black"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      WlrLayershell.namespace: "screensaver"

      MatrixRain {
        anchors.fill: parent
        focus: true

        Keys.onPressed: root.active = false

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.BlankCursor
          // The compositor may report the pointer as soon as the window maps:
          // only a real movement of a few pixels dismisses the screensaver.
          property point origin: Qt.point(-1, -1)
          onPositionChanged: (mouse) => {
            if (origin.x < 0) { origin = Qt.point(mouse.x, mouse.y); return }
            if (Math.abs(mouse.x - origin.x) + Math.abs(mouse.y - origin.y) > 10)
              root.active = false
          }
          onPressed: root.active = false
        }
      }
    }
  }
}
