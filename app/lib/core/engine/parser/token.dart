enum TokenType {
  // Literals and names
  number,
  identifier,
  string,
  imaginaryUnit,

  // Operators
  plus,
  minus,
  multiply,
  divide,
  power,
  factorial,

  /// `%`, either postfix (`50%`) or modulo (`7 % 3`); the parser decides.
  percent,
  root,

  // Comparison
  equals,
  notEquals,
  lessThan,
  greaterThan,
  lessOrEqual,
  greaterOrEqual,

  // Delimiters
  leftParen,
  rightParen,
  leftBracket,
  rightBracket,
  leftBrace,
  rightBrace,
  comma,
  semicolon,
  colon,

  // Assignment: `let A = 5` and `5 → A`
  let,
  store,

  eof,
}

/// One lexical unit of an expression, as produced by the tokenizer.
class Token {
  final TokenType type;
  final String lexeme;

  /// Offset of the first character in the input.
  final int position;

  /// Parsed value of number and string tokens.
  final Object? literal;

  const Token(this.type, this.lexeme, this.position, {this.literal});

  @override
  String toString() => 'Token($type, "$lexeme", $position)';
}
