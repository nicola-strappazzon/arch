// Round keypad button. A wide key spans two columns, with its label over
// the first one, as on the macOS calculator.
import QtQuick

Rectangle {
  id: key

  property string label
  property string kind: "digit"   // digit | function | operator
  property bool wide: false
  property bool selected: false
  signal clicked()

  readonly property color base: kind === "operator" ? Theme.operatorKey
    : kind === "function" ? Theme.functionKey
    : Theme.digitKey

  width: wide ? 2 * Theme.keySize + Theme.spacing : Theme.keySize
  height: Theme.keySize
  radius: height / 2
  color: selected ? Theme.selectedKey : mouse.pressed ? Qt.lighter(base, 1.35) : base

  Text {
    x: (Theme.keySize - width) / 2
    anchors.verticalCenter: parent.verticalCenter
    text: key.label
    color: key.selected ? Theme.operatorKey : Theme.text
    font.pixelSize: key.kind === "function" ? 20 : 26
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    onClicked: key.clicked()
  }
}
