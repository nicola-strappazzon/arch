// Calculator state machine. The UI only calls press(action) and reads the
// readonly properties; all arithmetic lives in logic.js.
//
// Actions: "0"-"9", ".", "+", "-", "*", "/", "=", "%", "negate", "clear",
// "backspace".
import QtQuick
import "logic.js" as Logic

QtObject {
  // Pending calculation, always ending with an operator: [2, "+", 3, "*"].
  property var tokens: []
  // Current number as typed, without grouping: "-1234.5".
  property string entry: "0"
  // waiting: entry is a preview, the next digit starts a new number.
  // typing:  digits are appended to entry.
  // value:   entry is a finished value (result or percentage).
  property string phase: "waiting"
  property string expression: ""
  property var repeat: null
  property bool error: false

  readonly property string lastOperator: tokens.length > 0 ? tokens[tokens.length - 1] : ""
  readonly property string pendingOperator: phase === "waiting" ? lastOperator : ""
  readonly property bool canClearEntry: error || (phase !== "waiting" && entry !== "0")
  readonly property string clearLabel: canClearEntry ? "C" : "AC"
  readonly property string displayText: error ? "Error" : Logic.group(entry)
  readonly property string copyText: error ? "" : entry

  function press(action) {
    switch (action) {
    case ".": inputDot(); break
    case "+": case "-": case "*": case "/": inputOperator(action); break
    case "=": equals(); break
    case "%": percent(); break
    case "negate": negate(); break
    case "clear": clearEntry(); break
    case "backspace": backspace(); break
    default: if (/^[0-9]$/.test(action)) inputDigit(action)
    }
  }

  function reset() {
    tokens = []
    entry = "0"
    phase = "waiting"
    expression = ""
    repeat = null
    error = false
  }

  function setResult(value) {
    var text = Logic.format(value)
    error = text === null
    entry = error ? "0" : text
    phase = "value"
  }

  // Starts a new number unless one is being typed; returns true if it did.
  function beginEntry(text) {
    if (error) reset()
    if (phase === "typing") return false
    if (tokens.length === 0) expression = ""
    entry = text
    phase = "typing"
    return true
  }

  function inputDigit(digit) {
    if (beginEntry(digit) || Logic.digitCount(entry) >= Logic.MAX_DIGITS) return
    if (entry === "0") entry = digit
    else if (entry === "-0") entry = "-" + digit
    else entry += digit
  }

  function inputDot() {
    if (!beginEntry("0.") && entry.indexOf(".") < 0) entry += "."
  }

  function inputOperator(op) {
    if (error) return
    if (pendingOperator !== "") {
      tokens = tokens.slice(0, -1).concat([op])
      return
    }
    var list = tokens.concat([Number(entry)])
    tokens = list.concat([op])
    expression = ""
    setResult(Logic.partial(list, op))
    phase = "waiting"
  }

  // With a pending calculation, completes it; otherwise repeats the last
  // operation on the current value (5 + 5 = = gives 15, then 20).
  function equals() {
    if (error) return
    var list = tokens.length > 0 ? tokens.concat([Number(entry)])
      : repeat !== null ? [Number(entry), repeat.op, repeat.value]
      : null
    if (list === null) return
    repeat = { op: list[list.length - 2], value: list[list.length - 1] }
    expression = Logic.describe(list)
    tokens = []
    setResult(Logic.evaluate(list))
  }

  // C clears the current number and keeps the calculation; AC clears all.
  function clearEntry() {
    if (error || !canClearEntry) { reset(); return }
    entry = "0"
    phase = "waiting"
  }

  function negate() {
    if (error) return
    if (phase === "waiting") {
      entry = "-0"
      phase = "typing"
      return
    }
    entry = entry.charAt(0) === "-" ? entry.slice(1) : "-" + entry
  }

  // After + or −, a percentage of the value before it: 50 + 10 % gives 5.
  function percent() {
    if (error) return
    var value = Number(entry) / 100
    if (Logic.isAdditive(lastOperator))
      value *= Logic.evaluate(tokens.slice(0, -1))
    setResult(value)
  }

  // Also edits a result, which then becomes a number being typed.
  function backspace() {
    if (error) { reset(); return }
    if (phase === "waiting") return
    if (phase === "value") {
      phase = "typing"
      if (tokens.length === 0) expression = ""
      if (entry.indexOf("e") >= 0) { entry = "0"; return }
    }
    entry = entry.slice(0, -1)
    if (entry === "" || entry === "-") entry = "0"
  }
}
