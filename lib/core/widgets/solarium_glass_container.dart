import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/colors.dart';
import 'fluid_background.dart';

class SolariumGlassContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final List<BoxShadow>? boxShadow;
  final Color? customBgColor;
  final Color? customBorderColor;

  const SolariumGlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24.0,
    this.blur = 14.0,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.boxShadow,
    this.customBgColor,
    this.customBorderColor,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PerformanceModeScope.notifier,
      builder: (context, reducedEffects, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final useLightGlass = reducedEffects;

        // Translucent frosted surface: slightly richer alpha when real-time blur
        // is skipped so legibility and frosted glass aesthetic stay crisp at 60fps.
        final defaultBg = useLightGlass
            ? (isDark ? const Color(0xBA0F1D32) : const Color(0xDDFFFFFF))
            : (isDark ? SiyaqColors.darkGlassBg : SiyaqColors.lightGlassBg);
        final defaultBorder =
            isDark ? SiyaqColors.darkGlassBorder : SiyaqColors.lightGlassBorder;

        final innerCard = Container(
          padding: padding ?? const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: customBgColor ?? defaultBg,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: customBorderColor ?? defaultBorder,
              width: 1.0,
            ),
          ),
          child: child,
        );

        return Container(
          width: width,
          height: height,
          margin: margin,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            boxShadow: boxShadow ??
                [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.28)
                        : const Color(0x0C0F172A),
                    blurRadius: isDark ? 20 : 12,
                    spreadRadius: isDark ? -4 : 0,
                    offset: const Offset(0, 4),
                  ),
                ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: useLightGlass
                ? innerCard
                : BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: blur.clamp(0.0, 14.0),
                      sigmaY: blur.clamp(0.0, 14.0),
                    ),
                    child: innerCard,
                  ),
          ),
        );
      },
    );
  }
}
