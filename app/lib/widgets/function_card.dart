import 'package:app/models/custom_function.dart';
import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// A saved custom function with its formula and the actions for it.
class FunctionCard extends StatelessWidget {
  final CustomFunction function;
  final VoidCallback onTest;
  final VoidCallback onDelete;

  const FunctionCard({
    super.key,
    required this.function,
    required this.onTest,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    return ThemedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.functions, color: theme.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${function.name}(${function.parameters.join(', ')})',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      function.formula,
                      style: TextStyle(
                        fontSize: 14,
                        fontFamily: 'monospace',
                        color: theme.muted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTest,
                  icon: Icon(Icons.play_arrow, color: theme.success),
                  label: Text('Test', style: TextStyle(color: theme.success)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: theme.success),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onDelete,
                icon: Icon(Icons.delete, color: theme.error),
                label: Text('Delete', style: TextStyle(color: theme.error)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: theme.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
