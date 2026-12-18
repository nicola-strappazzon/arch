import QtQuick

// The pointer over the screensaver and the lock screen: hidden, and moved()
// only once it travels a few pixels. The compositor reports the pointer as
// soon as the surface maps, which is not a movement.
MouseArea {
  id: area
  property point origin: Qt.point(-1, -1)
  signal moved()

  anchors.fill: parent
  hoverEnabled: true
  cursorShape: Qt.BlankCursor
  onPositionChanged: (mouse) => {
    if (origin.x < 0) { origin = Qt.point(mouse.x, mouse.y); return }
    if (Math.abs(mouse.x - origin.x) + Math.abs(mouse.y - origin.y) > 10) area.moved()
  }
}
