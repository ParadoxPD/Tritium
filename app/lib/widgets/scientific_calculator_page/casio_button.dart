import 'package:flutter/material.dart';

/// A calculator key with its SHIFT label at the top left and its ALPHA label
/// at the top right. All text shrinks to fit the key.
class CasioButton extends StatelessWidget {
  static const _fonts = [
    'Roboto',
    'Noto Sans Math',
    'Noto Sans Symbols',
    'Segoe UI Symbol',
  ];

  final String label;
  final String? shiftLabel;
  final String? alphaLabel;
  final bool isActiveShift;
  final bool isActiveAlpha;
  final Color baseColor;
  final Color textColor;
  final Color shiftColor;
  final Color alphaColor;

  /// Null shows the key as disabled.
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;

  const CasioButton({
    super.key,
    required this.label,
    this.shiftLabel,
    this.alphaLabel,
    required this.isActiveShift,
    required this.isActiveAlpha,
    required this.baseColor,
    required this.textColor,
    required this.shiftColor,
    required this.alphaColor,
    required this.onPressed,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isReplaced =
        (isActiveShift && shiftLabel != null) ||
        (isActiveAlpha && alphaLabel != null);
    final opacity = onPressed == null ? 0.3 : 1.0;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: [
        label,
        if (shiftLabel != null) 'shift $shiftLabel',
        if (alphaLabel != null) 'alpha $alphaLabel',
      ].join(', '),
      excludeSemantics: true,
      onTap: onPressed,
      child: Material(
        color: baseColor.withValues(alpha: opacity),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: textColor.withValues(alpha: 0.12)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          onLongPress: onLongPress,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Text grows with the key, so tablets get readable labels.
              final height = constraints.maxHeight;
              final mainSize = (height * 0.36).clamp(14.0, 30.0);
              final smallSize = (height * 0.2).clamp(9.0, 15.0);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Column(
                  children: [
                    if (shiftLabel != null || alphaLabel != null)
                      SizedBox(
                        height: smallSize * 1.2,
                        child: Row(
                          children: [
                            _corner(
                              shiftLabel,
                              shiftColor,
                              isActiveShift,
                              smallSize,
                              opacity,
                              Alignment.centerLeft,
                            ),
                            _corner(
                              alphaLabel,
                              alphaColor,
                              isActiveAlpha,
                              smallSize,
                              opacity,
                              Alignment.centerRight,
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: mainSize,
                              height: 1.1,
                              fontWeight: FontWeight.w600,
                              fontFamilyFallback: _fonts,
                              color: textColor.withValues(
                                alpha: isReplaced ? 0.3 * opacity : opacity,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _corner(
    String? text,
    Color color,
    bool isActive,
    double size,
    double opacity,
    Alignment alignment,
  ) => Expanded(
    // The longer label gets more of the width.
    flex: 1 + (text?.length ?? 0),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(
        text ?? '',
        style: TextStyle(
          fontSize: size,
          height: 1.1,
          fontWeight: FontWeight.bold,
          fontFamilyFallback: _fonts,
          color: color.withValues(alpha: (isActive ? 1 : 0.7) * opacity),
          decoration: isActive ? TextDecoration.underline : null,
          decorationColor: color,
        ),
      ),
    ),
  );
}
