import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

// Lock screen: the Matrix rain, and a swaylock-style ring that shows up on
// the first key press and hides again after a while without input. Neither
// the user name nor the password length is shown. It runs as
// its own Quickshell instance, started by lock.sh, so restarting or reloading
// the main shell leaves the session locked; it quits once unlocked.
//
// If it ever dies while locked, sway keeps the session locked: switch to a
// TTY and run `swaymsg exec ~/.config/sway/scripts/lock.sh` to get it back.
ShellRoot {
  id: root
  // No live reload: editing lock.qml must never swap the lock out under a
  // locked session. The next lock.sh picks the changes up.
  settings.watchFiles: false

  property string password: ""
  property string message: ""
  property bool failed: false
  property bool prompting: false
  readonly property bool checking: pam.active

  function wake() {
    prompting = true
    idle.restart()
  }

  function clear() {
    password = ""
    message = ""
    failed = false
  }

  function submit() {
    if (checking || password.length === 0) return
    message = ""
    failed = false
    pam.start()
  }

  // Back to the plain rain after a while without input.
  Timer {
    id: idle
    interval: 10000
    onTriggered: if (!root.checking) { root.prompting = false; root.clear() }
  }

  WlSessionLock {
    id: lock
    locked: true

    WlSessionLockSurface {
      color: "black"

      MatrixRain { anchors.fill: parent }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        // A pointer that only enters the surface is not a movement.
        property point origin: Qt.point(-1, -1)
        onPositionChanged: (mouse) => {
          if (origin.x < 0) { origin = Qt.point(mouse.x, mouse.y); return }
          if (Math.abs(mouse.x - origin.x) + Math.abs(mouse.y - origin.y) > 10) root.wake()
        }
        onPressed: { root.wake(); input.forceActiveFocus() }
      }

      // swaylock-style ring: no user name and no password characters, only
      // a highlighted arc per key press and the ring's colour for the state.
      Item {
        id: ring
        anchors.centerIn: parent
        width: 140
        height: 140
        // Hidden rather than invisible: the field keeps the keyboard focus,
        // so the first key typed is already part of the password.
        opacity: root.prompting ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }

        // Arc shown for the last key: start angle, and whether it erased.
        property real hlAngle: 0
        property bool hlErase: false
        property bool hlShown: false
        property bool cleared: false

        function hit(erase) {
          hlAngle = Math.random() * 2 * Math.PI
          hlErase = erase
          hlShown = true
          cleared = false
          hlTimer.restart()
          canvas.requestPaint()
        }

        Timer {
          id: hlTimer
          interval: 400
          onTriggered: { ring.hlShown = false; ring.cleared = false; canvas.requestPaint() }
        }

        readonly property color stateColor:
          root.failed ? "#ff3b3b"
          : root.checking ? "#ccffcc"
          : cleared ? "#cb4b16"
          : "#00ff41"
        onStateColorChanged: canvas.requestPaint()

        Canvas {
          id: canvas
          anchors.fill: parent
          onPaint: {
            const ctx = getContext("2d")
            const c = width / 2
            const r = c - 4
            ctx.reset()
            ctx.beginPath()
            ctx.arc(c, c, r, 0, 2 * Math.PI)
            ctx.fillStyle = "#e6000000"
            ctx.fill()
            ctx.lineWidth = 6
            ctx.strokeStyle = ring.stateColor
            ctx.stroke()
            if (ring.hlShown && !root.checking && !root.failed) {
              ctx.beginPath()
              ctx.arc(c, c, r, ring.hlAngle, ring.hlAngle + Math.PI / 3)
              ctx.strokeStyle = ring.hlErase ? "#cb4b16" : "#ccffcc"
              ctx.stroke()
            }
          }
        }

        TextInput {
          id: input
          // Off screen in all but name: only the ring shows that keys land.
          width: 0
          height: 0
          opacity: 0
          focus: true
          echoMode: TextInput.NoEcho
          readOnly: root.checking
          text: root.password
          onTextEdited: {
            const erased = text.length < root.password.length
            root.password = text
            root.failed = false
            root.message = ""
            ring.hit(erased)
          }
          Keys.onPressed: (event) => {
            root.wake()
            if (event.key === Qt.Key_Escape) {
              root.clear()
              ring.hlShown = false
              ring.cleared = true
              hlTimer.restart()
              event.accepted = true
            }
          }
          Keys.onReturnPressed: root.submit()
          Keys.onEnterPressed: root.submit()
        }
      }

      // Only messages from PAM itself, such as faillock's; a wrong password
      // shows as a red ring.
      Text {
        anchors { top: ring.bottom; topMargin: 16; horizontalCenter: parent.horizontalCenter }
        width: 360
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        opacity: ring.opacity
        text: root.message
        color: "#ff3b3b"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 12
      }
    }
  }

  // The same PAM service as swaylock used: /etc/pam.d/login.
  PamContext {
    id: pam
    config: "login"

    onPamMessage: {
      if (pam.responseRequired) pam.respond(root.password)
      else if (pam.message.length > 0) root.message = pam.message
    }

    onCompleted: (result) => {
      root.password = ""
      if (result === PamResult.Success) {
        // Setting locked does not emit lockedChanged, so quit from here.
        lock.locked = false
        Qt.callLater(Qt.quit)
        return
      }
      root.failed = true
      root.wake()
    }

    onError: (error) => {
      root.password = ""
      root.failed = true
      root.message = "Authentication error: " + PamError.toString(error)
    }
  }

  // lock.sh waits for the compositor to confirm the lock.
  IpcHandler {
    target: "lock"
    function secure(): bool { return lock.secure }
  }
}
