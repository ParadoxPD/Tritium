import 'package:app/core/engine/library/library_module.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/math/number_theory.dart' as nt;

/// Modular arithmetic and number theory; see `core/math/number_theory.dart`.
class ModuloMathModule extends LibraryModule {
  @override
  Map<String, NativeFunction> get functions => {
    'modinv': NativeFunction(2, (args, _) {
      final a = _bigArg(args[0], 'a');
      final m = _modulusArg(args[1]);
      return _number(nt.modInverse(a, m) ?? _noInverse(a, m));
    }),
    // A negative exponent uses the modular inverse of the base.
    'modpow': NativeFunction(3, (args, _) {
      final base = _bigArg(args[0], 'Base');
      final exponent = _bigArg(args[1], 'Exponent');
      final m = _modulusArg(args[2]);
      return _number(nt.modPow(base, exponent, m) ?? _noInverse(base, m));
    }),
    'moddiv': NativeFunction(3, (args, _) {
      final a = _bigArg(args[0], 'a');
      final b = _bigArg(args[1], 'b');
      final m = _modulusArg(args[2]);
      final inverse = nt.modInverse(b, m) ?? _noInverse(b, m);
      return _number(a * inverse % m);
    }),
    'gcd': NativeFunction(2, (args, _) {
      final a = integerArg(args[0], 'a');
      final b = integerArg(args[1], 'b');
      return NumberValue(nt.gcd(a, b).toDouble());
    }),
    'lcm': NativeFunction(2, (args, _) {
      final a = integerArg(args[0], 'a');
      final b = integerArg(args[1], 'b');
      return _number(nt.lcm(a, b));
    }),
    // Returns [g, x, y] with a*x + b*y = g.
    'extgcd': NativeFunction(2, (args, _) {
      final a = integerArg(args[0], 'a');
      final b = integerArg(args[1], 'b');
      final (g, x, y) = nt.extendedGcd(a, b);
      return ListValue([
        for (final v in [g, x, y]) NumberValue(v.toDouble()),
      ]);
    }),
    'phi': NativeFunction(1, (args, _) {
      final n = integerArg(args[0], 'n');
      if (n <= 0) domainError('n must be positive', hint: 'Use n > 0.');
      return NumberValue(nt.eulerTotient(n).toDouble());
    }),
    'modmatinv': NativeFunction(2, (args, _) {
      final matrix = matrixArg(args[0], square: true);
      final m = _modulusArg(args[1]);
      final entries = [
        for (final row in matrix.data)
          [for (final v in row) _bigArg(NumberValue(v), 'Matrix entry')],
      ];
      final inverse = nt.modMatrixInverse(entries, m);
      if (inverse == null) {
        domainError(
          'Matrix is not invertible under this modulus',
          hint: 'det(A) must be coprime with the modulus.',
        );
      }
      return MatrixValue([
        for (final row in inverse) [for (final v in row) v.toDouble()],
      ]);
    }),
  };

  static NumberValue _number(BigInt v) => NumberValue(v.toDouble());

  static BigInt _bigArg(Value value, String name) =>
      BigInt.from(integerArg(value, name));

  static BigInt _modulusArg(Value value) {
    final m = _bigArg(value, 'Modulus');
    if (m <= BigInt.zero) {
      domainError('Modulus must be positive', hint: 'Use m > 0.');
    }
    return m;
  }

  static Never _noInverse(BigInt a, BigInt m) => domainError(
    '$a has no inverse modulo $m',
    hint: 'The two numbers must be coprime.',
  );
}
