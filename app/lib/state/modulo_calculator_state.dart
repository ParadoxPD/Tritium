import 'package:app/core/engine.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/math/number_theory.dart' as nt;
import 'package:flutter/foundation.dart';

enum ModuloOperation {
  add('+'),
  subtract('−'),
  multiply('×'),
  divide('÷'),
  power('^');

  final String symbol;

  const ModuloOperation(this.symbol);
}

/// State of the modular arithmetic calculator.
///
/// Works on [BigInt], so results are exact however many digits are typed.
/// Every operation leaves exactly one of [result] and [error] set.
class ModuloCalculatorState extends ChangeNotifier {
  static const _maxDigits = 60;

  final EvaluationEngine _engine;

  String _display = '0';
  BigInt _modulus = BigInt.from(7);
  BigInt? _firstOperand;
  ModuloOperation? _pending;

  /// Whether the next digit starts a new number.
  bool _startNew = false;

  /// Whether a number was entered since the last operator was chosen.
  bool _hasOperand = false;
  String? _result;
  String? _error;

  ModuloCalculatorState(this._engine);

  String get display => _display;
  BigInt get modulus => _modulus;
  String? get result => _result;
  String? get error => _error;

  /// The operation waiting for its second operand, e.g. `5 +`.
  String get expression =>
      _pending == null ? '' : '$_firstOperand ${_pending!.symbol}';

  BigInt get _value => BigInt.parse(_display);

  // --- Input ----------------------------------------------------------------

  void appendDigit(String digit) => _edit(() {
    if (_startNew) _display = '0';
    if (_display.length >= _maxDigits) return;
    _display = _display == '0' ? digit : _display + digit;
  });

  void toggleSign() => _edit(() {
    if (_display == '0') return;
    _display = _display.startsWith('-') ? _display.substring(1) : '-$_display';
  });

  void backspace() => _edit(() {
    final rest = _display.substring(0, _display.length - 1);
    _display = rest.isEmpty || rest == '-' ? '0' : rest;
  });

  void _edit(VoidCallback change) {
    change();
    _startNew = false;
    _hasOperand = true;
    _result = _error = null;
    notifyListeners();
  }

  void clear() {
    _display = '0';
    _firstOperand = _pending = null;
    _startNew = _hasOperand = false;
    _result = _error = null;
    notifyListeners();
  }

  /// Sets the modulus while it is typed; incomplete input is not an error yet.
  void updateModulusFromInput(String input) {
    final value = BigInt.tryParse(input.trim());
    if (value == null || value == BigInt.zero || value.abs() == _modulus) {
      return;
    }
    _modulus = value.abs();
    _result = _error = null;
    notifyListeners();
  }

  /// Sets the modulus once typing is finished.
  void setModulusFromInput(String input) {
    final value = BigInt.tryParse(input.trim());
    if (value == null || value == BigInt.zero) {
      setError('Modulus must be a non-zero integer');
    } else {
      updateModulusFromInput(input);
    }
  }

  void setError(String message) {
    _error = message;
    _result = null;
    notifyListeners();
  }

  // --- Keypad operations ----------------------------------------------------

  /// Chooses an operator. A complete pending operation is computed first.
  void performOperation(ModuloOperation operation) {
    if (_pending != null && _hasOperand && !_runPending()) return;
    _firstOperand = _value;
    _pending = operation;
    _startNew = true;
    _hasOperand = false;
    _result = _error = null;
    notifyListeners();
  }

  /// Computes the pending operation; without one, reduces the number.
  void equals() {
    if (_pending == null) {
      final value = _value;
      _finish('$value mod $_modulus', value % _modulus);
    } else {
      _runPending();
    }
  }

