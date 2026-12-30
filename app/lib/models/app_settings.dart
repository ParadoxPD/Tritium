import 'dart:convert';

import 'package:app/core/eval_context.dart';
import 'package:app/core/number_format.dart';

enum UnitSystem { metric, imperial }

enum TemperaturePreference { celsius, fahrenheit, kelvin }

enum AnimationSpeed {
  slow(1.75),
  normal(1),
  fast(0.4);

  /// Multiplies the length of every animation.
  final double factor;

  const AnimationSpeed(this.factor);
}

enum CalculatorPageId {
  scientific,
  modulo,
  matrix,
  baseN,
  conversion,
  functions,
  tools,
  settings,
}

class CalculatorPreferences {
  final AngleMode defaultAngleMode;
  final BaseMode defaultBaseMode;
  final int decimalPrecision;
  final bool thousandSeparator;
  final int scientificThresholdPower;
  final bool autoCloseParentheses;

  const CalculatorPreferences({
    this.defaultAngleMode = AngleMode.radians,
    this.defaultBaseMode = BaseMode.decimal,
    this.decimalPrecision = 8,
    this.thousandSeparator = false,
    this.scientificThresholdPower = 12,
    this.autoCloseParentheses = true,
  });

  CalculatorPreferences copyWith({
    AngleMode? defaultAngleMode,
    BaseMode? defaultBaseMode,
    int? decimalPrecision,
    bool? thousandSeparator,
    int? scientificThresholdPower,
    bool? autoCloseParentheses,
  }) {
    return CalculatorPreferences(
      defaultAngleMode: defaultAngleMode ?? this.defaultAngleMode,
      defaultBaseMode: defaultBaseMode ?? this.defaultBaseMode,
      decimalPrecision: decimalPrecision ?? this.decimalPrecision,
      thousandSeparator: thousandSeparator ?? this.thousandSeparator,
      scientificThresholdPower:
          scientificThresholdPower ?? this.scientificThresholdPower,
      autoCloseParentheses: autoCloseParentheses ?? this.autoCloseParentheses,
    );
  }

  Map<String, dynamic> toMap() => {
    'defaultAngleMode': defaultAngleMode.name,
    'defaultBaseMode': defaultBaseMode.name,
    'decimalPrecision': decimalPrecision,
    'thousandSeparator': thousandSeparator,
    'scientificThresholdPower': scientificThresholdPower,
    'autoCloseParentheses': autoCloseParentheses,
  };

  static CalculatorPreferences fromMap(Map<String, dynamic> map) {
    return CalculatorPreferences(
      defaultAngleMode: AngleMode.values.firstWhere(
        (e) => e.name == map['defaultAngleMode'],
        orElse: () => AngleMode.radians,
      ),
      defaultBaseMode: BaseMode.values.firstWhere(
        (e) => e.name == map['defaultBaseMode'],
        orElse: () => BaseMode.decimal,
      ),
      decimalPrecision: _asInt(map['decimalPrecision'], 8).clamp(2, 16),
      thousandSeparator: map['thousandSeparator'] as bool? ?? false,
      scientificThresholdPower: _asInt(
        map['scientificThresholdPower'],
        12,
      ).clamp(6, 18),
      autoCloseParentheses: map['autoCloseParentheses'] as bool? ?? true,
    );
  }
}

class PageManagementPreferences {
  final List<CalculatorPageId> pageOrder;
  final Set<CalculatorPageId> hiddenPages;
  final Set<CalculatorPageId> favoritePages;
  final Set<CalculatorPageId> pinnedPages;

  const PageManagementPreferences({
    required this.pageOrder,
    this.hiddenPages = const {},
    this.favoritePages = const {},
    this.pinnedPages = const {},
  });

  factory PageManagementPreferences.defaults() {
    return const PageManagementPreferences(
      pageOrder: [
        CalculatorPageId.scientific,
        CalculatorPageId.modulo,
        CalculatorPageId.matrix,
        CalculatorPageId.baseN,
        CalculatorPageId.conversion,
        CalculatorPageId.functions,
        CalculatorPageId.tools,
        CalculatorPageId.settings,
      ],
    );
  }

  PageManagementPreferences copyWith({
    List<CalculatorPageId>? pageOrder,
    Set<CalculatorPageId>? hiddenPages,
    Set<CalculatorPageId>? favoritePages,
    Set<CalculatorPageId>? pinnedPages,
  }) {
    return PageManagementPreferences(
      pageOrder: pageOrder ?? this.pageOrder,
      hiddenPages: hiddenPages ?? this.hiddenPages,
      favoritePages: favoritePages ?? this.favoritePages,
      pinnedPages: pinnedPages ?? this.pinnedPages,
    );
  }

