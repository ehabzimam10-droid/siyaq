import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/colors.dart';

/// Controls whether lightweight glass rendering is enabled globally for older
/// or lower-powered devices (disables continuous background animation and
/// heavy multi-layer BackdropFilter blur passes while preserving the frosted look).
class PerformanceModeScope {
  static final ValueNotifier<bool> notifier = ValueNotifier<bool>(false);

  static bool get reducedEffects => notifier.value;
  static set reducedEffects(bool value) {
    if (notifier.value != value) {
      notifier.value = value;
    }
  }
}

class FluidBackground extends StatefulWidget {
  final Widget child;
  final bool isDark;

  const FluidBackground({
    super.key,
    required this.child,
    this.isDark = true,
  });

  @override
  State<FluidBackground> createState() => _FluidBackgroundState();
}

class _FluidBackgroundState extends State<FluidBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  bool get _shouldAnimate {
    if (PerformanceModeScope.reducedEffects) return false;
    final isTest =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    return !isTest;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
    PerformanceModeScope.notifier.addListener(_onPerformanceModeChanged);
    _syncAnimationState();
  }

  void _syncAnimationState() {
    if (_shouldAnimate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!_shouldAnimate) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.28;
    }
  }

  void _onPerformanceModeChanged() {
    if (!mounted) return;
    _syncAnimationState();
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant FluidBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimationState();
  }

  @override
  void dispose() {
    PerformanceModeScope.notifier.removeListener(_onPerformanceModeChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. Base surface color
        Positioned.fill(
          child: ColoredBox(
            color: widget.isDark ? SiyaqColors.darkBg : SiyaqColors.lightBg,
          ),
        ),

        // 2. Isolated RepaintBoundary so background glow NEVER invalidates foreground widgets
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final progress = _controller.value;
                return CustomPaint(
                  painter: _ShaderLightLeakPainter(
                    progress: progress,
                    angle: progress * 2 * math.pi,
                    isDark: widget.isDark,
                  ),
                );
              },
            ),
          ),
        ),

        // 3. Main Content Layer (never rebuilt by background animation ticks)
        widget.child,
      ],
    );
  }
}

class _ShaderLightLeakPainter extends CustomPainter {
  final double progress;
  final double angle;
  final bool isDark;

  _ShaderLightLeakPainter({
    required this.progress,
    required this.angle,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    final royalBlueCenter = Offset(
      width * 0.25 + math.cos(angle * 0.8) * 50,
      height * 0.45 + math.sin(angle * 0.8) * 40,
    );
    final royalBluePaint = Paint()
      ..shader = RadialGradient(
        colors: isDark
            ? [
                const Color(0xFF006BE3).withValues(alpha: 0.55),
                const Color(0xFF1E293B).withValues(alpha: 0.30),
                Colors.transparent,
              ]
            : [
                SiyaqColors.lightMeshOpal.withValues(alpha: 0.95),
                const Color(0xFFADC6FF).withValues(alpha: 0.40),
                Colors.transparent,
              ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(
        Rect.fromCircle(center: royalBlueCenter, radius: width * 0.75),
      );
    canvas.drawCircle(royalBlueCenter, width * 0.75, royalBluePaint);

    final amberLeakCenter = Offset(
      width * 0.80 + math.sin(angle) * 40,
      height * 0.70 - math.cos(angle) * 35,
    );
    final amberLeakPaint = Paint()
      ..shader = RadialGradient(
        colors: isDark
            ? [
                const Color(0xFFE8C17D).withValues(alpha: 0.50),
                const Color(0xFFCC661A).withValues(alpha: 0.35),
                const Color(0xFF93000A).withValues(alpha: 0.15),
                Colors.transparent,
              ]
            : [
                SiyaqColors.accentGold.withValues(alpha: 0.45),
                SiyaqColors.lightMeshCashmere.withValues(alpha: 0.30),
                Colors.transparent,
              ],
        stops: isDark ? const [0.0, 0.35, 0.70, 1.0] : const [0.0, 0.50, 1.0],
      ).createShader(
        Rect.fromCircle(center: amberLeakCenter, radius: width * 0.70),
      );
    canvas.drawCircle(amberLeakCenter, width * 0.70, amberLeakPaint);

    final waveOffset = math.sin(angle * 1.5) * 45;
    final ribbonPath = Path()
      ..moveTo(-60, height * 0.20 + waveOffset)
      ..cubicTo(
        width * 0.30,
        height * 0.10 - waveOffset,
        width * 0.70,
        height * 0.60 + waveOffset,
        width + 60,
        height * 0.45 - waveOffset,
      );

    final ribbonPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.65),
                const Color(0xFFE8C17D).withValues(alpha: 0.80),
                const Color(0xFF006BE3).withValues(alpha: 0.35),
                Colors.transparent,
              ]
            : [
                Colors.white.withValues(alpha: 0.90),
                SiyaqColors.accentGold.withValues(alpha: 0.70),
                Colors.transparent,
              ],
      ).createShader(Rect.fromLTWH(0, 0, width, height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;

    canvas.drawPath(ribbonPath, ribbonPaint);
  }

  @override
  bool shouldRepaint(covariant _ShaderLightLeakPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isDark != isDark;
  }
}
