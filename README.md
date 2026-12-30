# Tritium

A free, open-source calculator built with Flutter: a scientific calculator in the style of the Casio fx-991EX, unit conversion, and 127 everyday tools. It works offline and has no ads, accounts or tracking.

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
- **Base N:** binary, octal, decimal and hexadecimal, of any size, with a keypad for each base
- **Convert:** 215 units in 56 categories
- **Functions:** your own functions, usable in every expression
- **Tools:** numbers and algebra, geometry, finance, health, dates, random values and science, with search and favorites
- **Quick Access:** swipe up on the bottom bar to find any page or tool
- **Graph plotter** with a draggable tracer, pinch zoom, roots and intersections, and a **stopwatch and timer**

**Appearance and settings**
- 30 themes, including pastel themes from a colour you pick
- High contrast, color-blind and large-text modes
- Layouts for phones, tablets, landscape and split screen
- Precision, number format, angle unit, unit system, and the order of the pages
- Light and dark calculator widgets and a unit converter widget for the Android home screen
- A floating calculator that stays on top of other apps (Android)

Currency conversion uses an exchange rate that you enter; the app never goes online.

## Run it

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) with Dart 3.10.3 or later. The Flutter project is in the `app` folder.

```bash
git clone https://github.com/ParadoxPD/Tritium.git
cd Tritium/app
flutter pub get
flutter run
```

On macOS and Linux, the `Makefile` in the main folder has a command for every task. Run `make` for the full list; these are the common ones:

| Command | What it does |
| --- | --- |
| `make run` | Debug on a device (`DEVICE=id` to choose one) |
| `make run-phone`, `make run-emulator` | Debug on the phone or emulator set at the top of the `Makefile` |
| `make check` | Formatting, analysis and tests |
| `make apk` | Release APK in `release/` |
| `make install` | The same, and install it over USB |

For other platforms, run `flutter build` in `app` with `ios`, `web`, `windows`, `macos` or `linux`.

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

### Floating calculator

Tap the picture-in-picture button above the result. The first time, Android asks you to allow Tritium to display over other apps. Drag the title bar to move the window. Its buttons copy the result, collapse the window, open the app and close the window. Calculations in the window are not added to the history.

### How expressions are read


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

Run `make check` before a commit. `make coverage` also measures the test coverage, and `make test-android` tests the Android widget. GitHub runs the same checks for every push to `main` and every pull request.

[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) explains the structure and how to add a tool, function, page or theme.

### Releases

Versions follow the git tags, such as `v0.3.0` or `v0.3.0-beta.1`. There are three ways to make a release:

- On GitHub, open **Actions > Release > Run workflow** and choose which part of the version goes up and the channel.
- Run `make release BUMP=minor CHANNEL=beta`, which starts the same workflow. `make next-version BUMP=minor CHANNEL=beta` shows the version first.
- Push a tag, to release exactly that version.

The workflow runs all checks, builds and signs the APK, and publishes it with its checksum and a list of changes. Alpha, beta and rc versions are marked as pre-releases.

It needs a signing key, which you set up once:

1. Run `make keystore` and create `key.properties` as it explains.
2. Run `make signing-secrets` to store the key in the repository's secrets.
3. Back up the keystore and its password. Without them you cannot publish updates that install over earlier versions.

### Contributing

Bug reports and pull requests are welcome in the [issues](https://github.com/ParadoxPD/Tritium/issues). For a code change, please add a test, and start the commit message with its type: `feat:`, `fix:`, `docs:`, `refactor:`, `test:` or `chore:`.

## License

[MIT](LICENSE). Inspired by the Casio fx-991EX, WolframAlpha, Desmos and RealCalc. Contact: [contact@paradoxpd.tech](mailto:contact@paradoxpd.tech)
