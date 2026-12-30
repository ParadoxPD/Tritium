import 'package:app/core/engine/parser/ast.dart';
import 'package:app/core/engine/parser/token.dart';
import 'package:app/core/engine_result.dart';

/// Recursive-descent parser: turns tokens into an AST.
///
/// Each method handles one precedence level, from loosest to tightest:
///
/// ```text
/// comparison      = == != < > <= >=
/// additive        + -
/// multiplicative  * / and % as modulo
/// implicit        2π, 3(4), -x, 3√8
/// power           ^          right-associative
/// postfix         ! and % as percentage
/// root            √x
/// primary         numbers, names, calls, (...), [...], {...}
/// ```
///
/// Two consequences follow standard notation: `-2^2` is `-(2^2)`, and implicit
/// multiplication binds tighter than division, so `1/2π` is `1/(2π)`.
class Parser {
  final List<Token> tokens;

  /// Whether `name(` means multiplication, as in `A(3)`, and not a call.
  final bool Function(String name) isVariable;

  int _current = 0;

  /// The most recent parenthesised expression; see [_canBeRootIndex].
  Expression? _lastGroup;

  Parser(this.tokens, {this.isVariable = _never});

  static bool _never(String _) => false;

  /// Tokens that can begin a factor, and so imply multiplication after one.
  static const _factorStart = {
    TokenType.number,
    TokenType.identifier,
    TokenType.imaginaryUnit,
    TokenType.leftParen,
    TokenType.leftBracket,
    TokenType.root,
  };

  /// Parses the whole input. Throws [EngineError] if anything is left over.
  Statement parse() {
    final statement = _statement();
    if (!_isAtEnd) {
      throw _unexpected(_check(TokenType.rightParen) ? 'Unmatched )' : null);
    }
    return statement;
  }

  Statement _statement() {
    if (_match({TokenType.let})) {
      final name = _consume(TokenType.identifier, 'Expected variable name');
      _consume(TokenType.equals, 'Expected = after variable name');
      return LetStatement(name.lexeme, _expression(), name.position);
    }
    final expression = _expression();
    if (_match({TokenType.store})) {
      final name = _consume(
        TokenType.identifier,
        'Expected variable name after →',
      );
      return LetStatement(name.lexeme, expression, name.position);
    }
    return ExpressionStatement(expression, expression.position);
  }

  Expression _expression() => _binary(_additive, const {
    TokenType.equals,
    TokenType.notEquals,
    TokenType.lessThan,
    TokenType.greaterThan,
    TokenType.lessOrEqual,
    TokenType.greaterOrEqual,
  });

  Expression _additive() =>
      _binary(_multiplicative, const {TokenType.plus, TokenType.minus});

  Expression _multiplicative() => _binary(_implicit, const {
    TokenType.multiply,
    TokenType.divide,
    TokenType.percent,
  });

  /// Parses a left-associative chain of [operators] over [operand].
  Expression _binary(Expression Function() operand, Set<TokenType> operators) {
    var left = operand();
    while (_match(operators)) {
      final operator = _previous.type;
      left = BinaryExpression(left, operator, operand(), left.position);
    }
    return left;
  }

  Expression _implicit() {
    final signed = _sign(_implicit);
    if (signed != null) return signed;

    Expression? product;
    Expression times(Expression factor) {
      final left = product;
      if (left == null) return factor;
      return BinaryExpression(left, TokenType.multiply, factor, left.position);
    }

    var factor = _power();
    while (_startsImplicitFactor()) {
      if (_check(TokenType.root) && _canBeRootIndex(factor)) {
        final root = _advance();
        final radicand = _sign(_power) ?? _power();
        factor = RootExpression(radicand, factor, root.position);
      } else {
        product = times(factor);
        factor = _power();
      }
    }
    return times(factor);
  }

  bool _startsImplicitFactor() {
    if (!_factorStart.contains(_peek.type)) return false;
    // `2 3` is far more likely to be a typo than a product.
    return !(_check(TokenType.number) && _previous.type == TokenType.number);
  }

  /// In `3√8` and `(n)√8` the left side is the root's index. After a name or
  /// a call it is a factor, so `2π√4` is `2 * π * √4`.
  bool _canBeRootIndex(Expression factor) =>
      factor is NumberLiteral || identical(factor, _lastGroup);

  Expression _power() {
    final base = _postfix();
    if (!_match({TokenType.power})) return base;
    final exponent = _sign(_power) ?? _power();
    return BinaryExpression(base, TokenType.power, exponent, base.position);
  }

  Expression _postfix() {
    var expression = _root();
    while (_match({TokenType.factorial}) ||
        (_isPostfixPercent() && _match({TokenType.percent}))) {
      expression = UnaryExpression(
        _previous.type,
        expression,
        _previous.position,
      );
    }
    return expression;
  }

