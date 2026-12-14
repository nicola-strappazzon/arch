// Standalone calculator, launched as its own quickshell instance:
//   quickshell --path ~/.config/quickshell/calculator
//
// shell.qml   window, keyboard and layout
// Engine.qml  calculator state; the only thing that changes numbers
// logic.js    pure arithmetic and formatting
// Display.qml, Key.qml, Theme.qml  presentation
import QtQuick
import Quickshell

FloatingWindow {
  id: window

  // Keypad layout, row by row; action is what Engine.press() receives.
  readonly property var keys: [
    { action: "clear", kind: "function" },
    { action: "negate", label: "+/−", kind: "function" },
    { action: "%", kind: "function" },
    { action: "/", label: "÷", kind: "operator" },
    { action: "7" }, { action: "8" }, { action: "9" },
    { action: "*", label: "×", kind: "operator" },
    { action: "4" }, { action: "5" }, { action: "6" },
    { action: "-", label: "−", kind: "operator" },
    { action: "1" }, { action: "2" }, { action: "3" },
    { action: "+", kind: "operator" },
    { action: "0", wide: true }, { action: "." },
    { action: "=", kind: "operator" }
  ]

  // Keyboard: typed characters, then keys without text.
  readonly property var textActions: ({
    "+": "+", "-": "-", "*": "*", "x": "*", "X": "*", "/": "/",
    "%": "%", "=": "=", ".": ".", ",": ".", "c": "clear", "C": "clear"
  })
  readonly property var keyActions: {
    var map = {}
    map[Qt.Key_Return] = "="
    map[Qt.Key_Enter] = "="
    map[Qt.Key_Backspace] = "backspace"
    map[Qt.Key_Delete] = "backspace"
    map[Qt.Key_Escape] = "clear"
    return map
  }

  function actionFor(event) {
    if (/^[0-9]$/.test(event.text)) return event.text
    return textActions[event.text] || keyActions[event.key] || ""
  }

  title: "Calculator"
  implicitWidth: Theme.windowWidth
  implicitHeight: Theme.windowHeight
  minimumSize: Qt.size(Theme.windowWidth, Theme.windowHeight)
  maximumSize: Qt.size(Theme.windowWidth, Theme.windowHeight)
  color: Theme.background

  // Closing the window ends this quickshell instance.
  onVisibleChanged: if (!visible) Qt.quit()

  Engine { id: engine }

  Item {
    anchors.fill: parent
    focus: true

    Keys.onPressed: function(event) {
      if (event.modifiers & Qt.ControlModifier) {
        if (event.key === Qt.Key_C) Quickshell.execDetached(["wl-copy", engine.copyText])
        else if (event.key === Qt.Key_Q || event.key === Qt.Key_W) Qt.quit()
        else return
      } else {
        var action = window.actionFor(event)
        if (action === "") return
        engine.press(action)
      }
      event.accepted = true
    }
  }

  Column {
    anchors.fill: parent
    anchors.margins: Theme.margin
    spacing: Theme.spacing

    Display {
      width: parent.width
      expression: engine.expression
      value: engine.displayText
    }

    Flow {
      width: Theme.keypadWidth
      spacing: Theme.spacing

      Repeater {
        model: window.keys

        Key {
          required property var modelData

          label: modelData.action === "clear" ? engine.clearLabel
            : modelData.label || modelData.action
          kind: modelData.kind || "digit"
          wide: modelData.wide || false
          selected: engine.pendingOperator === modelData.action
          onClicked: engine.press(modelData.action)
        }
      }
    }
  }
}
