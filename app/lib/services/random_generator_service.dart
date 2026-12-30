import 'dart:convert';
import 'dart:math';

enum PasswordStrength { weak, medium, strong }

class DiceRollResult {
  final String notation;
  final List<int> rolls;
  final int modifier;

  const DiceRollResult({
    required this.notation,
    required this.rolls,
    required this.modifier,
  });

  int get sum => rolls.fold<int>(modifier, (acc, value) => acc + value);
}

class CoinFlipStats {
  final int heads;
  final int tails;

  const CoinFlipStats({required this.heads, required this.tails});

  int get total => heads + tails;
}

class PasswordOptions {
  final int length;
  final bool uppercase;
  final bool lowercase;
  final bool digits;
  final bool symbols;
  final bool excludeAmbiguous;

  const PasswordOptions({
    this.length = 16,
    this.uppercase = true,
    this.lowercase = true,
    this.digits = true,
    this.symbols = true,
    this.excludeAmbiguous = false,
  });
}

class RandomGeneratorService {
  final Random _defaultRandom;
  final Random _secureRandom;

  RandomGeneratorService({Random? random, Random? secureRandom})
      : _defaultRandom = random ?? Random(),
        _secureRandom = secureRandom ?? Random.secure();

  Random _random(bool secure) => secure ? _secureRandom : _defaultRandom;

  int randomInt(int min, int max, {bool secure = false}) {
    if (max < min) {
      throw ArgumentError('max must be >= min');
    }
    final rng = _random(secure);
    return min + rng.nextInt(max - min + 1);
  }

  double randomDecimal(
    double min,
    double max, {
    int precision = 2,
    bool secure = false,
  }) {
    if (max < min) {
      throw ArgumentError('max must be >= min');
    }
    final rng = _random(secure);
    final value = min + (max - min) * rng.nextDouble();
    final factor = pow(10, precision).toDouble();
    return (value * factor).round() / factor;
  }

  List<int> randomIntegers(
    int min,
    int max,
    int count, {
    bool noDuplicates = false,
    bool secure = false,
  }) {
    if (count < 0) {
      throw ArgumentError('count must be non-negative');
    }
    if (noDuplicates && count > (max - min + 1)) {
      throw ArgumentError('Not enough unique values in range');
    }
    final values = <int>[];
    final seen = <int>{};
    while (values.length < count) {
      final value = randomInt(min, max, secure: secure);
      if (!noDuplicates || seen.add(value)) {
        values.add(value);
      }
    }
    return values;
  }

  DiceRollResult rollDice(
    int diceCount,
    int sides, {
    int modifier = 0,
    bool secure = false,
  }) {
    if (diceCount <= 0 || sides <= 0) {
      throw ArgumentError('diceCount and sides must be positive');
    }
    final rolls = randomIntegers(
      1,
      sides,
      diceCount,
      noDuplicates: false,
      secure: secure,
    );
    return DiceRollResult(
      notation: '${diceCount}d$sides${modifier >= 0 ? '+' : ''}$modifier',
      rolls: rolls,
      modifier: modifier,
    );
  }

  DiceRollResult rollDiceNotation(String notation, {bool secure = false}) {
    final match = RegExp(r'^(\d+)d(\d+)([+-]\d+)?$').firstMatch(notation.trim());
    if (match == null) {
      throw ArgumentError('Invalid dice notation. Example: 3d6+2');
    }
    final count = int.parse(match.group(1)!);
    final sides = int.parse(match.group(2)!);
    final modifier = int.parse(match.group(3) ?? '0');
    return rollDice(count, sides, modifier: modifier, secure: secure);
  }

  List<int> lotteryQuickPick({
    required int mainCount,
    required int mainMax,
    int bonusCount = 0,
    int bonusMax = 0,
    bool secure = true,
  }) {
    final picks = randomIntegers(
      1,
      mainMax,
      mainCount,
      noDuplicates: true,
      secure: secure,
    )..sort();
    if (bonusCount > 0) {
      final bonus = randomIntegers(
        1,
        bonusMax,
        bonusCount,
        noDuplicates: true,
        secure: secure,
      )..sort();
      return [...picks, ...bonus];
    }
    return picks;
  }

  List<String> coinFlips(int count, {bool secure = false}) {
    final rng = _random(secure);
    return List.generate(count, (_) => rng.nextBool() ? 'Heads' : 'Tails');
  }

