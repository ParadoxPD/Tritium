import 'package:app/services/random_generator_service.dart';
import 'package:app/tools/tool.dart';

final _service = RandomGeneratorService();

Tool _tool(
  String id,
  String name,
  List<ToolField> fields,
  Map<String, Object?> Function(ToolInput) compute,
) => Tool('random.$id', name, ToolCategory.random, fields, compute);

const _length = ToolField.whole('Length', '16', min: 1, max: 1000);

/// Random numbers, games, passwords, text and colors.
final randomTools = [
  _tool(
    'integers',
    'Random Whole Numbers',
    [
      const ToolField.whole('Minimum', '1'),
      const ToolField.whole('Maximum', '100'),
      const ToolField.whole('How many', '5', min: 1, max: 1000),
      ToolField.choice('Allow duplicates', ToolField.yesNo),
      ToolField.choice('Cryptographically secure', ToolField.yesNo),
    ],
    (i) => {
      'Numbers': _service.randomIntegers(
        i.whole(0),
        i.whole(1),
        i.whole(2),
        noDuplicates: !i.flag(3),
        secure: i.flag(4),
      ),
    },
  ),
  _tool(
    'decimal',
    'Random Decimal',
    const [
      ToolField.number('Minimum', '0'),
      ToolField.number('Maximum', '1'),
      ToolField.whole('Decimals', '4', min: 0, max: 15),
    ],
    (i) => {
      'Number': _service.randomDecimal(
        i.number(0),
        i.number(1),
        precision: i.whole(2),
      ),
    },
  ),
  _tool('dice', 'Dice', const [ToolField.text('Dice', '2d6+1')], (i) {
    final roll = _service.rollDiceNotation(i.text(0));
    return {'Total': roll.sum, 'Rolls': roll.rolls};
  }),
  _tool(
    'coins',
    'Coin Flips',
    const [
      ToolField.whole('Flips per run', '10', min: 1, max: 100000),
      ToolField.whole('Runs', '1', min: 1, max: 1000),
    ],
    (i) {
      final flips = i.whole(0);
      final runs = i.whole(1);
      if (flips == 1 && runs == 1) {
        return {'Result': _service.coinFlips(1).single};
      }
      if (runs == 1) {
        final stats = _service.coinFlipStats(flips);
        return {
          'Heads': stats.heads,
          'Tails': stats.tails,
          'Heads %': '${(stats.heads / flips * 100).toStringAsFixed(1)}%',
        };
      }
      var totalHeads = 0;
      var minHeads = flips;
      var maxHeads = 0;
      for (var r = 0; r < runs; r++) {
        final h = _service.coinFlipStats(flips).heads;
        totalHeads += h;
        if (h < minHeads) minHeads = h;
        if (h > maxHeads) maxHeads = h;
      }
      final totalFlips = flips * runs;
      return {
        'Total heads': totalHeads,
        'Total tails': totalFlips - totalHeads,
        'Average heads/run': totalHeads / runs,
        'Min heads/run': minHeads,
        'Max heads/run': maxHeads,
      };
    },
  ),
  _tool(
    'lottery',
    'Lottery Numbers',
    [
      ToolField.choice('Preset', ['Custom', 'Powerball', 'Mega Millions']),
      const ToolField.whole('Main numbers', '6', min: 1, max: 100),
      const ToolField.whole('Highest main number', '49', min: 1, max: 1000),
      const ToolField.whole('Bonus numbers', '1', min: 0, max: 100),
      const ToolField.whole('Highest bonus number', '10', min: 1, max: 1000),
    ],
    (i) {
      final (main, mainMax, bonus, bonusMax) = switch (i.choice(0)) {
        1 => (5, 69, 1, 26),
        2 => (5, 70, 1, 25),
        _ => (i.whole(1), i.whole(2), i.whole(3), i.whole(4)),
      };
      final picks = _service.lotteryQuickPick(
        mainCount: main,
        mainMax: mainMax,
        bonusCount: bonus,
        bonusMax: bonusMax,
      );
      return {
        'Main': picks.sublist(0, main),
        if (picks.length > main) 'Bonus': picks.sublist(main),
      };
    },
  ),
  _tool(
    'password',
    'Password',
    [
      _length,
      for (final kind in ['Uppercase', 'Lowercase', 'Digits', 'Symbols'])
        ToolField.choice(kind, ['Yes', 'No']),
      ToolField.choice('Avoid look-alikes (0, O, 1, l, I)', ToolField.yesNo),
      const ToolField.whole('Count', '1', min: 1, max: 20),
      ToolField.choice('Pronounceable', ToolField.yesNo),
    ],
    (i) {
      final count = i.whole(6);
      final pronounceable = i.flag(7);
      final options = PasswordOptions(
        length: i.whole(0),
        uppercase: !i.flag(1),
        lowercase: !i.flag(2),
        digits: !i.flag(3),
        symbols: !i.flag(4),
        excludeAmbiguous: i.flag(5),
      );
      String makeOne() => pronounceable
          ? _service.generatePronounceablePassword(
              length: options.length,
              uppercase: options.uppercase,
              digits: options.digits,
            )
          : _service.generatePassword(options);
      if (count == 1) {
        final password = makeOne();
        return {
          'Password': password,
          'Strength': _service.passwordStrength(password).name,
        };
      }
      final list = [for (var k = 0; k < count; k++) makeOne()];
      return {
        'Passwords': list.join('\n'),
        'Strength (first)': _service.passwordStrength(list.first).name,
      };
    },
  ),
  _tool(
    'strings',
    'Random Strings',
    const [_length, ToolField.text('Custom alphabet', 'ACGT')],
    (i) {
      final length = i.whole(0);
      return {
        'Alphanumeric': _service.randomAlphanumeric(length, secure: true),
        'Hex (bytes)': _service.randomHex(length, secure: true),
        'Base64 (bytes)': _service.randomBase64(length, secure: true),
        if (i.text(1).isNotEmpty)
          'Custom': _service.randomStringFromAlphabet(
            i.text(1),
            length,
            secure: true,
          ),
      };
    },
  ),
  _tool(
    'uuid',
    'UUID',
    [
      const ToolField.whole('How many', '1', min: 1, max: 50),
      ToolField.choice('Format', [
        'Standard',
        'Uppercase',
        'No hyphens',
        'URN',
      ]),
    ],
    (i) {
      final count = i.whole(0);
      String format(String id) => switch (i.choice(1)) {
        1 => id.toUpperCase(),
        2 => id.replaceAll('-', ''),
        3 => 'urn:uuid:$id',
        _ => id,
      };
      return count == 1
          ? {'UUID v4': format(_service.generateUuidV4())}
          : {
              'UUIDs': [
                for (var k = 0; k < count; k++)
                  format(_service.generateUuidV4()),
              ].join('\n'),
            };
    },
  ),
  _tool(
    'picker',
    'Pick & Shuffle',
    const [ToolField.text('Choices, separated by commas', 'red, green, blue')],
    (i) {
      final choices = [
        for (final part in i.text(0).split(','))
          if (part.trim().isNotEmpty) part.trim(),
      ];
      if (choices.isEmpty) throw ArgumentError('Enter at least one choice');
      final order = _service.randomIntegers(
        0,
        choices.length - 1,
        choices.length,
        noDuplicates: true,
      );
      return {
        'Picked': _service.randomLinePicker(choices),
        'Shuffled': [for (final k in order) choices[k]],
      };
    },
  ),
  _tool(
    'shuffle_text',
    'Shuffle Text',
    const [ToolField.text('Text', 'the quick brown fox')],
    (i) => {
      'Words': _service.shuffleWords(i.text(0)),
      'Letters': _service.shuffleLetters(i.text(0)),
    },
  ),
  _tool('lorem', 'Lorem Ipsum', const [
    ToolField.whole('Words', '30', min: 1, max: 2000),
  ], (i) => {'Text': _service.loremIpsum(words: i.whole(0))}),
  _tool(
    'colors',
    'Random Colors',
    const [ToolField.whole('Palette size', '5', min: 1, max: 100)],
    (i) {
      final (r, g, b) = _service.randomRgb();
      final (from, to) = _service.randomGradient();
      return {
        'Palette': _service.randomColorPalette(i.whole(0)),
        'RGB': 'rgb($r, $g, $b)',
        'Gradient': '$from → $to',
      };
    },
  ),
];
