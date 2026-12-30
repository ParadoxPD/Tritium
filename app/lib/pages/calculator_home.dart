import 'dart:async';

import 'package:app/models/app_settings.dart';
import 'package:app/pages/help_page.dart';
import 'package:app/pages/page_info.dart';
import 'package:app/services/app_settings_service.dart';
import 'package:app/services/floating_window.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/common.dart';
import 'package:app/widgets/quick_access_sheet.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app shell: the selected page and the navigation around it.
///
/// Phones get a bottom bar with the first pages and a "More" sheet; swiping up
/// on it opens Quick Access. Wider screens get a rail with all pages and a Quick
/// Access button, which also saves height in landscape.
class CalculatorHome extends StatefulWidget {
  const CalculatorHome({super.key});

  @override
  State<CalculatorHome> createState() => _CalculatorHomeState();
}

class _CalculatorHomeState extends State<CalculatorHome> {
  /// Pages that fit a phone's bottom bar next to "More".
  static const _barPages = 4;

  CalculatorPageId? _selected;

  /// The floating calculator takes over new settings when the user leaves the
  /// app; by then they are saved.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onPause: FloatingWindow.refresh,
  );

  static const _keyOnboarding = 'has_seen_onboarding_v1';

  @override
  void initState() {
    super.initState();
    _lifecycle; // Late fields start on first use.
    unawaited(_maybeShowOnboarding());
  }

  Future<void> _maybeShowOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || (prefs.getBool(_keyOnboarding) ?? false)) return;
    await prefs.setBool(_keyOnboarding, true);
    if (mounted) await showOnboardingDialog(context);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final pages = context.watch<AppSettingsService>().visiblePages();
    // The selected page may have been hidden or moved in the settings.
    final index = _selected == null ? 0 : pages.indexOf(_selected!);
    final current = index < 0 ? 0 : index;
    final useRail = MediaQuery.sizeOf(context).width >= Breakpoints.rail;

    final content = SafeArea(
      child: IndexedStack(
        index: current,
        children: [
          for (final page in pages)
            KeyedSubtree(
              key: ValueKey(page),
              // Hidden pages must not react to the keyboard or run animations.
              child: TickerMode(
                enabled: page == pages[current],
                child: ExcludeFocus(
                  excluding: page != pages[current],
                  child: page.page,
                ),
              ),
            ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: theme.background,
      body: useRail
          ? Row(
              children: [
                _rail(pages, current),
                VerticalDivider(width: 1, color: theme.subtle),
                Expanded(child: content),
              ],
            )
          : content,
      bottomNavigationBar: useRail ? null : _bar(pages, current),
    );
  }

  void _select(CalculatorPageId page) => setState(() => _selected = page);

  void _openQuickAccess(List<CalculatorPageId> pages) =>
      showQuickAccessSheet(context, pages: pages, onSelectPage: _select);

  Widget _rail(List<CalculatorPageId> pages, int current) {
    final theme = context.read<ThemeProvider>().currentTheme;
    return ColoredBox(
      color: theme.surface,
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: NavigationRail(
                  backgroundColor: theme.surface,
                  indicatorColor: theme.primary.withValues(alpha: 0.2),
                  selectedIconTheme: IconThemeData(color: theme.primary),
                  unselectedIconTheme: IconThemeData(color: theme.muted),
                  selectedLabelTextStyle: TextStyle(
                    color: theme.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  unselectedLabelTextStyle: TextStyle(
                    color: theme.muted,
                    fontSize: 12,
                  ),
                  labelType: NavigationRailLabelType.all,
                  selectedIndex: current,
                  onDestinationSelected: (i) => _select(pages[i]),
                  destinations: [
                    for (final page in pages)
                      NavigationRailDestination(
                        icon: Icon(page.icon),
                        label: Text(page.label),
                      ),
                  ],
                  trailing: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 12),
                    child: IconButton(
                      tooltip: 'Quick Access',
                      icon: Icon(Icons.bolt, color: theme.primary),
                      onPressed: () => _openQuickAccess(pages),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(List<CalculatorPageId> pages, int current) {
    final fitsAll = pages.length <= _barPages + 1;
    final inBar = fitsAll ? pages : pages.take(_barPages).toList();
    // BottomNavigationBar needs at least two items.
    if (pages.length < 2) return const SizedBox.shrink();
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -250) _openQuickAccess(pages);
      },
      child: BottomNavigationBar(
        currentIndex: current < inBar.length ? current : inBar.length,
        onTap: (i) => i < inBar.length
            ? _select(inBar[i])
            : _showMore(pages.skip(inBar.length).toList()),
        items: [
          for (final page in inBar)
            BottomNavigationBarItem(icon: Icon(page.icon), label: page.label),
          if (!fitsAll)
            const BottomNavigationBarItem(
              icon: Icon(Icons.more_horiz),
              label: 'More',
            ),
        ],
      ),
    );
  }

  void _showMore(List<CalculatorPageId> pages) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final page in pages)
              ListTile(
                leading: Icon(page.icon),
                title: Text(page.label),
                onTap: () {
                  Navigator.pop(sheet);
                  _select(page);
                },
              ),
          ],
        ),
      ),
    ),
  );
}