  CoinFlipStats coinFlipStats(int count, {bool secure = false}) {
    final flips = coinFlips(count, secure: secure);
    final heads = flips.where((result) => result == 'Heads').length;
    return CoinFlipStats(heads: heads, tails: count - heads);
  }

  String generatePassword(PasswordOptions options, {bool secure = true}) {
    const uppercase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const lowercase = 'abcdefghijklmnopqrstuvwxyz';
    const digits = '0123456789';
    const symbols = '!@#%^&*()-_=+[]{};:,.?/';
    const ambiguous = '0O1lI';

    final buffer = StringBuffer();
    if (options.uppercase) buffer.write(uppercase);
    if (options.lowercase) buffer.write(lowercase);
    if (options.digits) buffer.write(digits);
    if (options.symbols) buffer.write(symbols);

    var charset = buffer.toString();
    if (charset.isEmpty) {
      throw ArgumentError('At least one character set must be enabled');
    }

    if (options.excludeAmbiguous) {
      charset = charset
          .split('')
          .where((char) => !ambiguous.contains(char))
          .join();
    }

    final rng = _random(secure);
    return List.generate(options.length, (_) {
      return charset[rng.nextInt(charset.length)];
    }).join();
  }

  PasswordStrength passwordStrength(String password) {
    int score = 0;
    if (password.length >= 12) score++;
    if (RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (RegExp(r'[a-z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;

    if (score <= 2) return PasswordStrength.weak;
    if (score <= 4) return PasswordStrength.medium;
    return PasswordStrength.strong;
  }

  String randomAlphanumeric(int length, {bool secure = false}) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final rng = _random(secure);
    return List.generate(length, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  String randomHex(int byteLength, {bool secure = false}) {
    final rng = _random(secure);
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  String randomBase64(int byteLength, {bool secure = false}) {
    final rng = _random(secure);
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return base64Encode(bytes);
  }

  String randomStringFromAlphabet(
    String alphabet,
    int length, {
    bool secure = false,
  }) {
    if (alphabet.isEmpty) {
      throw ArgumentError('Alphabet cannot be empty');
    }
    final rng = _random(secure);
    return List.generate(length, (_) => alphabet[rng.nextInt(alphabet.length)]).join();
  }

  String shuffleWords(String text, {bool secure = false}) {
    final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    _shuffle(words, secure: secure);
    return words.join(' ');
  }

  String shuffleLetters(String text, {bool secure = false}) {
    final chars = text.split('');
    _shuffle(chars, secure: secure);
    return chars.join();
  }

  String randomLinePicker(List<String> lines, {bool secure = false}) {
    if (lines.isEmpty) {
      throw ArgumentError('lines cannot be empty');
    }
    return lines[randomInt(0, lines.length - 1, secure: secure)];
  }

  String loremIpsum({int words = 20, bool secure = false}) {
    const corpus = [
      'lorem',
      'ipsum',
      'dolor',
      'sit',
      'amet',
      'consectetur',
      'adipiscing',
      'elit',
      'sed',
      'do',
      'eiusmod',
      'tempor',
      'incididunt',
      'ut',
      'labore',
      'et',
      'dolore',
      'magna',
      'aliqua',
    ];
    final rng = _random(secure);
    return List.generate(words, (_) => corpus[rng.nextInt(corpus.length)]).join(' ');
  }

  String generateUuidV4({bool secure = true}) {
    final rng = _random(secure);
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  String randomHexColor({bool secure = false}) {
    final r = randomInt(0, 255, secure: secure).toRadixString(16).padLeft(2, '0');
    final g = randomInt(0, 255, secure: secure).toRadixString(16).padLeft(2, '0');
    final b = randomInt(0, 255, secure: secure).toRadixString(16).padLeft(2, '0');
    return '#$r$g$b';
  }

  (int, int, int) randomRgb({bool secure = false}) {
    return (
      randomInt(0, 255, secure: secure),
      randomInt(0, 255, secure: secure),
      randomInt(0, 255, secure: secure),
    );
  }

  List<String> randomColorPalette(int count, {bool secure = false}) {
    return List.generate(count, (_) => randomHexColor(secure: secure));
  }

  (String, String) randomGradient({bool secure = false}) {
    return (randomHexColor(secure: secure), randomHexColor(secure: secure));
  }

  void _shuffle<T>(List<T> list, {bool secure = false}) {
    final rng = _random(secure);
    for (int i = list.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final temp = list[i];
      list[i] = list[j];
      list[j] = temp;
    }
  }
}
