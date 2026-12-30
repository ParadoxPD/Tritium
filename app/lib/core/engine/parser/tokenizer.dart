import 'package:app/core/engine/parser/token.dart';
import 'package:app/core/engine_result.dart';

/// Converts an input string into a list of [Token]s ending with `eof`.
///
/// Handles calculator notation that a programming-language lexer would not:
/// `×`, `÷`, `√`, `→`, trailing and leading decimal points, and names written
/// side by side. `AB` becomes `A` `B` when both are known variables.
class Tokenizer {
  final String input;

  /// Report whether a name is defined, so joined names can be told apart.
  final bool Function(String name) isVariable;
  final bool Function(String name) isFunction;

  final List<Token> _tokens = [];
  int _start = 0;
  int _current = 0;

  Tokenizer(this.input, {this.isVariable = _never, this.isFunction = _never});

  static bool _never(String _) => false;

  static const _symbols = {
    '(': TokenType.leftParen,
    ')': TokenType.rightParen,
    '[': TokenType.leftBracket,
    ']': TokenType.rightBracket,
    '{': TokenType.leftBrace,
    '}': TokenType.rightBrace,
    ',': TokenType.comma,
    ';': TokenType.semicolon,
    ':': TokenType.colon,
    '+': TokenType.plus,
    '-': TokenType.minus,
    '−': TokenType.minus,
    '*': TokenType.multiply,
    '×': TokenType.multiply,
    '·': TokenType.multiply,
    '/': TokenType.divide,
    '÷': TokenType.divide,
    '^': TokenType.power,
    '%': TokenType.percent,
    '√': TokenType.root,
    '→': TokenType.store,
    'π': TokenType.identifier,
    '≠': TokenType.notEquals,
    '≤': TokenType.lessOrEqual,
    '≥': TokenType.greaterOrEqual,
  };

  static const _keywords = {
    'let': TokenType.let,
    'i': TokenType.imaginaryUnit,
  };

  /// Memory keys on the calculator; they may be typed before being assigned.
  static final _memoryName = RegExp(r'^[A-FMXYZ]$');
  static bool isMemoryName(String name) => _memoryName.hasMatch(name);

  static final _digit = RegExp(r'[0-9]');
  static final _letter = RegExp(r'[a-zA-Z_]');

  List<Token> tokenize() {
    while (!_isAtEnd) {
      _start = _current;
      _scanToken();
    }
    _tokens.add(Token(TokenType.eof, '', _current));
    return _tokens;
  }

  void _scanToken() {
    final c = _advance();
    final symbol = _symbols[c];
    if (symbol != null) return _addToken(symbol);

    switch (c) {
      case ' ' || '\r' || '\t' || '\n' || '\u00a0':
        return;
      case '!':
        _addToken(_match('=') ? TokenType.notEquals : TokenType.factorial);
      case '=':
        _match('='); // `=` and `==` mean the same.
        _addToken(TokenType.equals);
      case '<':
        _addToken(_match('=') ? TokenType.lessOrEqual : TokenType.lessThan);
      case '>':
        _addToken(
          _match('=') ? TokenType.greaterOrEqual : TokenType.greaterThan,
        );
      case '"' || "'":
        _string(c);
      default:
        if (_isDigit(c) || (c == '.' && _isDigit(_peek()))) {
          _number(startedWithPoint: c == '.');
        } else if (_isLetter(c)) {
          _identifier();
        } else {
          throw EngineError(
            ErrorType.unexpectedToken,
            'Unexpected character "$c"',
            position: _start,
          );
        }
    }
  }

  void _number({required bool startedWithPoint}) {
    _skipDigits();
    if (!startedWithPoint && _match('.')) _skipDigits(); // Accepts `5.` too.

    // An exponent needs a digit: `2e3` is 2000 but `2e` is 2 times e.
    if (_peek() == 'e' || _peek() == 'E') {
      final hasSign = _peek(1) == '+' || _peek(1) == '-';
      if (_isDigit(_peek(hasSign ? 2 : 1))) {
        _current += hasSign ? 2 : 1;
        _skipDigits();
      }
    }
    final value = double.parse(input.substring(_start, _current));
    if (value.isInfinite) {
      throw EngineError(
        ErrorType.overflow,
        'Number is too large',
        position: _start,
      );
    }
    _addToken(TokenType.number, literal: value);
  }

  void _identifier() {
    while (_isLetter(_peek()) || _isDigit(_peek())) {
      _advance();
    }
    final text = input.substring(_start, _current);
    final isAssigned =
        _tokens.isNotEmpty &&
        (_tokens.last.type == TokenType.let ||
            _tokens.last.type == TokenType.store);
    final isKnown =
        _keywords.containsKey(text) || isVariable(text) || isFunction(text);

    final parts = isAssigned || isKnown
        ? null
        : _split(text, isCall: _nextNonSpace() == '(');
    var offset = _start;
    for (final part in parts ?? [text]) {
      if (_isDigit(part[0])) {
        final value = double.parse(part);
        _tokens.add(Token(TokenType.number, part, offset, literal: value));
      } else {
        final type = _keywords[part] ?? TokenType.identifier;
        _tokens.add(Token(type, part, offset));
      }
      offset += part.length;
    }
  }

  /// Splits joined names such as `AB`, `XAns` or `Asin(` into known names and
  /// numbers, preferring longer names. Returns null when that is impossible,
  /// so the original text appears in the "undefined" error.
  List<String>? _split(String text, {required bool isCall}) {
    if (text.isEmpty) return const [];
    for (var length = text.length; length > 0; length--) {
      final head = text.substring(0, length);
      final tail = text.substring(length);
      final isName =
          head == 'i' || isVariable(head) || isMemoryName(head);
      final isNumber =
          text.length < _current - _start &&
          _isDigit(head[0]) &&
          int.tryParse(head) != null &&
          (tail.isEmpty || !_isDigit(tail[0]));
      final isCalled = tail.isEmpty && isCall && isFunction(head);
      if (!isName && !isNumber && !isCalled) continue;
      final rest = _split(tail, isCall: isCall);
      if (rest != null) return [head, ...rest];
    }
    return null;
  }

  void _string(String quote) {
    while (!_isAtEnd && _peek() != quote) {
      _advance();
    }
    if (_isAtEnd) {
      throw EngineError(
        ErrorType.unexpectedEndOfInput,
        'Unterminated string',
        position: _start,
      );
    }
    _advance();
    _addToken(
      TokenType.string,
      literal: input.substring(_start + 1, _current - 1),
    );
  }

  // --- Helpers --------------------------------------------------------------

  bool get _isAtEnd => _current >= input.length;

  String _advance() => input[_current++];

  /// Character [ahead] of the cursor, or an empty string past the end.
  String _peek([int ahead = 0]) {
    final index = _current + ahead;
    return index < input.length ? input[index] : '';
  }

  String _nextNonSpace() {
    var ahead = 0;
    while (_peek(ahead) == ' ') {
      ahead++;
    }
    return _peek(ahead);
  }

  bool _match(String expected) {
    if (_peek() != expected) return false;
    _current++;
    return true;
  }

  void _skipDigits() {
    while (_isDigit(_peek())) {
      _advance();
    }
  }

  void _addToken(TokenType type, {Object? literal}) {
    final text = input.substring(_start, _current);
    _tokens.add(Token(type, text, _start, literal: literal));
  }

  static bool _isDigit(String c) => _digit.hasMatch(c);
  static bool _isLetter(String c) => _letter.hasMatch(c);
}
