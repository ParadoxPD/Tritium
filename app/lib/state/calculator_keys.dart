/// The layout of the calculator keypads, as data.
library;

enum KeyKind { number, operator, function, control }

/// One key, with the functions it has after SHIFT and ALPHA.
class CalculatorKey {
  final String label;
  final String? shift;
  final String? alpha;
  final KeyKind kind;

  const CalculatorKey(this.label, this.kind, {this.shift, this.alpha});
}

const keyColumns = 5;

/// Memory variables that STO and RCL offer.
const storableVariables = ['A', 'B', 'C', 'D', 'E', 'F', 'X', 'Y', 'Z', 'M'];

const basicKeys = [
  CalculatorKey('Sci', KeyKind.function),
  CalculatorKey('^', KeyKind.operator),
  CalculatorKey('√', KeyKind.operator),
  CalculatorKey('(', KeyKind.operator),
  CalculatorKey(')', KeyKind.operator),
  //
  CalculatorKey('7', KeyKind.number),
  CalculatorKey('8', KeyKind.number),
  CalculatorKey('9', KeyKind.number),
  CalculatorKey('DEL', KeyKind.control),
  CalculatorKey('AC', KeyKind.control),
  //
  CalculatorKey('4', KeyKind.number),
  CalculatorKey('5', KeyKind.number),
  CalculatorKey('6', KeyKind.number),
  CalculatorKey('×', KeyKind.operator),
  CalculatorKey('÷', KeyKind.operator),
  //
  CalculatorKey('1', KeyKind.number),
  CalculatorKey('2', KeyKind.number),
  CalculatorKey('3', KeyKind.number),
  CalculatorKey('+', KeyKind.operator),
  CalculatorKey('-', KeyKind.operator),
  //
  CalculatorKey('0', KeyKind.number),
  CalculatorKey('.', KeyKind.number),
  CalculatorKey('%', KeyKind.operator),
  CalculatorKey('Ans', KeyKind.operator),
  CalculatorKey('=', KeyKind.control),
];

/// The keypad of the floating calculator, which has no scientific mode.
final floatingKeys = [
  const CalculatorKey('!', KeyKind.operator),
  ...basicKeys.skip(1),
];

/// The scientific keypad; [hyp] swaps the trigonometric keys for their
/// hyperbolic versions.
List<CalculatorKey> scientificKeys({required bool hyp}) {
  final h = hyp ? 'h' : '';
  return [
    const CalculatorKey('SHIFT', KeyKind.control),
    const CalculatorKey('ALPHA', KeyKind.control),
    const CalculatorKey('MODE', KeyKind.control, shift: 'SETUP'),
    const CalculatorKey('←', KeyKind.control),
    const CalculatorKey('→', KeyKind.control),
    //
    const CalculatorKey('x⁻¹', KeyKind.function, shift: 'x!', alpha: ','),
    const CalculatorKey('nCr', KeyKind.function, shift: 'nPr'),
    const CalculatorKey('log', KeyKind.function, shift: '10ˣ'),
    const CalculatorKey('ln', KeyKind.function, shift: 'eˣ'),
    const CalculatorKey('Pol', KeyKind.function, shift: 'Rec'),
    //
    const CalculatorKey('HYP', KeyKind.function),
    CalculatorKey('sin$h', KeyKind.function, shift: 'sin$h⁻¹', alpha: 'A'),
    CalculatorKey('cos$h', KeyKind.function, shift: 'cos$h⁻¹', alpha: 'B'),
    CalculatorKey('tan$h', KeyKind.function, shift: 'tan$h⁻¹', alpha: 'C'),
    const CalculatorKey('RCL', KeyKind.function, shift: 'STO'),
    //
    const CalculatorKey('x²', KeyKind.function, shift: '√'),
    const CalculatorKey('x³', KeyKind.function, shift: '³√'),
    const CalculatorKey('xⁿ', KeyKind.function, shift: 'ⁿ√', alpha: 'D'),
    const CalculatorKey('(', KeyKind.operator, alpha: 'E'),
    const CalculatorKey(')', KeyKind.operator, shift: ',', alpha: 'F'),
    //
    const CalculatorKey('7', KeyKind.number, shift: 'CONST'),
    const CalculatorKey('8', KeyKind.number, shift: 'CONV'),
    const CalculatorKey('9', KeyKind.number, shift: 'ARG'),
    const CalculatorKey('DEL', KeyKind.control),
    const CalculatorKey('AC', KeyKind.control, shift: 'RESET'),
    //
    const CalculatorKey('4', KeyKind.number, shift: '∫dx', alpha: 'X'),
    const CalculatorKey('5', KeyKind.number, shift: 'd/dx', alpha: 'Y'),
    const CalculatorKey('6', KeyKind.number, shift: 'Σ', alpha: 'Z'),
    const CalculatorKey('×', KeyKind.operator, shift: '%'),
    const CalculatorKey('÷', KeyKind.operator, shift: 'Abs'),
    //
    const CalculatorKey('1', KeyKind.number, shift: 'STAT', alpha: 'M'),
    const CalculatorKey('2', KeyKind.number, shift: 'TABL', alpha: 'i'),
    const CalculatorKey('3', KeyKind.number, shift: 'EQN', alpha: 'VECTOR'),
    const CalculatorKey('+', KeyKind.operator, shift: 'M+'),
    const CalculatorKey('-', KeyKind.operator, shift: 'M-'),
    //
    const CalculatorKey('0', KeyKind.number, shift: 'Rnd'),
    const CalculatorKey('.', KeyKind.number, shift: 'Ran#', alpha: 'RanInt'),
    const CalculatorKey('×10ˣ', KeyKind.number, shift: 'π', alpha: 'e'),
    const CalculatorKey('Ans', KeyKind.function, shift: 'DRG'),
    const CalculatorKey('=', KeyKind.control, shift: 'a/b'),
  ];
}

/// Text a key inserts, where it differs from the label.
const keyText = {
  '³√': '3√',
  'ⁿ√': '√',
  'x²': '^2',
  'x³': '^3',
  'xⁿ': '^',
  'x⁻¹': '^-1',
  'x!': '!',
  '10ˣ': '10^',
  'eˣ': 'e^',
  '×10ˣ': '×10^',
  ',': ', ',
  'Abs': 'abs(',
  'ARG': 'arg(',
  'Rnd': 'round(',
  'Ran#': 'ran()',
  'RanInt': 'ranint(',
  'nCr': 'nCr(',
  'nPr': 'nPr(',
  'log': 'log(',
  'ln': 'ln(',
  'Pol': 'Pol(',
  'Rec': 'Rec(',
  'sin': 'sin(',
  'cos': 'cos(',
  'tan': 'tan(',
  'sin⁻¹': 'sin⁻¹(',
  'cos⁻¹': 'cos⁻¹(',
  'tan⁻¹': 'tan⁻¹(',
  'sinh': 'sinh(',
  'cosh': 'cosh(',
  'tanh': 'tanh(',
  'sinh⁻¹': 'sinh⁻¹(',
  'cosh⁻¹': 'cosh⁻¹(',
  'tanh⁻¹': 'tanh⁻¹(',
};
