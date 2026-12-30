import 'package:app/services/app_settings_service.dart';
import 'package:app/services/floating_window.dart';
import 'package:app/state/calculator_keys.dart';
import 'package:app/state/calculator_state.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/scientific_calculator_page/calculator_keypad.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The basic calculator in a small window over other apps, in the theme and
/// with the settings of the app.
class FloatingApp extends StatefulWidget {
  const FloatingApp({super.key});

  @override
  State<FloatingApp> createState() => _FloatingAppState();
}

class _FloatingAppState extends State<FloatingApp> {
  @override
  void initState() {
    super.initState();
    FloatingWindow.channel.setMethodCallHandler((call) async {
      if (call.method == 'refresh') await _refresh();
    });
  }

  @override
  void dispose() {
    FloatingWindow.channel.setMethodCallHandler(null);
    super.dispose();
  }

  /// Picks up what the user changed in the app since this window opened.
  Future<void> _refresh() async {
    await (await SharedPreferences.getInstance()).reload();
    if (!mounted) return;
    await Future.wait([
      context.read<AppSettingsService>().load(),
      context.read<ThemeProvider>().reload(),
    ]);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Tritium',
    debugShowCheckedModeBanner: false,
    color: Colors.transparent,
    theme: context.watch<ThemeProvider>().theme,
    builder: (context, child) =>
        // The window has a fixed size, so text can only grow a little.
        MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: child!),
    home: const _FloatingCalculator(),
  );
}

class _FloatingCalculator extends StatelessWidget {
  const _FloatingCalculator();

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    return Material(
      color: theme.background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.primary.withValues(alpha: 0.6)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Android resizes the window; the content follows its height.
          final isCollapsed =
              constraints.maxHeight < 2 * FloatingWindow.barHeight;
          return Column(
            children: [
              _TitleBar(isCollapsed: isCollapsed),
              if (!isCollapsed) ...[
                const Expanded(flex: 2, child: _Display()),
                Expanded(
                  flex: 5,
                  child: CalculatorKeypad(
                    keys: floatingKeys,
                    onPressed: (key) => _press(context, key.label),
                    onLongPress: (key) =>
                        _press(context, key.label == 'DEL' ? 'AC' : key.label),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  static void _press(BuildContext context, String label) {
    final input = context.read<AppSettingsService>().settings.input;
    if (input.vibrationOnPress || input.keyClickSound) {
      FloatingWindow.feedback(
        vibrate: input.vibrationOnPress,
        click: input.keyClickSound,
      );
    }
    context.read<CalculatorState>().press(label);
  }
}

/// Moves the window when dragged. Shows the result while collapsed.
class _TitleBar extends StatelessWidget {
  final bool isCollapsed;

  const _TitleBar({required this.isCollapsed});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final state = context.watch<CalculatorState>();

    Widget button(IconData icon, String tooltip, VoidCallback onPressed) =>
        // A tooltip would not fit in the window, so only screen readers get it.
        Semantics(
          label: tooltip,
          button: true,
          child: InkResponse(
            key: ValueKey(tooltip),
            onTap: onPressed,
            radius: 20,
            child: SizedBox.square(
              dimension: 36,
              child: Icon(icon, size: 18, color: theme.muted),
            ),
          ),
        );

    return Container(
      height: FloatingWindow.barHeight,
      color: theme.surface,
      padding: const EdgeInsets.only(left: 6, right: 4),
      child: Row(
        children: [
          Icon(Icons.drag_indicator, size: 18, color: theme.muted),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              isCollapsed ? state.display : 'Tritium',
              key: const ValueKey('title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isCollapsed ? theme.foreground : theme.primary,
              ),
            ),
          ),
          if (!state.hasError)
            button(
              Icons.copy,
              'Copy result',
              () => FloatingWindow.copy(state.display),
            ),
          button(
            isCollapsed ? Icons.expand_more : Icons.expand_less,
            isCollapsed ? 'Expand' : 'Collapse',
            () => FloatingWindow.setCollapsed(!isCollapsed),
          ),
          button(Icons.open_in_full, 'Open Tritium', FloatingWindow.openApp),
          button(Icons.close, 'Close', FloatingWindow.close),
        ],
      ),
    );
  }
}

class _Display extends StatelessWidget {
  const _Display();

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final state = context.watch<CalculatorState>();
    return Container(
      width: double.infinity,
      color: theme.displayBackground,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: TextField(
                key: const ValueKey('expression'),
                controller: state.controller,
                scrollController: state.textScrollController,
                // The window never takes the keyboard from the app below it.
                readOnly: true,
                showCursor: true,
                autofocus: true,
                contextMenuBuilder: null,
                cursorColor: theme.primary,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 18,
                  fontFamily: 'monospace',
                  color: theme.displayText,
                ),
                decoration: const InputDecoration(
                  filled: false,
                  isCollapsed: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                state.display,
                key: const ValueKey('result'),
                style: TextStyle(
                  fontSize: state.hasError ? 16 : 30,
                  fontWeight: FontWeight.w600,
                  color: state.hasError ? theme.error : theme.displayText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
