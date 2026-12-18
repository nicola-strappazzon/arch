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

      Canvas {
        id: rain
        anchors.fill: parent
        focus: true

        readonly property int fontSize: 16
        readonly property string glyphs:
          "アイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン0123456789"
        property var drops: []

        onPaint: {
          const ctx = getContext("2d")
          const cols = Math.ceil(width / fontSize)
          if (drops.length !== cols) {
            drops = []
            for (let i = 0; i < cols; i++) drops.push(Math.floor(Math.random() * -50))
          }

          // A translucent black layer over the last frame leaves fading trails.
          ctx.fillStyle = "rgba(0, 0, 0, 0.06)"
          ctx.fillRect(0, 0, width, height)
          ctx.font = fontSize + "px monospace"

          for (let i = 0; i < drops.length; i++) {
            const y = drops[i] * fontSize
            if (y > 0) {
              const ch = glyphs[Math.floor(Math.random() * glyphs.length)]
              ctx.fillStyle = Math.random() > 0.975 ? "#ccffcc" : "#00ff41"
              ctx.fillText(ch, i * fontSize, y)
            }
            if (y > height && Math.random() > 0.975) drops[i] = 0
            drops[i]++
          }
        }

        Timer {
          interval: 50
          running: true
          repeat: true
          onTriggered: rain.requestPaint()
        }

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
