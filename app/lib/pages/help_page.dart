import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// A heading and what the user should know about it.
typedef _Topic = (String title, String text);

/// How to use the app: gestures, features and what each page does.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  static const List<_Topic> _basics = [
    (
      'Quick Access',
      'Swipe up on the bottom bar, or tap the bolt on wide screens, to find '
          'pages and tools. Favorite and recent tools come first.',
    ),
    (
      'Display gestures',
      'Swipe up on the calculator display for =, and down for AC. Hold the '
          'result to copy it. Both can be turned off in Settings.',
    ),
    (
      'Floating calculator',
      'On Android, the picture-in-picture button above the display opens a '
          'small calculator over other apps.',
    ),
    (
      'Offline',
      'Everything is calculated on your device. For currencies, you enter the '
          'exchange rate yourself.',
    ),
  ];

  static const List<_Topic> _tips = [
    (
      'Memory',
      'STO stores the result in A to F, X, Y, Z or M. Settings can export, '
          'import and clear these variables.',
    ),
    (
      'History',
      'Search earlier calculations, tap one to use it again, or copy the '
          'whole list.',
    ),
    (
      'Pages',
      'Hide, reorder, pin and favorite pages in Settings. The first four are '
          'in the bottom bar of a phone.',
    ),
  ];

  static const List<_Topic> _reference = [
    (
      'Calculator',
      'Fractions, powers, roots, logarithms, trigonometry in degrees or '
          'radians, complex numbers, calculus and statistics. The mode menu '
          'opens equations, vectors, tables and more.',
    ),
    ('Matrix', 'Arithmetic, determinants, inverses and other operations.'),
    ('Base N', 'Whole numbers in binary, octal, decimal and hexadecimal.'),
    ('Modulo', 'Remainders, powers and inverses for a modulus.'),
    (
      'Functions',
      'Define f(x) once, then use it in every expression and in graphs.',
    ),
    (
      'Tools',
      'Small calculators for algebra, geometry, finance, health, dates, '
          'random values and science. The graph plotter and the stopwatch are '
          'at the top of the page.',
    ),
  ];

  @override
  Widget build(BuildContext context) => const ModePage(
    title: 'Help & Guide',
    child: TwoPane(
      first: [
        _TopicCard('Getting Started', _basics),
        _TopicCard('Tips', _tips),
      ],
      second: [_TopicCard('Pages', _reference)],
    ),
  );
}

class _TopicCard extends StatelessWidget {
  final String title;
  final List<_Topic> topics;

  const _TopicCard(this.title, this.topics);

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    return SectionCard(
      title: title,
      child: Gaps([
        for (final (title, text) in topics)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(text, style: TextStyle(color: theme.muted, height: 1.35)),
            ],
          ),
      ]),
    );
  }
}
