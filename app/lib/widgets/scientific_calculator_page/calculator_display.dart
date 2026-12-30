import 'package:app/core/eval_context.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/services/floating_window.dart';
import 'package:app/state/calculator_state.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/scientific_calculator_page/theme_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// The calculator screen: status indicators, the expression and the result.
///
/// Every part scrolls or shrinks when space is short, so no font size or
/// screen can make it overflow.
class CalculatorDisplay extends StatelessWidget {
  final FocusNode focusNode;
  final VoidCallback onModeMenu;

  /// Shows the history below the result, for tall side-by-side layouts.
  final bool showHistory;

  const CalculatorDisplay({
    super.key,
    required this.focusNode,
    required this.onModeMenu,
    this.showHistory = false,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CalculatorState>();
    final theme = context.watch<ThemeProvider>().currentTheme;
    final settings = context.watch<AppSettingsService>().settings;

    final screen = Column(
      children: [
        _StatusRow(onModeMenu: onModeMenu, showHistoryButton: !showHistory),
        Expanded(
          child: Align(
            alignment: Alignment.bottomRight,
            child: SingleChildScrollView(
              reverse: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _editor(context, state),
                  _result(context, state, settings.input.longPressActions),
                  _developerInfo(context, state),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: theme.displayBackground,
        border: Border(bottom: BorderSide(color: theme.subtle)),
      ),
      child: Column(
        children: [
          Expanded(
            child: settings.input.swipeGestures
                ? GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    // Up evaluates, down clears.
                    onVerticalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity < -300) state.evaluate();
                      if (velocity > 300) state.clear();
                    },
                    child: screen,
                  )
                : screen,
          ),
          if (showHistory) ...[
            const Divider(),
            const Expanded(child: HistoryList()),
          ],
        ],
      ),
    );
  }

  Widget _editor(BuildContext context, CalculatorState state) {
    final theme = context.read<ThemeProvider>().currentTheme;
    final isBasic = state.uiMode == CalculatorUIMode.basic;
    return TextField(
      key: const ValueKey('expression'),
      controller: state.controller,
      focusNode: focusNode,
      // Keeps the on-screen keyboard closed; a hardware keyboard still works.
      keyboardType: TextInputType.none,
      autocorrect: false,
      enableSuggestions: false,
      onSubmitted: (_) => state.evaluate(),
      onEditingComplete: () {}, // Enter must not take the focus away.
      scrollController: state.textScrollController,
      cursorColor: theme.primary,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontSize: isBasic ? 28 : 22,
        fontFamily: 'monospace',
        color: theme.displayText,
      ),
      decoration: const InputDecoration(
        filled: false,
        isDense: true,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: 4),
      ),
    );
  }

  Widget _result(BuildContext context, CalculatorState state, bool canCopy) {
    final theme = context.read<ThemeProvider>().currentTheme;
    final announce = context
        .read<AppSettingsService>()
        .settings
        .accessibility
        .screenReaderSupport;
    final text = state.display;
    final isBasic = state.uiMode == CalculatorUIMode.basic;

    return Semantics(
      liveRegion: announce,
      child: GestureDetector(
        onLongPress: canCopy
            ? () {
                Clipboard.setData(ClipboardData(text: text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Result copied'),
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            : null,
        child: state.hasError
            ? Text(
                text,
                key: const ValueKey('result'),
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 20, color: theme.error),
              )
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  text,
                  key: const ValueKey('result'),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: isBasic ? 48 : 36,
                    fontWeight: FontWeight.w600,
                    color: theme.displayText,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _developerInfo(BuildContext context, CalculatorState state) {
    final developer = context.read<AppSettingsService>().settings.developer;
    final trace = state.trace;
    final parts = [
      if (developer.showPerformanceMetrics && state.elapsed > Duration.zero)
        'Evaluated in ${state.elapsed.inMicroseconds} µs',
      if (developer.showCalculationSteps && trace != null)
        ['Steps', ...trace.steps].join('\n'),
      if (developer.showExpressionTree && trace != null) 'Tree\n${trace.tree}',
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    final theme = context.read<ThemeProvider>().currentTheme;
    return SizedBox(
      width: double.infinity,
      child: Text(
        parts.join('\n\n'),
        key: const ValueKey('developer info'),
        style: TextStyle(
          fontSize: 12,
          fontFamily: 'monospace',
          color: theme.muted,
        ),
      ),
    );
  }
}

/// SHIFT, ALPHA, HYP, angle unit and keypad mode, followed by menu buttons.
class _StatusRow extends StatelessWidget {
  final VoidCallback onModeMenu;
  final bool showHistoryButton;

  const _StatusRow({required this.onModeMenu, required this.showHistoryButton});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CalculatorState>();
    final theme = context.watch<ThemeProvider>().currentTheme;
    final background = theme.displayBackground;
    final isBasic = state.uiMode == CalculatorUIMode.basic;

    Widget chip(
      String label,
      String name,
      Color color,
      VoidCallback onTap, {
      bool isActive = true,
    }) => Tooltip(
      message: name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isActive ? 0.15 : 0),
            border: Border.all(
              color: color.withValues(alpha: isActive ? 1 : 0.4),
            ),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color.withValues(alpha: isActive ? 1 : 0.7),
            ),
          ),
        ),
      ),
    );

    Widget button(IconData icon, String tooltip, VoidCallback onPressed) =>
        IconButton(
          icon: Icon(icon, color: theme.muted, size: 22),
          tooltip: tooltip,
          visualDensity: VisualDensity.compact,
          onPressed: onPressed,
        );

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (!isBasic) ...[
                  chip(
                    'S',
                    'Shift',
                    theme.shiftColor(background),
                    state.toggleShift,
                    isActive: state.isShift,
                  ),
                  chip(
                    state.isStoreMode ? 'STO' : 'A',
                    'Alpha',
                    theme.alphaColor(background),
                    state.toggleAlpha,
                    isActive: state.isAlpha,
                  ),
                  chip(
                    'HYP',
                    'Hyperbolic',
                    theme.primary,
                    state.toggleHyp,
                    isActive: state.isHyp,
                  ),
                  chip(
                    state.angleMode == AngleMode.radians ? 'RAD' : 'DEG',
                    'Angle unit',
                    theme.primary,
                    state.toggleAngleMode,
                  ),
                ],
                chip(
                  isBasic ? 'BASIC' : 'SCI',
                  'Keypad mode',
                  theme.primary,
                  state.toggleUiMode,
                ),
              ],
            ),
          ),
        ),
        if (showHistoryButton)
          button(Icons.history, 'History', () => _showHistory(context)),
        if (FloatingWindow.isSupported)
          button(
            Icons.picture_in_picture_alt,
            'Floating calculator',
            () => _openFloating(context),
          ),
        button(Icons.apps, 'Mode Menu', onModeMenu),
        button(
          Icons.palette_outlined,
          'Themes',
          () => showDialog<void>(
            context: context,
            builder: (_) => const ThemeSettingsDialog(),
          ),
        ),
      ],
    );
  }

  Future<void> _openFloating(BuildContext context) async {
    if (await FloatingWindow.open() || !context.mounted) return;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Allow the floating calculator'),
        content: const Text(
          'To stay visible while you use other apps, Tritium needs the '
          'permission "Display over other apps". The calculator opens when '
          'you come back from the settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Open settings'),
          ),
        ],
      ),
    );
    if (agreed ?? false) await FloatingWindow.requestPermission();
  }

  void _showHistory(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => HistoryList(onSelected: () => Navigator.pop(sheet)),
  );
}

