/// A name known to the binder.
class Symbol {
  final String name;
  final ValueType type;

  /// Constants and built-in functions cannot be reassigned.
  final bool isConstant;

  const Symbol(this.name, this.type, {this.isConstant = false});
}

/// Static type of an expression; `any` when known only at run time.
enum ValueType {
  number,
  complex,
  matrix,
  vector,
  fraction,
  boolean,
  string,
  record,
  list,
  function,
  any,
}

/// Names visible in a scope, falling back to the enclosing [parent] scope.
class SymbolTable {
  final SymbolTable? parent;
  final Map<String, Symbol> _symbols = {};

  SymbolTable([this.parent]);

  void define(String name, ValueType type, {bool isConstant = false}) {
    _symbols[name] = Symbol(name, type, isConstant: isConstant);
  }

  Symbol? lookup(String name) => _symbols[name] ?? parent?.lookup(name);

  void removeWhere(bool Function(Symbol symbol) test) =>
      _symbols.removeWhere((_, symbol) => test(symbol));

  SymbolTable createChild() => SymbolTable(this);
}
