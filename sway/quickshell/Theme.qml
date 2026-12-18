pragma Singleton

import QtQuick
import Quickshell

// Colours (Solarized Dark) and the font shared by the whole shell. The
// calculator, its own Quickshell instance, has its own Theme.qml.
Singleton {
  readonly property color base03: "#002b36"   // window background
  readonly property color base02: "#073642"   // fields, selection
  readonly property color base01: "#586e75"   // placeholders, disabled
  readonly property color base0: "#839496"    // text
  readonly property color base1: "#93a1a1"    // emphasised text
  readonly property color blue: "#268bd2"     // accent, borders
  readonly property color red: "#dc322f"
  readonly property color green: "#859900"
  readonly property color dim: "#99002b36"    // behind a dialog
  readonly property color terminal: "#00212b" // the update log

  readonly property string font: "JetBrainsMono Nerd Font"

  readonly property int barHeight: 28
}
