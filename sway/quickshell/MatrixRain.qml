import QtQuick

// Matrix "digital rain", shared by the screensaver and the lock screen.
Canvas {
  id: rain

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
    interval: 100
    running: rain.visible
    repeat: true
    onTriggered: rain.requestPaint()
  }
}
