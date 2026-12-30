import 'package:app/models/app_settings.dart';
import 'package:app/pages/page_info.dart';
import 'package:app/pages/tool_page.dart';
import 'package:app/services/quick_access_service.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/tools/tool.dart';
import 'package:app/tools/tool_catalog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Opens the quick-access bottom sheet with search, favorites, recent tools
/// and common calculators.
Future<void> showQuickAccessSheet(
  BuildContext context, {
  required ValueChanged<CalculatorPageId> onSelectPage,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _QuickAccessSheet(onSelectPage: onSelectPage),
);

class _QuickAccessSheet extends StatefulWidget {
  final ValueChanged<CalculatorPageId> onSelectPage;

  const _QuickAccessSheet({required this.onSelectPage});

  @override
  State<_QuickAccessSheet> createState() => _QuickAccessSheetState();
}

class _QuickAccessSheetState extends State<_QuickAccessSheet> {
  static const _commonToolIds = [
    'algebra.percentage',
    'finance.tip',
    'health.bmi',
    'date.difference',
    'geometry.circle',
    'random.password',
  ];

  String _query = '';

  void _openTool(Tool tool) {
    final navigator = Navigator.of(context);
    context.read<QuickAccessService>().markUsed(tool.id);
    navigator.pop();
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => ToolPage(tool: tool)),
    );
  }

  void _openPage(CalculatorPageId page) {
    Navigator.of(context).pop();
    widget.onSelectPage(page);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    final quickAccess = context.watch<QuickAccessService>();
    final byId = {for (final tool in allTools) tool.id: tool};
    List<Tool> resolve(Iterable<String> ids) => [
      for (final id in ids) ?byId[id],
    ];

    final q = _query.trim().toLowerCase();
    final matchingPages = [
      for (final page in CalculatorPageId.values)
        if (q.isEmpty || page.label.toLowerCase().contains(q)) page,
    ];
    final matchingTools = q.isEmpty
        ? const <Tool>[]
        : [
            for (final tool in allTools)
              if (tool.name.toLowerCase().contains(q) ||
                  tool.category.label.toLowerCase().contains(q))
                tool,
          ];

    final favorites = resolve(quickAccess.favorites);
    final recent = resolve(quickAccess.recent.take(6));
    final common = resolve(_commonToolIds);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Quick Access',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.foreground,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('quick access search'),
                decoration: const InputDecoration(
                  labelText: 'Search calculators and tools',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (q.isNotEmpty) ...[
                      if (matchingPages.isNotEmpty)
                        _pageSection('Pages', matchingPages, theme.primary),
                      if (matchingTools.isNotEmpty)
                        _toolSection('Tools', matchingTools, theme.primary),
                      if (matchingPages.isEmpty && matchingTools.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: Text('No calculators found')),
                        ),
                    ] else ...[
                      if (favorites.isNotEmpty)
                        _toolSection('Favorites', favorites, theme.primary),
                      if (recent.isNotEmpty)
                        _toolSection('Recent', recent, theme.primary),
                      _pageSection(
                        'Pages',
                        CalculatorPageId.values,
                        theme.primary,
                      ),
                      _toolSection('Common tools', common, theme.primary),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(String title, Color color) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 6),
    child: Text(
      title,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
    ),
  );

  Widget _pageSection(
    String title,
    List<CalculatorPageId> pages,
    Color color,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(title, color),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final page in pages)
            ActionChip(
              avatar: Icon(page.icon, size: 18),
              label: Text(page.label),
              onPressed: () => _openPage(page),
            ),
        ],
      ),
      const SizedBox(height: 8),
    ],
  );

  Widget _toolSection(String title, List<Tool> tools, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(title, color),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final tool in tools)
            ActionChip(
              label: Text(tool.name),
              onPressed: () => _openTool(tool),
            ),
        ],
      ),
      const SizedBox(height: 8),
    ],
  );
}
