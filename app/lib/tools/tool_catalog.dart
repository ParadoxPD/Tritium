import 'package:app/tools/algebra_tools.dart';
import 'package:app/tools/date_tools.dart';
import 'package:app/tools/finance_tools.dart';
import 'package:app/tools/geometry_tools.dart';
import 'package:app/tools/health_tools.dart';
import 'package:app/tools/random_tools.dart';
import 'package:app/tools/science_tools.dart';
import 'package:app/tools/tool.dart';

/// Every tool, in the order the Tools page lists them.
final List<Tool> allTools = [
  ...algebraTools,
  ...geometryTools,
  ...financeTools,
  ...healthTools,
  ...dateTools,
  ...randomTools,
  ...scienceTools,
];

final Map<String, Tool> _toolsById = {for (final t in allTools) t.id: t};

/// The tools with the given [ids]. Saved ids may belong to tools that no longer
/// exist; those are left out.
List<Tool> toolsWithIds(Iterable<String> ids) => [
  for (final id in ids) ?_toolsById[id],
];

/// Tools whose name or category contains [query], ignoring case.
List<Tool> searchTools(String query) {
  final text = query.trim().toLowerCase();
  return [
    for (final tool in allTools)
      if (tool.name.toLowerCase().contains(text) ||
          tool.category.label.toLowerCase().contains(text))
        tool,
  ];
}
