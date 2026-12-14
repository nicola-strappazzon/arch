// Standalone calculator, launched as its own quickshell instance:
//   quickshell --path ~/.config/quickshell/calculator
import QtQuick
import Quickshell

FloatingWindow {
  id: root

  // Pending calculation: [number, operator, number, operator, ...].
  property var tokens: []
  // Number shown on the display, as typed.
  property string entry: "0"
  // Digits append to entry instead of starting a new number.
  property bool typing: false
  // Entry is the operand for the pending operator.
  property bool operandReady: false
  property string expression: ""
  property var repeat: null
  property bool error: false

  readonly property string lastOperator: tokens.length > 0 ? tokens[tokens.length - 1] : ""
  readonly property bool canClearEntry: error || (operandReady && entry !== "0")
  readonly property var symbols: ({ "+": "+", "-": "−", "*": "×", "/": "÷" })

  title: "Calculator"
  implicitWidth: 266
  implicitHeight: 442
  minimumSize: Qt.size(266, 442)
  maximumSize: Qt.size(266, 442)
  color: "#002b36"

  // Closing the window ends this quickshell instance.
  onVisibleChanged: if (!visible) Qt.quit()

  function evaluate(list) {
    // Multiplication and division first, then addition and subtraction.
    var terms = [list[0]]
    var ops = []
    for (var i = 1; i < list.length; i += 2) {
      var op = list[i]
      var value = list[i + 1]
      if (op === "*") terms[terms.length - 1] *= value
      else if (op === "/") terms[terms.length - 1] = value === 0 ? NaN : terms[terms.length - 1] / value
      else { ops.push(op); terms.push(value) }
    }
    var result = terms[0]
    for (var j = 0; j < ops.length; j++)
      result = ops[j] === "+" ? result + terms[j + 1] : result - terms[j + 1]
    return result
  }

  // Value of the trailing multiplication chain, or of everything when op is + or −.
  function partial(list, op) {
    if (op === "+" || op === "-") return evaluate(list)
    var start = 0
    for (var i = 1; i < list.length; i += 2)
      if (list[i] === "+" || list[i] === "-") start = i + 1
    return evaluate(list.slice(start))
  }

  function format(value) {
    if (!isFinite(value)) return null
    var rounded = parseFloat(value.toPrecision(12))
    var size = Math.abs(rounded)
    if (size >= 1e15 || (size !== 0 && size < 1e-9))
      return rounded.toExponential(6).replace(/\.?0+e/, "e")
    return String(rounded)
  }

  function display(text) {
    if (text.indexOf("e") >= 0) return text.replace("-", "−")
    var negative = text.charAt(0) === "-"
    var parts = (negative ? text.slice(1) : text).split(".")
    var whole = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",")
    return (negative ? "−" : "") + whole + (parts.length > 1 ? "." + parts[1] : "")
  }

  function setResult(value) {
    var text = format(value)
    if (text === null) { error = true; entry = "0" }
    else entry = text
  }

  function clearAll() {
    tokens = []
    entry = "0"
    typing = false
    operandReady = false
    expression = ""
    repeat = null
    error = false
  }

  function startEntry(text) {
    if (error) clearAll()
    if (!typing) {
      if (tokens.length === 0) expression = ""
      entry = text
      typing = true
      operandReady = true
      return true
    }
    return false
  }

  function inputDigit(digit) {
    if (startEntry(digit)) return
    if (entry.replace(/[-.]/g, "").length >= 15) return
    if (entry === "0") entry = digit
    else if (entry === "-0") entry = "-" + digit
    else entry += digit
  }

  function inputDot() {
    if (startEntry("0.")) return
    if (entry.indexOf(".") < 0) entry += "."
  }

  function inputOperator(op) {
    if (error) return
    if (!operandReady && lastOperator !== "") {
      var replaced = tokens.slice()
      replaced[replaced.length - 1] = op
      tokens = replaced
      return
    }
    var list = tokens.concat([Number(entry)])
    tokens = list.concat([op])
    expression = ""
    typing = false
    operandReady = false
    setResult(partial(list, op))
  }

  function equals() {
    if (error) return
    if (tokens.length === 0) {
      if (repeat === null) return
      var again = [Number(entry), repeat.op, repeat.value]
      expression = display(entry) + " " + symbols[repeat.op] + " " + display(format(repeat.value)) + " ="
      setResult(evaluate(again))
    } else {
      var list = tokens.concat([Number(entry)])
      repeat = { op: list[list.length - 2], value: list[list.length - 1] }
      expression = list.map(function(item, i) {
        return i % 2 ? symbols[item] : display(format(item))
      }).join(" ") + " ="
      tokens = []
      setResult(evaluate(list))
    }
    typing = false
    operandReady = true
  }

  function clearEntry() {
    if (!canClearEntry) { clearAll(); return }
    if (error) { clearAll(); return }
    entry = "0"
    typing = false
    operandReady = false
  }

  function negate() {
    if (error) return
    if (!operandReady) { entry = "-0"; typing = true; operandReady = true; return }
    entry = entry.charAt(0) === "-" ? entry.slice(1) : "-" + entry
  }

  function percent() {
    if (error) return
    var value = Number(entry)
    if (lastOperator === "+" || lastOperator === "-")
      value = evaluate(tokens.slice(0, -1)) * value / 100
    else
      value = value / 100
    setResult(value)
    typing = false
    operandReady = true
  }

  function backspace() {
    if (error) { clearAll(); return }
    if (!typing) return
    entry = entry.slice(0, -1)
    if (entry === "" || entry === "-") entry = "0"
  }

  function press(key) {
    if (key >= "0" && key <= "9") inputDigit(key)
    else if (key === ".") inputDot()
    else if (key === "=") equals()
    else if (key === "clear") clearEntry()
    else if (key === "negate") negate()
    else if (key === "%") percent()
    else inputOperator(key)
  }

  Item {
    id: keys
    anchors.fill: parent
    focus: true

    Keys.onPressed: function(event) {
      var text = event.text
      if (event.modifiers & Qt.ControlModifier) {
        if (event.key === Qt.Key_C) Quickshell.execDetached(["wl-copy", root.error ? "" : root.entry])
        else if (event.key === Qt.Key_Q || event.key === Qt.Key_W) Qt.quit()
        else return
      } else if (text >= "0" && text <= "9" && text.length === 1) root.inputDigit(text)
      else if (text === "." || text === ",") root.inputDot()
      else if (text === "+" || text === "-" || text === "*" || text === "/") root.inputOperator(text)
      else if (text === "x" || text === "X") root.inputOperator("*")
      else if (text === "%") root.percent()
      else if (text === "=" || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.equals()
      else if (event.key === Qt.Key_Backspace) root.backspace()
      else if (event.key === Qt.Key_Escape || text === "c" || text === "C") root.clearEntry()
      else if (event.key === Qt.Key_Delete) root.clearAll()
      else return
      event.accepted = true
    }
  }

  Column {
    anchors.fill: parent
    anchors.margins: 14
    spacing: 10

    Item {
      width: parent.width
      height: 104

      Text {
        anchors { left: parent.left; right: parent.right; bottom: result.top; rightMargin: 6 }
        text: root.expression
        color: "#586e75"
        font.pixelSize: 15
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideLeft
      }

      Text {
        id: result
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; rightMargin: 6 }
        height: 64
        text: root.error ? "Error" : root.display(root.entry)
        color: "#eee8d5"
        font.pixelSize: 56
        font.weight: Font.Light
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 18
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignBottom
      }
    }

    Flow {
      width: parent.width
      spacing: 10

      Repeater {
        model: [
          { key: "clear", kind: "function" }, { key: "negate", label: "+/−", kind: "function" },
          { key: "%", kind: "function" }, { key: "/", label: "÷", kind: "operator" },
          { key: "7" }, { key: "8" }, { key: "9" }, { key: "*", label: "×", kind: "operator" },
          { key: "4" }, { key: "5" }, { key: "6" }, { key: "-", label: "−", kind: "operator" },
          { key: "1" }, { key: "2" }, { key: "3" }, { key: "+", kind: "operator" },
          { key: "0", wide: true }, { key: "." }, { key: "=", kind: "operator" }
        ]

        delegate: Rectangle {
          required property var modelData
          readonly property string kind: modelData.kind || "digit"
          readonly property bool selected: kind === "operator" && modelData.key !== "="
            && !root.operandReady && root.lastOperator === modelData.key
          readonly property color base: kind === "operator" ? "#cb4b16"
            : kind === "function" ? "#586e75" : "#073642"

          width: modelData.wide ? 114 : 52
          height: 52
          radius: height / 2
          color: selected ? "#fdf6e3" : mouse.pressed ? Qt.lighter(base, 1.35) : base

          Text {
            anchors.verticalCenter: parent.verticalCenter
            x: modelData.wide ? (52 - width) / 2 : (parent.width - width) / 2
            text: modelData.key === "clear" ? (root.canClearEntry ? "C" : "AC")
              : (modelData.label || modelData.key)
            color: parent.selected ? "#cb4b16" : "#fdf6e3"
            font.pixelSize: parent.kind === "function" ? 20 : 26
          }

          MouseArea {
            id: mouse
            anchors.fill: parent
            onClicked: { root.press(modelData.key); keys.forceActiveFocus() }
          }
        }
      }
    }
  }
}
