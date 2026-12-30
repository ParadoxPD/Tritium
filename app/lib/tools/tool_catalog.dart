import 'package:app/tools/advanced_tools.dart';
import 'package:app/tools/algebra_tools.dart';
import 'package:app/tools/date_tools.dart';
import 'package:app/tools/finance_tools.dart';
import 'package:app/tools/geometry_tools.dart';
import 'package:app/tools/health_tools.dart';
import 'package:app/tools/random_tools.dart';
import 'package:app/tools/tool.dart';

/// Every tool, in the order the Tools page lists them.
final List<Tool> allTools = [
  ...algebraTools,
  ...geometryTools,
  ...financeTools,
  ...healthTools,
  ...dateTools,
  ...randomTools,
  ...advancedTools,
];
