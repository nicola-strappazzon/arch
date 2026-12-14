// Pure calculator functions: no state, no QML. A calculation is a list
// alternating numbers and operators: [2, "+", 3, "*", 4].
.pragma library

var SYMBOLS = { "+": "+", "-": "−", "*": "×", "/": "÷" }
var MAX_DIGITS = 15

function isAdditive(op) {
  return op === "+" || op === "-"
}

// Multiplication and division first, then addition and subtraction.
// Division by zero gives NaN.
function evaluate(list) {
  var terms = [list[0]]
  var ops = []
  for (var i = 1; i < list.length; i += 2) {
    var op = list[i]
    var value = list[i + 1]
    var last = terms.length - 1
    if (op === "*") terms[last] *= value
    else if (op === "/") terms[last] = value === 0 ? NaN : terms[last] / value
    else { ops.push(op); terms.push(value) }
  }
  var result = terms[0]
  for (var j = 0; j < ops.length; j++)
    result = ops[j] === "+" ? result + terms[j + 1] : result - terms[j + 1]
  return result
}

// What the display shows after pressing op: the whole calculation when op is
// + or −, otherwise only the trailing multiplication chain.
function partial(list, op) {
  if (isAdditive(op)) return evaluate(list)
  var start = 0
  for (var i = 1; i < list.length; i += 2)
    if (isAdditive(list[i])) start = i + 1
  return evaluate(list.slice(start))
}

// Number to entry text, rounded to hide floating point noise.
// Returns null when the value is not a finite number.
function format(value) {
  if (!isFinite(value)) return null
  var rounded = parseFloat(value.toPrecision(12))
  var size = Math.abs(rounded)
  if (size >= 1e15 || (size !== 0 && size < 1e-9))
    return rounded.toExponential(6).replace(/\.?0+e/, "e")
  return String(rounded)
}

// Entry text to display text: thousands separators and a real minus sign.
function group(text) {
  if (text.indexOf("e") >= 0) return text.replace("-", "−")
  var negative = text.charAt(0) === "-"
  var parts = (negative ? text.slice(1) : text).split(".")
  var whole = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",")
  return (negative ? "−" : "") + whole + (parts.length > 1 ? "." + parts[1] : "")
}

// Calculation to the line shown above the result: "2 + 3 × 4 =".
function describe(list) {
  return list.map(function(item, i) {
    return i % 2 ? SYMBOLS[item] : group(format(item))
  }).join(" ") + " ="
}

function digitCount(text) {
  return text.replace(/[-.]/g, "").length
}