  Map<String, dynamic> toMap() => {
    'pageOrder': pageOrder.map((e) => e.name).toList(),
    'hiddenPages': hiddenPages.map((e) => e.name).toList(),
    'favoritePages': favoritePages.map((e) => e.name).toList(),
    'pinnedPages': pinnedPages.map((e) => e.name).toList(),
  };

  static PageManagementPreferences fromMap(Map<String, dynamic> map) {
    final defaultOrder = PageManagementPreferences.defaults().pageOrder;
    return PageManagementPreferences(
      pageOrder: _pageListFromDynamic(map['pageOrder'], defaultOrder),
      hiddenPages: _pageSetFromDynamic(map['hiddenPages']),
      favoritePages: _pageSetFromDynamic(map['favoritePages']),
      pinnedPages: _pageSetFromDynamic(map['pinnedPages']),
    );
  }
}

class DisplayPreferences {
  final double fontScale;
  final double buttonScale;
  final AnimationSpeed animationSpeed;

  const DisplayPreferences({
    this.fontScale = 1.0,
    this.buttonScale = 1.0,
    this.animationSpeed = AnimationSpeed.normal,
  });

  DisplayPreferences copyWith({
    double? fontScale,
    double? buttonScale,
    AnimationSpeed? animationSpeed,
  }) {
    return DisplayPreferences(
      fontScale: fontScale ?? this.fontScale,
      buttonScale: buttonScale ?? this.buttonScale,
      animationSpeed: animationSpeed ?? this.animationSpeed,
    );
  }

  Map<String, dynamic> toMap() => {
    'fontScale': fontScale,
    'buttonScale': buttonScale,
    'animationSpeed': animationSpeed.name,
  };

  static DisplayPreferences fromMap(Map<String, dynamic> map) {
    return DisplayPreferences(
      fontScale: _asDouble(map['fontScale'], 1).clamp(0.8, 1.5),
      buttonScale: _asDouble(map['buttonScale'], 1).clamp(0.8, 1.5),
      animationSpeed: AnimationSpeed.values.firstWhere(
        (e) => e.name == map['animationSpeed'],
        orElse: () => AnimationSpeed.normal,
      ),
    );
  }
}

class InputPreferences {
  final bool vibrationOnPress;
  final bool keyClickSound;
  final bool swipeGestures;
  final bool longPressActions;

  const InputPreferences({
    this.vibrationOnPress = false,
    this.keyClickSound = false,
    this.swipeGestures = true,
    this.longPressActions = true,
  });

  InputPreferences copyWith({
    bool? vibrationOnPress,
    bool? keyClickSound,
    bool? swipeGestures,
    bool? longPressActions,
  }) {
    return InputPreferences(
      vibrationOnPress: vibrationOnPress ?? this.vibrationOnPress,
      keyClickSound: keyClickSound ?? this.keyClickSound,
      swipeGestures: swipeGestures ?? this.swipeGestures,
      longPressActions: longPressActions ?? this.longPressActions,
    );
  }

  Map<String, dynamic> toMap() => {
    'vibrationOnPress': vibrationOnPress,
    'keyClickSound': keyClickSound,
    'swipeGestures': swipeGestures,
    'longPressActions': longPressActions,
  };

  static InputPreferences fromMap(Map<String, dynamic> map) {
    return InputPreferences(
      vibrationOnPress: map['vibrationOnPress'] as bool? ?? false,
      keyClickSound: map['keyClickSound'] as bool? ?? false,
      swipeGestures: map['swipeGestures'] as bool? ?? true,
      longPressActions: map['longPressActions'] as bool? ?? true,
    );
  }
}

class UnitPreferences {
  final UnitSystem defaultUnitSystem;
  final TemperaturePreference temperaturePreference;
  final String preferredCurrency;
  final List<String> favoriteConversions;

  const UnitPreferences({
    this.defaultUnitSystem = UnitSystem.metric,
    this.temperaturePreference = TemperaturePreference.celsius,
    this.preferredCurrency = 'USD',
    this.favoriteConversions = const [],
  });

  UnitPreferences copyWith({
    UnitSystem? defaultUnitSystem,
    TemperaturePreference? temperaturePreference,
    String? preferredCurrency,
    List<String>? favoriteConversions,
  }) {
    return UnitPreferences(
      defaultUnitSystem: defaultUnitSystem ?? this.defaultUnitSystem,
      temperaturePreference:
          temperaturePreference ?? this.temperaturePreference,
      preferredCurrency: preferredCurrency ?? this.preferredCurrency,
      favoriteConversions: favoriteConversions ?? this.favoriteConversions,
    );
  }

