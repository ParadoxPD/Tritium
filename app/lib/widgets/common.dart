import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Layout limits shared by every screen.
abstract final class Breakpoints {
  /// From this width on, navigation moves from the bottom to the side.
  static const rail = 600.0;

  /// From this width on, [TwoPane] puts its parts side by side.
  static const twoPane = 720.0;

  /// Forms and text never grow wider than this.
  static const maxContent = 1040.0;
}

/// Centers [child] and stops it from stretching across a wide screen.
class ContentWidth extends StatelessWidget {
  final Widget child;

  const ContentWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: Breakpoints.maxContent),
      child: child,
    ),
  );
}

/// Two parts of a page: side by side when there is room, else stacked.
class TwoPane extends StatelessWidget {
  final List<Widget> first;
  final List<Widget> second;

  const TwoPane({super.key, required this.first, required this.second});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < Breakpoints.twoPane) {
        return Gaps([...first, ...second]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Gaps(first)),
          const SizedBox(width: 16),
          Expanded(child: Gaps(second)),
        ],
      );
    },
  );
}

/// A full-width column with even spacing.
class Gaps extends StatelessWidget {
  final List<Widget> children;

  const Gaps(this.children, {super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: children,
  );
}

/// A screen opened on top of the main pages.
class ModePage extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget>? actions;

  const ModePage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(child: child),
      ),
    ),
  );
}

/// A card with a heading.
class SectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.primary,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Shows an outcome, or what went wrong. Screen readers announce changes.
class ResultCard extends StatelessWidget {
  final String title;
  final String text;
  final bool isError;

  const ResultCard(this.text, {super.key, this.title = 'Result'})
    : isError = false;

  const ResultCard.error(this.text, {super.key})
    : title = 'Error',
      isError = true;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final color = isError ? theme.error : theme.success;
    return Semantics(
      liveRegion: true,
      child: ThemedCard(
        color: Color.alphaBlend(color.withValues(alpha: 0.1), theme.surface),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: 8,
              children: [
                Icon(
                  isError ? Icons.error_outline : Icons.check_circle,
                  color: color,
                ),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.bold, color: color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(
              text,
              style: TextStyle(
                fontSize: 18,
                fontFamily: 'monospace',
                color: theme.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A text field for one number.
class NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  const NumberField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    decoration: InputDecoration(labelText: label, hintText: hint),
    onChanged: onChanged,
    onSubmitted: (_) => onSubmitted?.call(),
  );
}

/// Reads a number typed by the user; null when it is not a finite number.
double? parseNumber(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', ''));
  return value != null && value.isFinite ? value : null;
}
