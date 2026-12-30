# Architecture

Tritium is a Flutter app in [`app/`](../app). This document explains how the code is divided, how a calculation runs, and where to add things. Details of a class are in its doc comment.

## Layers

```mermaid
flowchart TD
  main["main.dart: creates and connects everything"]
  ui["pages/ and widgets/"]
  state["state/: ChangeNotifiers"]
  tools["tools/: tools as data"]
  services["services/ and repositories/"]
  engine["core/engine.dart: EvaluationEngine"]
  math["core/math/: pure functions"]

  main --> ui
  ui --> state
  ui --> tools
  ui --> services
  state --> engine
  state --> services
  tools --> services
  services --> engine
  services --> math
  engine --> math
```

Dependencies point down only.

| Folder | Contents | Rule |
| --- | --- | --- |
| `core/math/` | Calculus, complex numbers, equations, graphs (sampling, visible range, grid), linear algebra, number theory, statistics | Pure functions. No Flutter, no state. |
| `core/engine/` | Tokenizer, parser, binder, evaluator, built-in functions | Used only through `EvaluationEngine`. |
| `models/` | Settings, custom functions, units | Immutable data. |
| `repositories/`, `services/` | Saved data, unit conversion, finance, geometry, health, dates, random values, science | Bad input throws an `ArgumentError` whose message can be shown to the user. |
| `state/` | Calculator, matrix and modulo state; stopwatch and countdown; the keypad layout as data | No widgets, so it can be tested without a UI. |
| `tools/` | The 127 small calculators of the Tools page | Fields and a function; no UI code. |
| `pages/`, `widgets/` | Screens and shared parts | No maths. |
| `theme/` | 30 themes and the accessible variants | Widgets take colours from the current theme. |

`createApp()` in `main.dart` creates the services, loads the saved data and provides them with `provider`. The widget tests start the app through the same function.

## How an expression is evaluated

```mermaid
flowchart LR
  text["2sin(π÷6)"] --> Tokenizer --> Parser --> Binder --> Evaluator --> result["EngineSuccess or EngineError"]
```

1. **Tokenizer** splits the text. It knows the defined names, so `AB` can mean `A × B` while a function name stays whole.
2. **Parser** builds a syntax tree by recursive descent, one method per precedence level.
3. **Binder** checks that every name exists and separates variables, constants and functions.
4. **Evaluator** computes a `Value`: a number, complex number, vector, matrix or record.

`EvaluationEngine.evaluate` never throws. It returns an `EngineSuccess`, or an `EngineError` with a type, a message and, where known, a position and a hint.

The engine also holds what outlives one calculation: memory variables, `Ans` and custom functions. Code that evaluates in the background, such as the function table, passes `updateAns: false` so the user's `Ans` stays as it was.

### Precedence, loosest first

| Level | Operators | Note |
| --- | --- | --- |
| Comparison | `== != < > <= >=` | |
| Additive | `+ -` | |
| Multiplicative | `× ÷ %` | `%` before a factor is modulo: `7 % 3` |
| Implicit and sign | `2π`, `3(4)`, `-x` | `6÷2(3)` is 1, and `-2^2` is -4 |
| Power | `^` | Right-associative: `2^3^2` is 512 |
| Postfix | `! %` | `%` otherwise means percent: `50%` |
| Root | `√x`, `3√8` | A number before `√` is the index of the root |

### Numerical rules

- Numbers are 64-bit floats. Results that would only show rounding noise, such as `sin(π)`, are cleaned up.
- Integer functions such as `gcd` reject values above 2^53, where floats are no longer exact. The Base N and Modulo pages use `BigInt` and have no such limit.
- Even roots of negative numbers are complex: `√(-4)` is `2i`. Odd roots stay real: `(-8)^(1÷3)` is -2.
- Division by zero and values outside a function's domain are errors. `NaN` and infinity are not shown as results.
- User functions may nest 50 calls deep, which stops endless recursion.

## State and saved data

A page reads its state with `context.watch` and calls methods on it. The state calls `notifyListeners`, and the page rebuilds. For example, a tap on `=`:

1. `CalculatorKeypad` reports the `CalculatorKey`.
2. `ScientificCalculatorPage` handles keys that open a screen and passes the rest to `CalculatorState.press`.
3. `CalculatorState` evaluates the text, stores the result and history, and notifies.
4. `CalculatorDisplay` rebuilds.

Everything is stored on the device in shared preferences:

