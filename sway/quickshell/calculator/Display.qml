// Result line, with the last calculation in small text above it.
import QtQuick

Item {
  property string expression
  property string value

  implicitHeight: Theme.displayHeight

  Text {
    anchors { left: parent.left; right: parent.right; bottom: result.top; rightMargin: 6 }
    text: parent.expression
    color: Theme.expression
    font.pixelSize: 15
    horizontalAlignment: Text.AlignRight
    elide: Text.ElideLeft
  }

  Text {
    id: result
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; rightMargin: 6 }
    height: 64
    text: parent.value
    color: Theme.result
    font.pixelSize: 56
    font.weight: Font.Light
    // Long numbers shrink to fit instead of being cut.
    fontSizeMode: Text.HorizontalFit
    minimumPixelSize: 18
    horizontalAlignment: Text.AlignRight
    verticalAlignment: Text.AlignBottom
  }
}
