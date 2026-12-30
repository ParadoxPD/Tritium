import 'package:app/pages/graph_plotter_page.dart';
import 'package:app/pages/stopwatch_timer_page.dart';
import 'package:app/pages/tool_page.dart';
import 'package:app/services/quick_access_service.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/tools/tool.dart';
import 'package:app/tools/tool_catalog.dart';
import 'package:app/widgets/app_page.dart';
import 'package:app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Lists all tools by category, with search, favorites and recent tools.
class ToolsPage extends StatefulWidget {
  const ToolsPage({super.key});

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  static const _shownRecent = 6;

  String _query = '';

  void _openPage(Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final quickAccess = context.watch<QuickAccessService>();
    final isSearching = _query.trim().isNotEmpty;
    final sections = isSearching
        ? {'Search results': searchTools(_query)}
        : {
            'Favorites': toolsWithIds(quickAccess.favorites),
            'Recent': toolsWithIds(quickAccess.recent.take(_shownRecent)),
            for (final category in ToolCategory.values)
              category.label: [
                for (final t in allTools)
                  if (t.category == category) t,
              ],
          };

    return AppPage(
      title: 'Tools',
      actions: [
        IconButton(
          tooltip: 'Graph Plotter',
          icon: const Icon(Icons.show_chart),
          onPressed: () => _openPage(const GraphPlotterPage()),
        ),
        IconButton(
          tooltip: 'Stopwatch & Timer',
          icon: const Icon(Icons.timer),
          onPressed: () => _openPage(const StopwatchTimerPage()),
        ),
      ],
      child: Gaps([
        TextField(
          decoration: const InputDecoration(
            labelText: 'Search tools',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (text) => setState(() => _query = text),
        ),
        for (final MapEntry(key: title, value: tools) in sections.entries)
          if (tools.isNotEmpty)
            SectionCard(title: title, child: _grid(title, tools, quickAccess))
          else if (isSearching)
            const Center(child: Text('No tools found')),
      ]),
    );
  }

  /// As many columns as fit, each wide enough for the longest name.
  Widget _grid(String section, List<Tool> tools, QuickAccessService saved) {
    final theme = context.read<ThemeProvider>().currentTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / 280).floor().clamp(1, 4);
        return Wrap(
          children: [
            for (final tool in tools)
              SizedBox(
                width: constraints.maxWidth / columns,
                child: ListTile(
                  key: ValueKey('$section ${tool.id}'),
                  contentPadding: const EdgeInsets.only(left: 8),
                  title: Text(tool.name),
                  onTap: () => openTool(context, tool),
                  trailing: IconButton(
                    tooltip: 'Favorite ${tool.name}',
                    icon: Icon(
                      saved.isFavorite(tool.id)
                          ? Icons.star
                          : Icons.star_border,
                      color: theme.muted,
                    ),
                    onPressed: () => saved.toggleFavorite(tool.id),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
