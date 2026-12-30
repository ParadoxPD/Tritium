import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'accessible_theme.dart';
import 'theme_data.dart';

enum ThemeType {
  // --------------------
  // DARK THEMES
  // --------------------
  oneDarkPro,
  gruvbox,
  nord,
  tokyoNight,
  dracula,
  nightOwl,
  githubDark,
  monokai,
  catppuccinMocha,
  ayuDark,

  defaultDark,
  midnight,
  amoledBlack,
  darkOcean,
  forestNight,
  purpleDreams,
  cyberpunk,
  sunset,

  // --------------------
  // LIGHT THEMES
  // --------------------
  githubLight,
  oneLight,
  solarizedLight,
  catppuccinLatte,
  everforestLight,

  defaultLight,

  // --------------------
  // AUTO-GENERATED PASTELS
  // --------------------
  pastelBlue,
  pastelMint,
  pastelLavender,
  pastelPeach,
  pastelRose,

  //Dynamic Pastel
  customPastel,
}

/// Turns a [ThemeType] into a readable name: `oneDarkPro` -> `One Dark Pro`.
String themeName(ThemeType type) =>
    type.name[0].toUpperCase() +
    type.name.substring(1).replaceAllMapped(RegExp('[A-Z]'), (m) => ' ${m[0]}');

/// The selected theme, remembered across restarts.
class ThemeProvider extends ChangeNotifier {
  AppThemeData _currentTheme = OneDarkProTheme();
  ThemeType _themeType = ThemeType.oneDarkPro;
  ThemeMode _currentThemeGroup = ThemeMode.dark;

  static const _themeKey = 'selected_theme';
  static const _themeGroupKey = 'selected_theme_group';
  static const _pastelSeedKey = 'pastel_seed';
  int? _customPastelSeed;
  bool _highContrast = false;
  bool _colorBlind = false;

  ThemeProvider() {
    _loadTheme();
  }

  AppThemeData get currentTheme => _currentTheme;
  ThemeData get theme => _currentTheme.toThemeData();
  ThemeType get themeType => _themeType;
  ThemeMode get currentThemeGroup => _currentThemeGroup;

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeName = prefs.getString(_themeKey) ?? 'oneDarkPro';
    final themeGroup = prefs.getString(_themeGroupKey) ?? 'dark';

    _themeType = ThemeType.values.firstWhere(
      (t) => t.name == themeName,
      orElse: () => ThemeType.oneDarkPro,
    );

    _currentThemeGroup = themeGroup == 'dark'
        ? ThemeMode.dark
        : ThemeMode.light;

    _customPastelSeed = prefs.getInt(_pastelSeedKey);