  /// Returns false when the operation has no result. The operation is dropped
  /// then, so nothing continues with a stale number.
  bool _runPending() {
    final a = _firstOperand!;
    final b = _value;
    final operation = _pending!;
    _firstOperand = _pending = null;
    final outcome = switch (operation) {
      ModuloOperation.add => (a + b) % _modulus,
      ModuloOperation.subtract => (a - b) % _modulus,
      ModuloOperation.multiply => a * b % _modulus,
      ModuloOperation.divide => _divide(a, b),
      ModuloOperation.power => nt.modPow(a, b, _modulus),
    };
    if (outcome == null) {
      final base = operation == ModuloOperation.power ? a : b;
      _startNew = true;
      setError(_noInverse(base));
      return false;
    }
    _finish(
      '(${_term(a)} ${operation.symbol} ${_term(b)}) mod $_modulus',
      outcome,
    );
    return true;
  }

  BigInt? _divide(BigInt a, BigInt b) {
    final inverse = nt.modInverse(b, _modulus);
    return inverse == null ? null : a * inverse % _modulus;
  }

  static String _term(BigInt n) => n.isNegative ? '($n)' : '$n';

  String _noInverse(BigInt a) =>
      '$a has no inverse modulo $_modulus, because they share a factor';

  /// Shows [value] as the result and as the start of the next calculation.
  void _finish(String description, BigInt value) {
    _display = '$value';
    _startNew = true;
    _hasOperand = false;
    _show('$description = $value');
  }

  void _show(String text) {
    _result = text;
    _error = null;
    notifyListeners();
  }

  // --- Direct operations ----------------------------------------------------

  void calculateModularInverseFor(BigInt a) {
    final inverse = nt.modInverse(a, _modulus);
    inverse == null
        ? setError(_noInverse(a))
        : _finish('${_term(a)}⁻¹ mod $_modulus', inverse);
  }

  void calculateModPowerFor(BigInt base, BigInt exponent) {
    final power = nt.modPow(base, exponent, _modulus);
    power == null
        ? setError(_noInverse(base))
        : _finish('${_term(base)}^$exponent mod $_modulus', power);
  }

  void calculateGCDFor(BigInt a, BigInt b) => _finish('GCD($a, $b)', a.gcd(b));

  void calculateLCMFor(BigInt a, BigInt b) {
    final isZero = a == BigInt.zero || b == BigInt.zero;
    _finish('LCM($a, $b)', isZero ? BigInt.zero : (a * b).abs() ~/ a.gcd(b));
  }

  void calculateExtendedGCDFor(BigInt a, BigInt b) {
    if (!a.isValidInt || !b.isValidInt) {
      return setError('These numbers are too large');
    }
    final (g, x, y) = nt.extendedGcd(a.toInt(), b.toInt());
    _show('GCD($a, $b) = $g\n$g = ${_term(a)} × ($x) + ${_term(b)} × ($y)');
  }

  void checkCongruenceFor(BigInt a, BigInt b) {
    final isCongruent = (a - b) % _modulus == BigInt.zero;
    _show(
      '$a ${isCongruent ? '≡' : '≢'} $b (mod $_modulus)\n'
      '${isCongruent ? 'Congruent' : 'Not congruent'}',
    );
  }

  void calculateEulerTotientFor(BigInt n) {
    // Factoring by trial division would take too long beyond this.
    final limit = BigInt.from(1000000000000000);
    if (n <= BigInt.zero || n > limit) {
      return setError('n must be between 1 and 10^15');
    }
    _finish('φ($n)', BigInt.from(nt.eulerTotient(n.toInt())));
  }

  /// Inverts a matrix written as `[[1, 2], [3, 5]]`.
  void calculateMatrixInverseModulo(String matrix) {
    final result = _engine.evaluate(
      'modmatinv($matrix, $_modulus)',
      const EvalContext(),
      updateAns: false,
    );
    switch (result) {
      case EngineSuccess(:final value):
        _show('Inverse mod $_modulus:\n${value.toDisplayString()}');
      case EngineError(:final message):
        setError(message);
    }
  }
}