| Key | Data | Owner |
| --- | --- | --- |
| `app_settings_v1` | All settings as JSON | `AppSettingsService` |
| `memory_variables` | A to F, X, Y, Z, M | `AppSettingsService` |
| `custom_functions` | Functions made by the user | `FunctionRepository` |
| `calculation_history`, `ui_mode` | Last 50 calculations; basic or scientific keypad | `CalculatorState` |
| `quick_access_*` | Recent and favorite tools | `QuickAccessService` |
| `selected_theme`, `selected_theme_group`, `pastel_seed` | Theme | `ThemeProvider` |

Unreadable saved data falls back to defaults, so it cannot stop the app from starting.

## Responsive layout

Layouts follow the space they get, not the type of device, so split screen and resized windows work as well. The limits are in `Breakpoints` in `widgets/common.dart`.

| Condition | Layout |
| --- | --- |
| Window narrower than 600 | Bottom bar: four pages and "More" |
| Window 600 or wider | Navigation rail at the side |
| Page content 720 or wider | `TwoPane` puts input and results side by side |
| Any wide screen | Content stops growing at 1040 |
| Calculator at least 560 wide and clearly wider than tall | Display beside the keypad instead of above it |

Build main pages from `AppPage`, and screens opened on top of them from `ModePage`. Both scroll and limit the width. Use `TwoPane` and `SectionCard` inside.

## Android home-screen widgets

The light and dark widgets run without Flutter, so they cannot use the Dart engine. `WidgetCalculator.kt` is a small evaluator with the same precedence rules for the keys the widget has. It differs in two ways: it has no complex numbers, and a number before `√` multiplies the root. If you change precedence in the parser, change it here too.

The unit converter widget works the same way: `UnitConverterCore.kt` holds the units, the input rules and the number format, and `UnitConverterWidget.kt` only draws and saves. Each placed widget has its own units, input and favorite.

## Floating calculator

Android's own picture-in-picture shows a window but does not pass touches to it, so the floating calculator is an overlay window.

```mermaid
flowchart LR
  app["App: CalculatorDisplay"] -- "open, refresh" --> activity["MainActivity.kt"]
  activity --> service["FloatingCalculatorService.kt"]
  service -- "runs floatingMain" --> window["Second Flutter engine: FloatingApp"]
  window -- "copy, setCollapsed, openApp, close" --> service
```

- **Two engines.** The window has its own Dart memory and shares only the saved data with the app. It reads the theme, settings and memory variables when it opens and writes nothing, so neither can overwrite the other.
- **Changes in the app.** When the user leaves the app, `refresh` makes an open window read the theme and settings again.
- **Division of work.** Kotlin owns the window: position, dragging, size, clipboard and vibration. Dart draws the content and follows the height it is given.
- **Shared values.** The channel name, `floatingMain` and the height of the title bar exist on both sides. `floating_test.dart` checks that they match.
- **Google Play.** The `specialUse` foreground service must be explained in the Play Console when the app is submitted.

## Builds and releases

The `Makefile` is the one place for commands; the sessionizer and the GitHub workflows call it. `scripts/next_version.sh` works out the next version from the tags, and the version code is the number of commits. `.github/workflows/release.yml` describes the release steps.

## Adding things

**A tool:** add a `Tool` to the list of its category in `lib/tools/`. It then appears in the list and in search, and gets a form. `tools_test.dart` runs every tool with its example values and with extreme input. Never change the `id` of an existing tool, because favorites are saved by it.

```dart
Tool(
  'geometry.square', 'Square', ToolCategory.geometry,
  const [ToolField.number('Side', '4')],
  (input) => {'Area': positive(input.number(0), 'Side') * input.number(0)},
)
```

**A function for expressions:** add it to a `LibraryModule` in `lib/core/engine/library/`. A new module must be listed in `StandardLibrary`. Put longer maths in `core/math/`.

**A main page:** add a value to `CalculatorPageId` and its label, icon and widget to `pages/page_info.dart`. Navigation, page settings and the layout tests include it automatically.

**A theme:** extend `AppThemeData`, then add it to `ThemeType` and to `getThemeData` and the dark or light list in `ThemeProvider`.

## Tests

| Location | What it checks |
| --- | --- |
| `test/core/`, `test/services/` | Maths, engine and services, including edge cases |
| `test/property_fuzz_test.dart` | Random expressions, compared with the `math_expressions` package |
| `test/state/` | State classes; every keypad key |
| `test/tools_test.dart` | Every tool |
| `test/widget/*_flow_test.dart` | What a user does on each page, in the real app |
| `test/widget/floating_test.dart` | The floating calculator and its calls to Android |
| `test/widget/responsive_test.dart` | Every page at phone, tablet and split-screen sizes, with normal and large text. An overflow fails the test. |
| `android/app/src/test/` | The calculator and unit converter of the home-screen widgets |

Widget tests use `AppDriver` (`test/widget/app_driver.dart`) to open pages and press keys.
