import 'package:app/theme/theme_provider.dart';
import 'package:app/widgets/app_page.dart';
import 'package:app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// In-app quick-start guide, tips and formula reference.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>().currentTheme;
    Widget item(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: theme.foreground,
            ),
          ),
          const SizedBox(height: 2),
          Text(body, style: TextStyle(color: theme.muted, height: 1.35)),
        ],
      ),
    );

    return AppPage(
      title: 'Help & Guide',
      child: TwoPane(
        first: [
          SectionCard(
            title: 'Getting Started',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                item(
                  'Quick Access from anywhere',
                  'Swipe up on the bottom navigation bar (or tap the bolt icon on wider screens) to search pages, favorites, recent and common tools.',
                ),
                item(
                  'Display gestures',
                  'On the scientific calculator display, swipe left to backspace, swipe right to clear, and swipe up to evaluate.',
                ),
                item(
                  'Floating calculator (Android)',
                  'Tap the picture-in-picture icon on the scientific calculator to open a draggable mini calculator over other apps.',
                ),
                item(
                  '100% offline',
                  'All calculations, unit conversions, themes and settings run locally on your device with no network access required.',
                ),
              ],
            ),
          ),
          SectionCard(
            title: 'Tips & Shortcuts',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                item(
                  'Memory variables',
                  'Store values in A–F, X–Z and M using STO, and recall them with RCL. Manage or export them in Settings.',
                ),
                item(
                  'History search & copy',
                  'Open History to filter past calculations, tap any entry to recall it, or copy the full list to the clipboard.',
                ),
                item(
                  'Customize navigation',
                  'Hide or reorder calculator pages in Settings to keep your most-used modes in the bottom bar.',
                ),
              ],
            ),
          ),
        ],
        second: [
          SectionCard(
            title: 'Calculator Reference',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                item(
                  'Scientific',
                  'Supports standard, complex (a + bi), base-N (DEC/HEX/BIN/OCT), DEG/RAD/GRAD angles, nPr/nCr, roots, logs and hyperbolic functions.',
                ),
                item(
                  'Matrix',
                  'Add, subtract, multiply, transpose, determinant, inverse, rank, eigenvalues, LU and QR decompositions.',
                ),
                item(
                  'Equations & Vectors',
                  'Solve linear, quadratic, cubic and 2×2 / 3×3 systems; compute 2D/3D dot/cross products, angles and projections.',
                ),
                item(
                  'Tools (100+)',
                  'Geometry, Algebra & Number Theory, Random Generators, Finance, Health & Fitness, Date & Time, and Stopwatch & Timer.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
