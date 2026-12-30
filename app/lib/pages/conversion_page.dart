import 'package:app/core/unit_data.dart';
import 'package:app/theme/theme_data.dart';
import 'package:app/widgets/common.dart';
import 'package:app/models/unit_models.dart';
import 'package:app/services/conversion_service.dart';
import 'package:app/widgets/themed_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../widgets/app_page.dart';
import '../theme/theme_provider.dart';

/// Converts between units, in any category of [UnitData].
class ConversionPage extends StatelessWidget {
  const ConversionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<ConversionService>();
    final theme = context.watch<ThemeProvider>().currentTheme;

    return AppPage(
      title: 'Precision Converter',
      child: Gaps([
        _buildCategoryButton(context, service, theme),
        ThemedCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            spacing: 12,
            children: [
              _buildInputRow(service, theme, isSource: true),
              IconButton(
                icon: const Icon(Icons.swap_vert_circle),
                iconSize: 36,
                color: theme.primary,
                tooltip: 'Swap units',
                onPressed: service.swap,
              ),
              _buildInputRow(service, theme, isSource: false),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildCategoryButton(
    BuildContext context,
    ConversionService service,
    AppThemeData theme,
  ) {
    return InkWell(
      key: const ValueKey('category'),
      onTap: () => _openCategoryPicker(context, service, theme),
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        decoration: BoxDecoration(
          color: theme.panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.subtle),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(service.currentCategory.icon, color: theme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                service.currentCategory.name,
                style: TextStyle(color: theme.foreground),
              ),
            ),
            Icon(Icons.search, color: theme.muted),
          ],
        ),
      ),
    );
  }

  void _openCategoryPicker(
    BuildContext context,
    ConversionService service,
    AppThemeData theme,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        String query = '';

        return StatefulBuilder(
          builder: (context, setState) {
            final filtered = service.categories.where((c) {
              return c.name.toLowerCase().contains(query.toLowerCase()) ||
                  c.domain.toLowerCase().contains(query.toLowerCase());
            }).toList();

            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Search
                  TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search categories...',
                      prefixIcon: Icon(Icons.search, color: theme.muted),
                    ),
                    onChanged: (v) => setState(() => query = v),
                  ),
                  const SizedBox(height: 12),

                  // List
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.5,
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final cat = filtered[i];
                        return ListTile(
                          leading: Icon(cat.icon, color: theme.primary),
                          title: Text(
                            cat.name,
                            style: TextStyle(color: theme.foreground),
                          ),
                          subtitle: Text(
                            cat.domain,
                            style: TextStyle(color: theme.muted),
                          ),
                          onTap: () {
                            service.setCategory(cat);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInputRow(
    ConversionService service,
    AppThemeData theme, {
    required bool isSource,
  }) {
    final currentUnit = isSource ? service.fromUnit : service.toUnit;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // VALUE SECTION
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isSource ? "From" : "To",
                style: TextStyle(
                  color: theme.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              isSource
                  ? TextField(
                      controller: service.inputController,
                      onChanged: service.convert,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: theme.foreground,
                      ),
                      decoration: InputDecoration(
                        hintText: "0.00",
                        hintStyle: TextStyle(color: theme.subtle),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    )
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, anim) =>
                          FadeTransition(opacity: anim, child: child),
                      child: SelectableText(
                        service.output.isEmpty ? "0.00" : service.output,
                        key: const ValueKey('converted'),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: service.output.isEmpty
                              ? theme.subtle
                              : theme.primary,
                        ),
                      ),
                    ),
            ],
          ),
        ),

        // UNIT SELECTOR SECTION
        const SizedBox(width: 12),
        Container(
          height: 45,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: theme.panel,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.subtle),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<UnitDefinition>(
              value: currentUnit,
              menuMaxHeight: 220,
              icon: Icon(Icons.unfold_more, size: 18, color: theme.primary),
              dropdownColor: theme.panel,
              items: service.currentCategory.units.map((unit) {
                return DropdownMenuItem(
                  value: unit,
                  child: Text(
                    unit.symbol,
                    style: TextStyle(
                      color: theme.foreground,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (newUnit) {
                if (isSource) {
                  service.updateUnits(from: newUnit);
                } else {
                  service.updateUnits(to: newUnit);
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}
