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
    (
      'Base N',
      'Whole numbers in binary, octal, decimal and hexadecimal. The keypad '
          'shows only the digits of the chosen base.',
    ),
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
  Widget build(BuildContext context) => ModePage(
    title: 'Help & Guide',
    actions: [
      TextButton.icon(
        onPressed: () => showOnboardingDialog(context),
        icon: const Icon(Icons.tour_outlined),
        label: const Text('Quick Tour'),
      ),
    ],
    child: const TwoPane(
      first: [
        _TopicCard('Getting Started', _basics),
        _TopicCard('Tips', _tips),
      ],
      second: [_TopicCard('Pages', _reference)],
    ),
  );
}

/// Interactive 3-step welcome tour introducing the app.
Future<void> showOnboardingDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _OnboardingDialog(),
);

class _OnboardingDialog extends StatefulWidget {
  const _OnboardingDialog();

  @override
  State<_OnboardingDialog> createState() => _OnboardingDialogState();
}

class _OnboardingDialogState extends State<_OnboardingDialog> {
  static const _steps = [
    (
      'Scientific & Casio Modes',
      'Use the scientific keypad for fractions, complex numbers, calculus and '
          'statistics. Open the mode menu for equations, vectors, tables and graphs.',
    ),
    (
      'Everyday Tools & Quick Access',
      'Swipe up on the bottom bar (or tap the bolt on wide screens) to search '
          'all pages and 120+ offline tools for finance, health, dates and science.',
    ),
    (
      'Make It Yours',
      'Pick from 30 themes (or generate a custom pastel), reorder pages, and '
          'export or import your settings and memory variables in Settings.',
    ),
  ];

  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final (title, body) = _steps[_index];
    final isLast = _index == _steps.length - 1;
    return AlertDialog(
      title: Text('${_index + 1}/${_steps.length}  $title'),
      content: Text(body),
      actions: [
        if (_index > 0)
          TextButton(
            onPressed: () => setState(() => _index--),
            child: const Text('Back'),
          ),
        FilledButton(
          onPressed: isLast
              ? () => Navigator.pop(context)
              : () => setState(() => _index++),
          child: Text(isLast ? 'Done' : 'Next'),
        ),
      ],
    );
  }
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
