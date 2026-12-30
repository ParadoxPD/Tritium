import 'package:flutter/material.dart';

/// A calculator key with its SHIFT label at the top left and its ALPHA label
/// at the top right.
///
/// The main label is centered on the key whether or not there are small ones,
/// so the labels of a row line up. All text shrinks to fit its part of the key.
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
  final Color? shiftColor;
  final Color? alphaColor;

  /// Opacity of a small label until its modifier key is active.
  final double hintOpacity;

  /// Null shows the key as disabled.
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;

  const CasioButton({
    super.key,
    required this.label,
    this.shiftLabel,
    this.alphaLabel,
    this.isActiveShift = false,
    this.isActiveAlpha = false,
    required this.baseColor,
    required this.textColor,
    this.shiftColor,
    this.alphaColor,
    this.hintOpacity = 0.55,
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
              final hintSize = (height * 0.17).clamp(7.5, 12.0);
              return Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: SizedBox(
                      height: height * 0.52,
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
                  if (shiftLabel != null || alphaLabel != null)
                    Positioned(
                      top: 2,
                      left: 5,
                      right: 5,
                      height: height * 0.21,
                      child: Row(
                        spacing: 4,
                        children: [
                          _corner(
                            shiftLabel,
                            shiftColor ?? textColor,
                            isActiveShift,
                            hintSize,
                            opacity,
                            Alignment.centerLeft,
                          ),
                          _corner(
                            alphaLabel,
                            alphaColor ?? textColor,
                            isActiveAlpha,
                            hintSize,
                            opacity,
                            Alignment.centerRight,
                          ),
                        ],
                      ),
                    ),
                ],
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
          fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
          fontFamilyFallback: _fonts,
          color: color.withValues(
            alpha: (isActive ? 1 : hintOpacity) * opacity,
          ),
          decoration: isActive ? TextDecoration.underline : null,
          decorationColor: color,
        ),
      ),
    ),
  );
}
