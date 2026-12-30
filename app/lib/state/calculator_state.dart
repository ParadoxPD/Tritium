import 'dart:async';
import 'dart:convert';

import 'package:app/core/engine.dart';
import 'package:app/core/engine/trace.dart';
import 'package:app/core/engine_result.dart';
import 'package:app/core/eval_context.dart';
import 'package:app/core/eval_types.dart';
import 'package:app/core/number_format.dart';
import 'package:app/services/algebra_service.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/state/calculator_keys.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum CalculatorUIMode { scientific, basic }

/// A finished calculation.
typedef HistoryEntry = ({String expression, String result});

/// State of the main calculator: the expression being typed, the modifier
/// keys, the last result and the history.
///
/// The page turns taps into [take] and [press] calls; [press] handles every
/// key that does not open another screen.
class CalculatorState extends ChangeNotifier {
  static const _keyUiMode = 'ui_mode';
  static const _keyHistory = 'calculation_history';
  static const _keyFavoriteHistory = 'favorite_history';
  static const _maxHistory = 50;

  /// Text that DEL removes in one go: `sin⁻¹(`, `Ans`, ` → A`.
  static final _wholeToken = RegExp(r'([A-Za-z]+[⁻¹]*\(| → [A-Z]|Ans|, )$');

  final EvaluationEngine _engine;
  final AppSettingsService _settings;
  final TextEditingController controller = TextEditingController();
  final ScrollController textScrollController = ScrollController();

  CalculatorUIMode _uiMode = CalculatorUIMode.basic;
  Value? _value;
  String? _error;
  bool _asFraction = false;
  Duration _elapsed = Duration.zero;
  EvaluationTrace? _trace;
  List<HistoryEntry> _history = [];

  bool isShift = false;
  bool isAlpha = false;
  bool isHyp = false;

  /// Whether the next key names the variable to store the result in.
  bool isStoreMode = false;

  /// The floating calculator runs next to the app with its own copy of the
  /// saved data. It saves nothing, so the two cannot overwrite each other.
  final bool isFloating;

  CalculatorState(this._engine, this._settings, {this.isFloating = false}) {
    // Precision, separators and the angle unit all affect the display.
    _settings.addListener(notifyListeners);
    if (!isFloating) unawaited(_load());
  }

  CalculatorUIMode get uiMode => _uiMode;
  AngleMode get angleMode => _settings.settings.calculator.defaultAngleMode;
  bool get hasError => _error != null;

  /// Newest first.
  List<HistoryEntry> get history => List.unmodifiable(_history);

  /// How the last result was computed, when a developer option asks for it.
  EvaluationTrace? get trace => _trace;
  Duration get elapsed => _elapsed;

  EvalContext get _context => EvalContext(angleMode: angleMode);

  /// The last result or error, formatted by the current settings.
  String get display {
    if (_error != null) return 'Error: $_error';
    final value = _value;
    if (value == null) return '0';
    return (_asFraction ? _fraction(value) : null) ??
        value.toDisplayString(_settings.settings.numberFormat);
  }

  static String? _fraction(Value value) {
    if (value is! NumberValue) return null;
    try {
      final fraction = Fraction.fromDecimal(value.value, maxDenominator: 99999);
      final error = (fraction.toDouble() - value.value).abs();
      final isExact = error <= 1e-12 * value.value.abs();
      return '${isExact ? '' : '≈ '}$fraction';
    } on ArgumentError {
      return null; // Too large for a fraction.
    }
  }

  // --- Modes ----------------------------------------------------------------

  void setAngleMode(AngleMode mode) => unawaited(
    _settings.updateCalculator((c) => c.copyWith(defaultAngleMode: mode)),
  );

  void toggleAngleMode() => setAngleMode(
    angleMode == AngleMode.radians ? AngleMode.degrees : AngleMode.radians,
  );

  void toggleUiMode() {
    _clearModifiers();
    _uiMode = _uiMode == CalculatorUIMode.scientific
        ? CalculatorUIMode.basic
        : CalculatorUIMode.scientific;
    notifyListeners();
    unawaited(_save((prefs) => prefs.setString(_keyUiMode, _uiMode.name)));
  }

  void toggleShift() {
    isShift = !isShift;
    isAlpha = false;
    isStoreMode = false;
    notifyListeners();
  }

  void toggleAlpha() {
    isAlpha = !isAlpha;
    isShift = false;
    isStoreMode = false;
    notifyListeners();
  }

  void toggleHyp() {
    isHyp = !isHyp;
    notifyListeners();
  }

