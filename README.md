# Tritium

A free, open-source calculator built with Flutter: a scientific calculator in the style of the Casio fx-991EX, unit conversion, and 96 everyday tools. It works offline and has no ads, accounts or tracking.

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](LICENSE)

- [Features](#features)
- [Run it](#run-it)
- [Using the calculator](#using-the-calculator)
- [Development](#development)
- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap](app/TODO.md)

## Features

**Calculator**
- Basic and scientific keypads with SHIFT, ALPHA and HYP
- Complex numbers, vectors, matrices, fractions, percentages and memory variables
- Numerical integrals, derivatives and sums
- Statistics with regression, equations, function tables and vectors
- Physical constants and history

**Other pages**
- **Matrix:** arithmetic, determinant, inverse, rank, transpose
- **Modulo:** modular arithmetic with integers of any size
- **Base N:** binary, octal, decimal and hexadecimal, of any size
- **Convert:** 215 units in 56 categories
- **Functions:** your own functions, usable in every expression
- **Tools:** numbers and algebra, geometry, finance, health, dates and random values, with search and favorites

**Appearance and settings**
- 30 themes, including pastel themes from a colour you pick
- High contrast, color-blind and large-text modes
- Layouts for phones, tablets, landscape and split screen
- Precision, number format, angle unit, unit system, and the order of the pages
- Light and dark calculator widgets for the Android home screen

Currency conversion uses an exchange rate that you enter; the app never goes online.

## Run it

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) with Dart 3.10.3 or later. The Flutter project is in the `app` folder.

```bash
git clone https://github.com/ParadoxPD/Tritium.git
cd Tritium/app
flutter pub get
flutter run
```

To build a release, run `flutter build` with `apk`, `appbundle`, `ios`, `web`, `windows`, `macos` or `linux`. Android release builds are signed with the debug key until you configure your own in `app/android/app/build.gradle.kts`, which a store release needs.

## Using the calculator

Press `Sci` to switch to the scientific keypad.

| To | Do this |
| --- | --- |
| Use the small label at the top left of a key | `SHIFT`, then the key |
| Use the small label at the top right | `ALPHA`, then the key |
| Store a value in A | Type it, then `SHIFT` `RCL` (STO), the key labelled A, and `=` |
| Recall a variable | `RCL`, then choose it |
| Switch between radians and degrees | `SHIFT` `Ans` (DRG) |
| Show the result as a fraction | `SHIFT` `=`, or hold `=` |
| Clear everything | `AC`, or hold `DEL` |
| Open statistics, tables, equations or vectors | `MODE` |

How expressions are read:

| Input | Result | Why |
| --- | --- | --- |
| `-2^2` | -4 | The power comes before the sign |
| `2^3^2` | 512 | Powers are worked out from the right |
| `6÷2(3)` | 1 | A product without a sign comes before division |
| `3√8` | 2 | A number before `√` is the index of the root |
| `50%` | 0.5 | Percent |
| `7%3` | 1 | Remainder |
| `√(-4)` | 2i | Complex result |
| `det([1,2;3,4])` | -2 | Rows are separated by `;` |

## Development

Run these in `app/`; all three should pass before a commit:

```bash
dart format lib test
flutter analyze
flutter test
```

Use `flutter test --coverage` for a coverage report in `coverage/lcov.info`. The tests of the Android widget run with `./gradlew :app:testDebugUnitTest` in `app/android`, after a first Android build.

[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) explains the structure and how to add a tool, function, page or theme.

### Contributing

Bug reports and pull requests are welcome in the [issues](https://github.com/ParadoxPD/Tritium/issues). For a code change, please add a test, and start the commit message with its type: `feat:`, `fix:`, `docs:`, `refactor:`, `test:` or `chore:`.

## License

[MIT](LICENSE). Inspired by the Casio fx-991EX, WolframAlpha, Desmos and RealCalc. Contact: [contact@paradoxpd.tech](mailto:contact@paradoxpd.tech)
