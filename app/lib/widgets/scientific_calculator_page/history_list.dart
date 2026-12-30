import 'package:app/state/calculator_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Earlier calculations, newest first, with a search. Tapping one brings it
/// back.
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
    if (state.history.isEmpty) {
      return const Center(child: Text('No calculations yet'));
    }
    final query = _query.trim().toLowerCase();
    final shown = [
      for (final entry in state.history)
        if ('${entry.expression} = ${entry.result}'.toLowerCase().contains(
          query,
        ))
          entry,
    ];
    return Material(
      type: MaterialType.transparency,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            sliver: SliverToBoxAdapter(
              child: TextField(
                key: const ValueKey('history search'),
                decoration: const InputDecoration(
                  hintText: 'Search history',
                  prefixIcon: Icon(Icons.search, size: 18),
                  isDense: true,
                ),
                onChanged: (text) => setState(() => _query = text),
              ),
            ),
          ),
          SliverList.builder(
            itemCount: shown.length,
            itemBuilder: (context, i) => ListTile(
              dense: true,
              title: Text(shown[i].expression, textAlign: TextAlign.right),
              subtitle: Text(
                '= ${shown[i].result}',
                textAlign: TextAlign.right,
              ),
              onTap: () {
                state.recall(shown[i]);
                widget.onSelected?.call();
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (shown.isEmpty)
                  const Text('No matches')
                else
                  TextButton.icon(
                    onPressed: () => Clipboard.setData(
                      ClipboardData(
                        text: [
                          for (final entry in shown)
                            '${entry.expression} = ${entry.result}',
                        ].join('\n'),
                      ),
                    ),
                    icon: const Icon(Icons.copy_all),
                    label: const Text('Copy list'),
                  ),
                TextButton.icon(
                  onPressed: state.clearHistory,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Clear history'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
