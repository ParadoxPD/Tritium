import 'package:app/theme/theme_data.dart';
import 'package:flutter/material.dart';

/// Adjusts any theme for the high contrast and color blind settings.
class AccessibleTheme extends AppThemeData {
  final AppThemeData _base;
  final bool highContrast;
  final bool colorBlind;

  AccessibleTheme(
    this._base, {
    required this.highContrast,
    required this.colorBlind,
  });

  bool get _isDark => _base.background.computeLuminance() < 0.5;
  Color get _ink => _isDark ? Colors.white : Colors.black;
  Color get _paper => _isDark ? Colors.black : Colors.white;

  Color _text(Color color) => highContrast ? _ink : color;
  Color _fill(Color color) => highContrast ? _paper : color;

  /// Moves an accent towards the ink color until it is easy to read.
  Color _accent(Color color) =>
      highContrast ? Color.lerp(color, _ink, 0.4)! : color;

  /// Blue and orange differ for every common type of color blindness; the
  /// usual green and red do not. Colors from the Okabe-Ito palette.
  Color _status(Color color, Color safe) => _accent(colorBlind ? safe : color);

  @override
  Color get background => _fill(_base.background);
  @override
  Color get surface => _fill(_base.surface);
  @override
  Color get panel => _fill(_base.panel);
  @override
  Color get foreground => _text(_base.foreground);
  @override
  Color get muted => _text(_base.muted);
  @override
  Color get subtle => _text(_base.subtle);
  @override
  Color get primaryTextColor => _text(_base.primaryTextColor);
  @override
  Color get primary => _accent(_base.primary);
  @override
  Color get secondary => _accent(_base.secondary);
  @override
  Color get accent => _accent(_base.accent);
  @override
  Color get success => _status(_base.success, const Color(0xFF0072B2));
  @override
  Color get error => _status(_base.error, const Color(0xFFD55E00));
  @override
  Color get warning => _status(_base.warning, const Color(0xFFE69F00));
  @override
  Color get displayBackground => _fill(_base.displayBackground);
  @override
  Color get displayText => _text(_base.displayText);
  @override
  Color get buttonNumber => _fill(_base.buttonNumber);
  @override
  Color get buttonOperator => _fill(_base.buttonOperator);
  @override
  Color get buttonFunction => _fill(_base.buttonFunction);
  @override
  Color get buttonSpecial => _fill(_base.buttonSpecial);
}