  void _clearModifiers() => isShift = isAlpha = isHyp = isStoreMode = false;

  // --- Keys -----------------------------------------------------------------

  /// Whether [key] can be used now; STO only accepts variables, or a key that
  /// cancels it.
  bool isEnabled(CalculatorKey key) =>
      !isStoreMode ||
      storableVariables.contains(key.alpha) ||
      const {'AC', 'ALPHA', 'SHIFT'}.contains(key.label);

  /// The function [key] has right now. Uses up SHIFT, ALPHA and HYP.
  String take(CalculatorKey key) {
    final label =
        (isShift ? key.shift : (isAlpha ? key.alpha : null)) ?? key.label;
    if (isStoreMode && storableVariables.contains(label)) {
      _clearModifiers();
      return ' → $label';
    }
    isShift = isAlpha = isStoreMode = false;
    if (RegExp('^(sin|cos|tan)h').hasMatch(label)) isHyp = false;
    notifyListeners();
    return label;
  }

  /// Carries out the function [label]; anything unknown is typed.
  void press(String label) {
    switch (label) {
      case 'SHIFT':
        toggleShift();
      case 'ALPHA':
        toggleAlpha();
      case 'HYP':
        toggleHyp();
      case 'Sci':
        toggleUiMode();
      case '=':
        evaluate();
      case 'AC':
        clear();
      case 'DEL':
        delete();
      case '←':
        _moveCursor(-1);
      case '→':
        _moveCursor(1);
      case 'STO':
        isStoreMode = isAlpha = true;
        notifyListeners();
      case 'M+':
        _addToMemory('+');
      case 'M-':
        _addToMemory('-');
      case 'DRG':
        toggleAngleMode();
      case 'a/b':
        _asFraction = !_asFraction;
        notifyListeners();
      case 'RESET':
        unawaited(_settings.clearAllMemory(_engine));
        clear();
      default:
        insertAtCursor(keyText[label] ?? label);
    }
  }

  // --- Editing --------------------------------------------------------------

  /// The selected range; without a cursor, the end of the text.
  TextRange get _selection {
    final selection = controller.selection;
    return selection.isValid
        ? TextRange(start: selection.start, end: selection.end)
        : TextRange.collapsed(controller.text.length);
  }

  /// Types [text], replacing the selection.
  void insertAtCursor(String text) {
    _replace(_selection, text);
    if (_selection.end == controller.text.length) _scrollToEnd();
  }

  /// Removes the selection, or the character or function before the cursor.
  void delete() {
    var range = _selection;
    if (range.isCollapsed) {
      if (range.start == 0) return;
      final before = controller.text.substring(0, range.start);
      final length = _wholeToken.firstMatch(before)?[0]!.length ?? 1;
      range = TextRange(start: range.start - length, end: range.start);
    }
    _replace(range, '');
  }

  void _replace(TextRange range, String text) {
    controller.value = TextEditingValue(
      text: controller.text.replaceRange(range.start, range.end, text),
      selection: TextSelection.collapsed(offset: range.start + text.length),
    );
    notifyListeners();
  }

