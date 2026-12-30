import 'dart:convert';
import 'dart:math';

import 'package:app/services/validation.dart';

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

/// Random numbers, dice, coins, passwords, identifiers and colours.
class RandomGeneratorService {
  final Random _defaultRandom;
  final Random _secureRandom;

  RandomGeneratorService({Random? random, Random? secureRandom})
    : _defaultRandom = random ?? Random(),
      _secureRandom = secureRandom ?? Random.secure();

  Random _random(bool secure) => secure ? _secureRandom : _defaultRandom;

  int randomInt(int min, int max, {bool secure = false}) {
    _checkBounds(min, max);
    return min + _below(max - min + 1, _random(secure));
  }

  static void _checkBounds(num min, num max) {
    if (max < min) throw ArgumentError('Maximum must not be below minimum');
  }

  static const _twoTo32 = 4294967296;
  static const _twoTo53 = 9007199254740992;

  /// Uniform integer in `[0, span)`. `Random.nextInt` stops at 2^32, so larger
  /// spans combine two draws and reject the values that would cause bias.
  static int _below(int span, Random rng) {
    if (span <= 0 || span > _twoTo53) throw ArgumentError('Range is too large');
    if (span <= _twoTo32) return rng.nextInt(span);
    final limit = _twoTo53 - _twoTo53 % span;
    while (true) {
      final value = rng.nextInt(1 << 21) * _twoTo32 + rng.nextInt(_twoTo32);
      if (value < limit) return value % span;
    }
  }

  double randomDecimal(
    double min,
    double max, {
    int precision = 2,
    bool secure = false,
  }) {
    _checkBounds(min, max);
    inRange(precision, 0, 15, 'Precision');
    final value = min + (max - min) * _random(secure).nextDouble();
    // Rounding may step just outside the bounds.
    return double.parse(value.toStringAsFixed(precision)).clamp(min, max);
  }

  List<int> randomIntegers(
    int min,
    int max,
    int count, {
    bool noDuplicates = false,
    bool secure = false,
  }) {
    nonNegative(count, 'Count');
    _checkBounds(min, max);
    if (!noDuplicates) {
      return List.generate(count, (_) => randomInt(min, max, secure: secure));
    }
    final span = max - min + 1;
    if (count > span) {
      throw ArgumentError('Not enough unique values in range');
    }
    // Floyd's algorithm: exactly `count` draws, even to use up a whole range.
    final picked = <int>{};
    for (var i = span - count; i < span; i++) {
      final value = _below(i + 1, _random(secure));
      picked.add(picked.contains(value) ? i : value);
    }
    final values = [for (final offset in picked) min + offset];
    _shuffle(values, secure: secure);
    return values;
  }

  DiceRollResult rollDice(
    int diceCount,
    int sides, {
    int modifier = 0,
    bool secure = false,
  }) {
    inRange(diceCount, 1, 1000, 'Number of dice');
    inRange(sides, 1, 1000000, 'Number of sides');
    final rolls = randomIntegers(
      1,
      sides,
      diceCount,
      noDuplicates: false,
      secure: secure,
    );
    return DiceRollResult(
      notation:
          '${diceCount}d$sides${switch (modifier) {
            0 => '',
            > 0 => '+$modifier',
            _ => '$modifier',
          }}',
      rolls: rolls,
      modifier: modifier,
    );
  }

  DiceRollResult rollDiceNotation(String notation, {bool secure = false}) {
    final match = RegExp(
      r'^(\d+)[dD](\d+)([+-]\d+)?$',
    ).firstMatch(notation.replaceAll(' ', ''));
    if (match == null) {
      throw ArgumentError('Invalid dice notation. Example: 3d6+2');
    }
    // Out-of-range numbers become 0 here and are rejected by `rollDice`.
    final count = int.tryParse(match.group(1)!) ?? 0;
    final sides = int.tryParse(match.group(2)!) ?? 0;
    final modifier = int.tryParse(match.group(3) ?? '0') ?? 0;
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
    nonNegative(count, 'Count');
    return List.generate(count, (_) => rng.nextBool() ? 'Heads' : 'Tails');
  }

  CoinFlipStats coinFlipStats(int count, {bool secure = false}) {
    final flips = coinFlips(count, secure: secure);
    final heads = flips.where((result) => result == 'Heads').length;
    return CoinFlipStats(heads: heads, tails: count - heads);
  }

  /// Generates a password with at least one character of every enabled kind.
  /// Generates a pronounceable password of [length] characters alternating
  /// consonants and vowels, with optional [uppercase] and [digits].
  String generatePronounceablePassword({
    int length = 12,
    bool uppercase = true,
    bool digits = false,
    bool secure = true,
  }) {
    inRange(length, 4, 256, 'Length');
    const consonants = 'bcdfghjklmnpqrstvwxyz';
    const vowels = 'aeiou';
    final random = _random(secure);
    final letterCount = digits && length > 4 ? length - 2 : length;
    final buffer = StringBuffer();
    for (var i = 0; i < letterCount; i++) {
      final pool = i.isEven ? consonants : vowels;
      var ch = pool[random.nextInt(pool.length)];
      if (uppercase && i == 0) ch = ch.toUpperCase();
      buffer.write(ch);
    }
    for (var i = letterCount; i < length; i++) {
      buffer.write(random.nextInt(10));
    }
    return buffer.toString();
  }

  String generatePassword(PasswordOptions options, {bool secure = true}) {
    const ambiguous = '0O1lI';
    final kinds = [
      if (options.uppercase) 'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
      if (options.lowercase) 'abcdefghijklmnopqrstuvwxyz',
      if (options.digits) '0123456789',
      if (options.symbols) '!@#%^&*()-_=+[]{};:,.?/',
    ];
    if (kinds.isEmpty) {
      throw ArgumentError('At least one character set must be enabled');
    }
    inRange(options.length, kinds.length, 256, 'Length');
    if (options.excludeAmbiguous) {
      for (var i = 0; i < kinds.length; i++) {
        kinds[i] = kinds[i]
            .split('')
            .where((c) => !ambiguous.contains(c))
            .join();
      }
    }

    final rng = _random(secure);
    String pick(String from) => from[rng.nextInt(from.length)];
    final all = kinds.join();
    final characters = [
      ...kinds.map(pick),
      for (var i = kinds.length; i < options.length; i++) pick(all),
    ];
    _shuffle(characters, secure: secure);
    return characters.join();
  }

  PasswordStrength passwordStrength(String password) {
    if (password.length < 8) return PasswordStrength.weak;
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
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final rng = _random(secure);
    return List.generate(
      length,
      (_) => chars[rng.nextInt(chars.length)],
    ).join();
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
    return List.generate(
      length,
      (_) => alphabet[rng.nextInt(alphabet.length)],
    ).join();
  }

  String shuffleWords(String text, {bool secure = false}) {
    final words = text
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    _shuffle(words, secure: secure);
    return words.join(' ');
  }

  String shuffleLetters(String text, {bool secure = false}) {
    // Runes, not code units, so that emoji are not torn apart.
    final chars = text.runes.map(String.fromCharCode).toList();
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
    return List.generate(
      words,
      (_) => corpus[rng.nextInt(corpus.length)],
    ).join(' ');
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
    final r = randomInt(
      0,
      255,
      secure: secure,
    ).toRadixString(16).padLeft(2, '0');
    final g = randomInt(
      0,
      255,
      secure: secure,
    ).toRadixString(16).padLeft(2, '0');
    final b = randomInt(
      0,
      255,
      secure: secure,
    ).toRadixString(16).padLeft(2, '0');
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