    _updateTheme();
    notifyListeners();
  }

  Future<void> setTheme(ThemeType type) async {
    _themeType = type;

    _currentThemeGroup = lightThemes.contains(type)
        ? ThemeMode.light
        : ThemeMode.dark;

    _updateTheme();
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, type.name);
    await prefs.setString(_themeGroupKey, _currentThemeGroup.name);
  }

  void _updateTheme() {
    final base = preview(_themeType);
    _currentTheme = _highContrast || _colorBlind
        ? AccessibleTheme(
            base,
            highContrast: _highContrast,
            colorBlind: _colorBlind,
          )
        : base;
  }

  /// The colours of [type]; the custom pastel uses the colour the user chose.
  AppThemeData preview(ThemeType type) =>
      type == ThemeType.customPastel && _customPastelSeed != null
      ? PastelGeneratedTheme(Color(_customPastelSeed!))
      : getThemeData(type);

  /// Applies the accessibility settings on top of the selected theme.
  void setAccessibility({
    required bool highContrast,
    required bool colorBlind,
  }) {
    if (highContrast == _highContrast && colorBlind == _colorBlind) return;
    _highContrast = highContrast;
    _colorBlind = colorBlind;
    _updateTheme();
    notifyListeners();
  }

  /// Reads the saved theme; also used after all app data was cleared.
  Future<void> reload() => _loadTheme();

  /// Creates and selects a pastel theme from the hue of [seed].
  Future<void> setCustomPastel(Color seed) async {
    _customPastelSeed = seed.toARGB32();
    _themeType = ThemeType.customPastel;
    _currentThemeGroup = ThemeMode.light;
    _updateTheme();
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pastelSeedKey, seed.toARGB32());
    await prefs.setString(_themeKey, _themeType.name);
    await prefs.setString(_themeGroupKey, _currentThemeGroup.name);
  }

  /// Exports the active theme and custom pastel seed as JSON.
  String exportThemeJson() =>
      jsonEncode({'theme': _themeType.name, 'pastelSeed': _customPastelSeed});

  /// Imports a theme JSON exported by [exportThemeJson].
  Future<void> importThemeJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) throw const FormatException('Invalid theme JSON');
    final name = decoded['theme'] as String?;
    final type = ThemeType.values.asNameMap()[name];
    if (type == null) throw const FormatException('Unknown theme');
    final seed = decoded['pastelSeed'];
    if (type == ThemeType.customPastel && seed is int) {
      await setCustomPastel(Color(seed));
    } else {
      await setTheme(type);
    }
  }

  // Helper method to access theme colors from context

  static AppThemeData getThemeData(ThemeType type) {
    switch (type) {
      // -------- ORIGINAL DARK --------
      case ThemeType.oneDarkPro:
        return OneDarkProTheme();
      case ThemeType.gruvbox:
        return GruvboxTheme();
      case ThemeType.nord:
        return NordTheme();
      case ThemeType.tokyoNight:
        return TokyoNightTheme();
      case ThemeType.dracula:
        return DraculaTheme();
      case ThemeType.nightOwl:
        return NightOwlTheme();
      case ThemeType.githubDark:
        return GitHubDarkTheme();
      case ThemeType.monokai:
        return MonokaiTheme();
      case ThemeType.catppuccinMocha:
        return CatppuccinMochaTheme();
      case ThemeType.ayuDark:
        return AyuDarkTheme();
      case ThemeType.defaultDark:
        return DefaultDarkTheme();
      case ThemeType.midnight:
        return MidnightTheme();
      case ThemeType.amoledBlack:
        return AmoledBlackTheme();
      case ThemeType.darkOcean:
        return DarkOceanTheme();
      case ThemeType.forestNight:
        return ForestNightTheme();
      case ThemeType.purpleDreams:
        return PurpleDreamsTheme();
      case ThemeType.cyberpunk:
        return CyberpunkTheme();
      case ThemeType.sunset:
        return SunsetTheme();

      // -------- ORIGINAL LIGHT --------
      case ThemeType.githubLight:
        return GitHubLightTheme();
      case ThemeType.oneLight:
        return OneLightTheme();
      case ThemeType.solarizedLight:
        return SolarizedLightTheme();
      case ThemeType.catppuccinLatte:
        return CatppuccinLatteTheme();
      case ThemeType.everforestLight:
        return EverforestLightTheme();
      case ThemeType.defaultLight:
        return DefaultLightTheme();

      // -------- AUTO-GENERATED PASTELS --------
      case ThemeType.pastelBlue:
        return PastelGeneratedTheme(const Color(0xFF5DA9E9));
      case ThemeType.pastelMint:
        return PastelGeneratedTheme(const Color(0xFF4ADE80));
      case ThemeType.pastelLavender:
        return PastelGeneratedTheme(const Color(0xFFB692F6));
      case ThemeType.pastelPeach:
        return PastelGeneratedTheme(const Color(0xFFFFB4A2));
      case ThemeType.pastelRose:
        return PastelGeneratedTheme(const Color(0xFFF472B6));
      case ThemeType.customPastel:
        return PastelGeneratedTheme(const Color(0xFF5DA9E9));
    }
  }

  List<ThemeType> get darkThemes => [
    ThemeType.oneDarkPro,
    ThemeType.gruvbox,
    ThemeType.nord,
    ThemeType.tokyoNight,
    ThemeType.dracula,
    ThemeType.nightOwl,
    ThemeType.githubDark,
    ThemeType.monokai,
    ThemeType.catppuccinMocha,
    ThemeType.ayuDark,
    ThemeType.defaultDark,
    ThemeType.midnight,
    ThemeType.amoledBlack,
    ThemeType.darkOcean,
    ThemeType.forestNight,
    ThemeType.purpleDreams,
    ThemeType.cyberpunk,
    ThemeType.sunset,
  ];

  List<ThemeType> get lightThemes => [
    ThemeType.githubLight,
    ThemeType.oneLight,
    ThemeType.solarizedLight,
    ThemeType.catppuccinLatte,
    ThemeType.everforestLight,
    ThemeType.defaultLight,
    ThemeType.pastelBlue,
    ThemeType.pastelMint,
    ThemeType.pastelLavender,
    ThemeType.pastelPeach,
    ThemeType.pastelRose,
    ThemeType.customPastel,
  ];
}