  void _moveCursor(int by) {
    final target = by < 0 ? _selection.start + by : _selection.end + by;
    controller.selection = TextSelection.collapsed(
      offset: target.clamp(0, controller.text.length),
    );
    notifyListeners();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!textScrollController.hasClients) return;
      textScrollController.jumpTo(
        textScrollController.position.maxScrollExtent,
      );
    });
  }

  void clear() {
    _clearModifiers();
    controller.clear();
    _value = _error = _trace = null;
    _elapsed = Duration.zero;
    _asFraction = false;
    notifyListeners();
  }

  // --- Evaluation -----------------------------------------------------------

  void evaluate() {
    final typed = controller.text.trim();
    _value = _error = null;
    _asFraction = false;
    if (typed.isEmpty) return notifyListeners();

    final developer = _settings.settings.developer;
    _engine.traceEnabled =
        developer.showCalculationSteps || developer.showExpressionTree;
    final watch = Stopwatch()..start();
    final result = _engine.evaluate(_prepare(typed), _context);
    _elapsed = watch.elapsed;
    _trace = _engine.lastTrace;
    _engine.traceEnabled = false;

    switch (result) {
      case EngineSuccess(:final value):
        _value = value;
        if (isFloating) break;
        _remember((expression: typed, result: display));
        unawaited(_settings.saveMemory(_engine)); // Ans, and maybe a variable.
      case EngineError(:final message):
        _error = message;
    }
    notifyListeners();
  }

  /// Rewrites what the keypad types into what the engine reads.
  String _prepare(String typed) {
    final input = typed.replaceAllMapped(
      RegExp('(sinh|cosh|tanh|sin|cos|tan)⁻¹'),
      (m) => 'a${m[1]}',
    );
    if (!_settings.settings.calculator.autoCloseParentheses) return input;
    final arrow = input.indexOf('→');
    final end = arrow < 0 ? input.length : arrow;
    final missing = '('.allMatches(input).length - ')'.allMatches(input).length;
    return missing <= 0 ? input : input.replaceRange(end, end, ')' * missing);
  }

  /// Evaluates the expression, or takes the last answer, and adds it to M.
  void _addToMemory(String sign) {
    if (controller.text.trim().isNotEmpty) evaluate();
    if (hasError) return;
    final result = _engine.evaluate(
      'm_ $sign v_',
      EvalContext(
        variables: {
          'm_': _engine.getVariable('M') ?? const NumberValue(0),
          'v_': _value ?? _engine.getVariable('Ans') ?? const NumberValue(0),
        },
      ),
      updateAns: false,
    );
    switch (result) {
      case EngineSuccess(:final value):
        _engine.setVariable('M', value);
        unawaited(_settings.saveMemory(_engine));
      case EngineError(:final message):
        _error = message;
    }
    notifyListeners();
  }

  /// The value of a memory variable for display; empty when it is not set.
  String getValue(String variable) =>
      _engine
          .getVariable(variable)
          ?.toDisplayString(const NumberFormatOptions(significantDigits: 6)) ??
      '';

  // --- History --------------------------------------------------------------

  void _remember(HistoryEntry entry) {
    if (_history.firstOrNull == entry) return;
    _history = [entry, ..._history].take(_maxHistory).toList();
    unawaited(_saveHistory());
  }

  /// Puts an earlier expression back for editing.
  void recall(HistoryEntry entry) {
    clear();
    insertAtCursor(entry.expression);
  }

  final Set<String> _favoriteHistory = {};

  static String _historyKey(HistoryEntry e) => '${e.expression}=${e.result}';

  bool isHistoryFavorite(HistoryEntry entry) =>
      _favoriteHistory.contains(_historyKey(entry));

  void toggleHistoryFavorite(HistoryEntry entry) {
    final key = _historyKey(entry);
    if (!_favoriteHistory.remove(key)) _favoriteHistory.add(key);
    notifyListeners();
    unawaited(_saveFavoriteHistory());
  }

  Future<void> removeHistoryEntry(HistoryEntry entry) async {
    _history = _history.where((e) => e != entry).toList();
    _favoriteHistory.remove(_historyKey(entry));
    notifyListeners();
    await Future.wait([_saveHistory(), _saveFavoriteHistory()]);
  }

  Future<void> clearHistory() async {
    _history = [];
    _favoriteHistory.clear();
    notifyListeners();
    await Future.wait([_saveHistory(), _saveFavoriteHistory()]);
  }

  Future<void> _saveFavoriteHistory() => _save(
    (prefs) =>
        prefs.setStringList(_keyFavoriteHistory, _favoriteHistory.toList()),
  );

  Future<void> _saveHistory() => _save(
    (prefs) => prefs.setString(
      _keyHistory,
      jsonEncode([
        for (final e in _history) [e.expression, e.result],
      ]),
    ),
  );

  // --- Storage --------------------------------------------------------------

  static Future<void> _save(
    Future<bool> Function(SharedPreferences prefs) write,
  ) async => write(await SharedPreferences.getInstance());

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (_disposed) return;
    _uiMode = CalculatorUIMode.values.firstWhere(
      (mode) => mode.name == prefs.getString(_keyUiMode),
      orElse: () => CalculatorUIMode.basic,
    );
    try {
      _history = [
        for (final [expression as String, result as String]
            in jsonDecode(prefs.getString(_keyHistory) ?? '[]') as List)
          (expression: expression, result: result),
      ];
    } catch (_) {
      _history = []; // Unreadable history is not worth an error.
    }
    _favoriteHistory
      ..clear()
      ..addAll(prefs.getStringList(_keyFavoriteHistory) ?? const []);
    notifyListeners();
  }

  /// Returns to a fresh start after the stored data was deleted.
  Future<void> reset() {
    clear();
    return _load();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _settings.removeListener(notifyListeners);
    controller.dispose();
    textScrollController.dispose();
    super.dispose();
  }
}