/// Earlier calculations, newest first. Tapping one brings it back.
class HistoryList extends StatefulWidget {
  final VoidCallback? onSelected;

  const HistoryList({super.key, this.onSelected});

  @override
  State<HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends State<HistoryList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CalculatorState>();
    final history = state.history;
    if (history.isEmpty) {
      return const Center(child: Text('No calculations yet'));
    }
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? history
        : [
            for (final e in history)
              if (e.expression.toLowerCase().contains(q) ||
                  e.result.toLowerCase().contains(q))
                e,
          ];
    return Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: TextField(
              key: const ValueKey('history search'),
              decoration: const InputDecoration(
                hintText: 'Search history',
                prefixIcon: Icon(Icons.search, size: 18),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length + 1,
              itemBuilder: (context, i) {
                if (i == filtered.length) {
                  return Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          final text = [
                            for (final e in filtered)
                              '${e.expression} = ${e.result}',
                          ].join('\n');
                          Clipboard.setData(ClipboardData(text: text));
                        },
                        icon: const Icon(Icons.copy_all, size: 18),
                        label: const Text('Copy'),
                      ),
                      TextButton.icon(
                        onPressed: state.clearHistory,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Clear history'),
                      ),
                    ],
                  );
                }
                final entry = filtered[i];
                return ListTile(
                  dense: true,
                  title: Text(entry.expression, textAlign: TextAlign.right),
                  subtitle: Text(
                    '= ${entry.result}',
                    textAlign: TextAlign.right,
                  ),
                  onTap: () {
                    state.recall(entry);
                    widget.onSelected?.call();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