  /// `%` is modulo when a factor follows it (`7 % 3`), otherwise a percentage
  /// (`50%`, `50% + 1`). Modulo by a negative number needs parentheses.
  bool _isPostfixPercent() =>
      _check(TokenType.percent) &&
      !_factorStart.contains(tokens[_current + 1].type);

  Expression _root() {
    if (!_match({TokenType.root})) return _primary();
    final position = _previous.position;
    return RootExpression(_sign(_postfix) ?? _postfix(), null, position);
  }

  /// Parses a leading `+` or `-` applied to [operand], or returns null.
  Expression? _sign(Expression Function() operand) {
    if (!_match({TokenType.minus, TokenType.plus})) return null;
    final sign = _previous;
    final value = _sign(operand) ?? operand();
    return UnaryExpression(sign.type, value, sign.position);
  }

  Expression _primary() {
    final token = _peek;
    switch (token.type) {
      case TokenType.number:
        _advance();
        return NumberLiteral(token.literal! as double, token.position);

      case TokenType.string:
        _advance();
        return StringLiteral(token.literal! as String, token.position);

      case TokenType.imaginaryUnit:
        _advance();
        return IdentifierExpression('i', token.position);

      case TokenType.identifier:
        _advance();
        if (_check(TokenType.leftParen) && !isVariable(token.lexeme)) {
          _advance();
          final arguments = _list(TokenType.rightParen);
          _consume(TokenType.rightParen, 'Expected ) after arguments');
          return CallExpression(token.lexeme, arguments, token.position);
        }
        return IdentifierExpression(token.lexeme, token.position);

      case TokenType.leftParen:
        _advance();
        final expression = _expression();
        _consume(TokenType.rightParen, 'Expected ) after expression');
        return _lastGroup = expression;

      case TokenType.leftBracket:
        _advance();
        return _matrixOrVector(token.position);

      case TokenType.leftBrace:
        _advance();
        return _record(token.position);

      default:
        throw _unexpected();
    }
  }

  /// Comma-separated expressions up to, but not including, [end].
  List<Expression> _list(TokenType end) {
    if (_check(end)) return [];
    final items = [_expression()];
    while (_match({TokenType.comma})) {
      items.add(_expression());
    }
    return items;
  }

  /// `[1,2,3]` is a vector; `[1,2;3,4]` and `[[1,2],[3,4]]` are matrices.
  Expression _matrixOrVector(int position) {
    final rows = <List<Expression>>[];
    if (_check(TokenType.leftBracket)) {
      do {
        _consume(TokenType.leftBracket, 'Expected [ for matrix row');
        rows.add(_list(TokenType.rightBracket));
        _consume(TokenType.rightBracket, 'Expected ] to close matrix row');
      } while (_match({TokenType.comma}));
      _consume(TokenType.rightBracket, 'Expected ] to close matrix');
      return MatrixLiteral(rows, position);
    }
    do {
      rows.add(_list(TokenType.rightBracket));
    } while (_match({TokenType.semicolon}));
    _consume(TokenType.rightBracket, 'Expected ]');
    return rows.length == 1
        ? VectorLiteral(rows.single, position)
        : MatrixLiteral(rows, position);
  }

  Expression _record(int position) {
    final fields = <String, Expression>{};
    if (!_check(TokenType.rightBrace)) {
      do {
        final name = _consume(TokenType.identifier, 'Expected field name');
        _consume(TokenType.colon, 'Expected : after field name');
        fields[name.lexeme] = _expression();
      } while (_match({TokenType.comma}));
    }
    _consume(TokenType.rightBrace, 'Expected }');
    return RecordLiteral(fields, position);
  }

  // --- Token helpers --------------------------------------------------------

  Token get _peek => tokens[_current];
  Token get _previous => tokens[_current - 1];
  bool get _isAtEnd => _peek.type == TokenType.eof;

  bool _check(TokenType type) => _peek.type == type;

  bool _match(Set<TokenType> types) {
    if (!types.contains(_peek.type)) return false;
    _advance();
    return true;
  }

  Token _advance() {
    final token = _peek;
    if (!_isAtEnd) _current++;
    return token;
  }

  Token _consume(TokenType type, String message) {
    if (_check(type)) return _advance();
    throw _unexpected(message);
  }

  EngineError _unexpected([String? message]) {
    if (_isAtEnd) {
      return EngineError(
        ErrorType.unexpectedEndOfInput,
        message ?? 'Expression is incomplete',
        position: _peek.position,
      );
    }
    return EngineError(
      ErrorType.unexpectedToken,
      message ?? 'Unexpected "${_peek.lexeme}"',
      position: _peek.position,
    );
  }
}