  Map<String, dynamic> toMap() => {
    'defaultUnitSystem': defaultUnitSystem.name,
    'temperaturePreference': temperaturePreference.name,
    'preferredCurrency': preferredCurrency,
    'favoriteConversions': favoriteConversions,
  };

  static UnitPreferences fromMap(Map<String, dynamic> map) {
    return UnitPreferences(
      defaultUnitSystem: UnitSystem.values.firstWhere(
        (e) => e.name == map['defaultUnitSystem'],
        orElse: () => UnitSystem.metric,
      ),
      temperaturePreference: TemperaturePreference.values.firstWhere(
        (e) => e.name == map['temperaturePreference'],
        orElse: () => TemperaturePreference.celsius,
      ),
      preferredCurrency: map['preferredCurrency'] as String? ?? 'USD',
      favoriteConversions:
          (map['favoriteConversions'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

class DeveloperPreferences {
  final bool debugMode;
  final bool showCalculationSteps;
  final bool showExpressionTree;
  final bool showPerformanceMetrics;
  final bool errorLogging;

  const DeveloperPreferences({
    this.debugMode = false,
    this.showCalculationSteps = false,
    this.showExpressionTree = false,
    this.showPerformanceMetrics = false,
    this.errorLogging = true,
  });

  DeveloperPreferences copyWith({
    bool? debugMode,
    bool? showCalculationSteps,
    bool? showExpressionTree,
    bool? showPerformanceMetrics,
    bool? errorLogging,
  }) {
    return DeveloperPreferences(
      debugMode: debugMode ?? this.debugMode,
      showCalculationSteps: showCalculationSteps ?? this.showCalculationSteps,
      showExpressionTree: showExpressionTree ?? this.showExpressionTree,
      showPerformanceMetrics:
          showPerformanceMetrics ?? this.showPerformanceMetrics,
      errorLogging: errorLogging ?? this.errorLogging,
    );
  }

  Map<String, dynamic> toMap() => {
    'debugMode': debugMode,
    'showCalculationSteps': showCalculationSteps,
    'showExpressionTree': showExpressionTree,
    'showPerformanceMetrics': showPerformanceMetrics,
    'errorLogging': errorLogging,
  };

  static DeveloperPreferences fromMap(Map<String, dynamic> map) {
    return DeveloperPreferences(
      debugMode: map['debugMode'] as bool? ?? false,
      showCalculationSteps: map['showCalculationSteps'] as bool? ?? false,
      showExpressionTree: map['showExpressionTree'] as bool? ?? false,
      showPerformanceMetrics: map['showPerformanceMetrics'] as bool? ?? false,
      errorLogging: map['errorLogging'] as bool? ?? true,
    );
  }
}

class AccessibilityPreferences {
  final bool screenReaderSupport;
  final bool largeText;
  final bool highContrast;
  final bool colorBlindMode;

  const AccessibilityPreferences({
    this.screenReaderSupport = false,
    this.largeText = false,
    this.highContrast = false,
    this.colorBlindMode = false,
  });

  AccessibilityPreferences copyWith({
    bool? screenReaderSupport,
    bool? largeText,
    bool? highContrast,
    bool? colorBlindMode,
  }) {
    return AccessibilityPreferences(
      screenReaderSupport: screenReaderSupport ?? this.screenReaderSupport,
      largeText: largeText ?? this.largeText,
      highContrast: highContrast ?? this.highContrast,
      colorBlindMode: colorBlindMode ?? this.colorBlindMode,
    );
  }

  Map<String, dynamic> toMap() => {
    'screenReaderSupport': screenReaderSupport,
    'largeText': largeText,
    'highContrast': highContrast,
    'colorBlindMode': colorBlindMode,
  };

  static AccessibilityPreferences fromMap(Map<String, dynamic> map) {
    return AccessibilityPreferences(
      screenReaderSupport: map['screenReaderSupport'] as bool? ?? false,
      largeText: map['largeText'] as bool? ?? false,
      highContrast: map['highContrast'] as bool? ?? false,
      colorBlindMode: map['colorBlindMode'] as bool? ?? false,
    );
  }
}

/// Everything the user can configure. Immutable; changed via `copyWith`.
class AppSettings {
  final CalculatorPreferences calculator;
  final PageManagementPreferences pages;
  final DisplayPreferences display;
  final InputPreferences input;
  final UnitPreferences units;
  final DeveloperPreferences developer;
  final AccessibilityPreferences accessibility;

  const AppSettings({
    this.calculator = const CalculatorPreferences(),
    this.pages = const PageManagementPreferences(
      pageOrder: [
        CalculatorPageId.scientific,
        CalculatorPageId.modulo,
        CalculatorPageId.matrix,
        CalculatorPageId.baseN,
        CalculatorPageId.conversion,
        CalculatorPageId.functions,
        CalculatorPageId.tools,
        CalculatorPageId.settings,
      ],
    ),
    this.display = const DisplayPreferences(),
    this.input = const InputPreferences(),
    this.units = const UnitPreferences(),
    this.developer = const DeveloperPreferences(),
    this.accessibility = const AccessibilityPreferences(),
  });

  /// How numbers are shown everywhere in the app.
  NumberFormatOptions get numberFormat => NumberFormatOptions(
    significantDigits: calculator.decimalPrecision.clamp(12, 15),
    maxDecimals: calculator.decimalPrecision,
    upperExponent: calculator.scientificThresholdPower,
    groupThousands: calculator.thousandSeparator,
  );

  double get textScale =>
      display.fontScale * (accessibility.largeText ? 1.3 : 1);

  Duration animation(int milliseconds) => Duration(
    milliseconds: (milliseconds * display.animationSpeed.factor).round(),
  );

  AppSettings copyWith({
    CalculatorPreferences? calculator,
    PageManagementPreferences? pages,
    DisplayPreferences? display,
    InputPreferences? input,
    UnitPreferences? units,
    DeveloperPreferences? developer,
    AccessibilityPreferences? accessibility,
  }) {
    return AppSettings(
      calculator: calculator ?? this.calculator,
      pages: pages ?? this.pages,
      display: display ?? this.display,
      input: input ?? this.input,
      units: units ?? this.units,
      developer: developer ?? this.developer,
      accessibility: accessibility ?? this.accessibility,
    );
  }

  Map<String, dynamic> toMap() => {
    'calculator': calculator.toMap(),
    'pages': pages.toMap(),
    'display': display.toMap(),
    'input': input.toMap(),
    'units': units.toMap(),
    'developer': developer.toMap(),
    'accessibility': accessibility.toMap(),
  };

  String toJson() => jsonEncode(toMap());

  static AppSettings fromMap(Map<String, dynamic> map) {
    return AppSettings(
      calculator: CalculatorPreferences.fromMap(
        (map['calculator'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{},
      ),
      pages: PageManagementPreferences.fromMap(
        (map['pages'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
      ),
      display: DisplayPreferences.fromMap(
        (map['display'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{},
      ),
      input: InputPreferences.fromMap(
        (map['input'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
      ),
      units: UnitPreferences.fromMap(
        (map['units'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
      ),
      developer: DeveloperPreferences.fromMap(
        (map['developer'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{},
      ),
      accessibility: AccessibilityPreferences.fromMap(
        (map['accessibility'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{},
      ),
    );
  }

  static AppSettings fromJson(String raw) {
    final parsed = jsonDecode(raw);
    if (parsed is! Map<String, dynamic>) {
      throw FormatException('Invalid settings JSON');
    }
    return AppSettings.fromMap(parsed);
  }
}

int _asInt(dynamic value, int fallback) {
  if (value is int) return value;
  if (value is double) return value.toInt();
  return fallback;
}

double _asDouble(dynamic value, double fallback) {
  if (value is double) return value;
  if (value is int) return value.toDouble();
  return fallback;
}

CalculatorPageId? _pageFromString(String raw) {
  try {
    return CalculatorPageId.values.firstWhere((e) => e.name == raw);
  } catch (_) {
    return null;
  }
}

List<CalculatorPageId> _pageListFromDynamic(
  dynamic value,
  List<CalculatorPageId> fallback,
) {
  if (value is! List) return fallback;
  final parsed = value
      .map((e) => _pageFromString(e.toString()))
      .whereType<CalculatorPageId>()
      .toList();
  if (parsed.isEmpty) return fallback;

  // Ensure every page exists exactly once.
  final dedup = <CalculatorPageId>{};
  final normalized = <CalculatorPageId>[];
  for (final page in parsed) {
    if (dedup.add(page)) normalized.add(page);
  }
  for (final page in CalculatorPageId.values) {
    if (dedup.add(page)) normalized.add(page);
  }
  return normalized;
}

Set<CalculatorPageId> _pageSetFromDynamic(dynamic value) {
  if (value is! List) return <CalculatorPageId>{};
  return value
      .map((e) => _pageFromString(e.toString()))
      .whereType<CalculatorPageId>()
      .toSet();
}
