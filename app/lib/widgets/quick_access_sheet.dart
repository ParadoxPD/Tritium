import 'package:app/models/app_settings.dart';
import 'package:app/pages/page_info.dart';
import 'package:app/pages/tool_page.dart';
import 'package:app/services/quick_access_service.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/tools/tool.dart';
import 'package:app/tools/tool_catalog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Lets the user pick one of [pages] or any tool from a bottom sheet.
///
/// A tool opens on top of the current page; a page goes to [onSelectPage].
Future<void> showQuickAccessSheet(
  BuildContext context, {
  required List<CalculatorPageId> pages,
  required ValueChanged<CalculatorPageId> onSelectPage,
}) async {
  // The sheet returns the choice, so it is closed before anything opens.
  final choice = await showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _QuickAccessSheet(pages),
  );
  if (!context.mounted) return;
  switch (choice) {
    case final CalculatorPageId page:
      onSelectPage(page);
    case final Tool tool:
      openTool(context, tool);
  }
}

class _QuickAccessSheet extends StatefulWidget {
  final List<CalculatorPageId> pages;

  const _QuickAccessSheet(this.pages);

  @override
  State<_QuickAccessSheet> createState() => _QuickAccessSheetState();
}

class _QuickAccessSheetState extends State<_QuickAccessSheet> {
  static const _shownRecent = 6;
  static const _commonIds = [
    'algebra.percentage',
    'finance.tip',
    'health.bmi',
    'date.difference',
    'geometry.circle',
    'random.password',
  ];
  static const _suggestedSearches = [
    'Mortgage',
    'Molar',
    'World Clock',
    'Chords',
  ];

  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyQuery(String text) {
    _searchController.text = text;
    setState(() => _query = text);
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<QuickAccessService>();
    final query = _query.trim().toLowerCase();
    final isSearching = query.isNotEmpty;
    final pages = _section('Pages', [
      for (final page in widget.pages)
        if (page.label.toLowerCase().contains(query))
          ActionChip(
            avatar: Icon(page.icon, size: 18),
            label: Text(page.label),
            onPressed: () {
              if (isSearching) saved.addRecentSearch(_query);
              Navigator.pop(context, page);
            },
          ),
    ]);
    final sections = [
      if (isSearching) ...[
        ?pages,
        ?_toolSection('Tools', searchTools(query)),
      ] else ...[
        ?_searchSection('Recent searches', saved.recentSearches),
        ?_searchSection('Suggested', _suggestedSearches),
        ?_toolSection('Favorites', toolsWithIds(saved.favorites)),
        ?_toolSection('Recent', toolsWithIds(saved.recent.take(_shownRecent))),
        ?_toolSection('Common tools', toolsWithIds(_commonIds)),
        ?pages,
      ],
    ];

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          children: [
            const Text(
              'Quick Access',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('quick access search'),
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search pages and tools',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (text) => setState(() => _query = text),
              onSubmitted: saved.addRecentSearch,
            ),
            ...sections,
            if (sections.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Nothing found')),
              ),
          ],
        ),
      ),
    );
  }

  Widget? _searchSection(String title, List<String> queries) =>
      _section(title, [
        for (final q in queries)
          ActionChip(
            avatar: const Icon(Icons.history, size: 16),
            label: Text(q),
            onPressed: () => _applyQuery(q),
          ),
      ]);

  Widget? _toolSection(String title, List<Tool> tools) => _section(title, [
    for (final tool in tools)
      ActionChip(
        label: Text(tool.name),
        onPressed: () {
          if (_query.trim().isNotEmpty) {
            context.read<QuickAccessService>().addRecentSearch(_query);
          }
          Navigator.pop(context, tool);
        },
      ),
  ]);

  /// Null without [chips], so that no empty heading is shown.
  Widget? _section(String title, List<Widget> chips) {
    if (chips.isEmpty) return null;
    final theme = context.read<ThemeProvider>().currentTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            title,
            style: TextStyle(fontWeight: FontWeight.bold, color: theme.primary),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        ],
      ),
    );
  }
}
