// Colors (Solarized Dark, as in the bar) and sizes shared by the calculator.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
  readonly property color background: "#002b36"
  readonly property color text: "#fdf6e3"
  readonly property color result: "#eee8d5"
  readonly property color expression: "#586e75"
  readonly property color digitKey: "#073642"
  readonly property color functionKey: "#586e75"
  readonly property color operatorKey: "#cb4b16"
  readonly property color selectedKey: "#fdf6e3"

  readonly property int keySize: 52
  readonly property int columns: 4
  readonly property int rows: 5
  readonly property int spacing: 10
  readonly property int margin: 14
  readonly property int displayHeight: 104

  readonly property int keypadWidth: columns * keySize + (columns - 1) * spacing
  readonly property int keypadHeight: rows * keySize + (rows - 1) * spacing
  readonly property int windowWidth: keypadWidth + 2 * margin
  readonly property int windowHeight: displayHeight + spacing + keypadHeight + 2 * margin
}
