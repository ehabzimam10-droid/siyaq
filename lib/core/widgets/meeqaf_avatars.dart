import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Categories of the 50 code-crafted vector avatars (10 designs per category).
enum AvatarCategory {
  celestial, // 0..9
  geometry,  // 10..19
  nature,    // 20..29
  neon,      // 30..39
  emblems,   // 40..49
}

class MeeqafAvatarSpec {
  final int index;
  final AvatarCategory category;
  final Color startColor;
  final Color endColor;
  final Color accentColor;
  final Color secondaryAccent;
  final int motif;

  const MeeqafAvatarSpec({
    required this.index,
    required this.category,
    required this.startColor,
    required this.endColor,
    required this.accentColor,
    required this.secondaryAccent,
    required this.motif,
  });
}

class MeeqafAvatars {
  static const int totalCount = 50;

  static const List<MeeqafAvatarSpec> specs = [
    // 0..9 Celestial & Cosmic
    MeeqafAvatarSpec(index: 0, category: AvatarCategory.celestial, startColor: Color(0xFF0F172A), endColor: Color(0xFF1E3A8A), accentColor: Color(0xFFFBBF24), secondaryAccent: Color(0xFF93C5FD), motif: 0),
    MeeqafAvatarSpec(index: 1, category: AvatarCategory.celestial, startColor: Color(0xFF1E1B4B), endColor: Color(0xFF4338CA), accentColor: Color(0xFFE0E7FF), secondaryAccent: Color(0xFF818CF8), motif: 1),
    MeeqafAvatarSpec(index: 2, category: AvatarCategory.celestial, startColor: Color(0xFF311042), endColor: Color(0xFF9333EA), accentColor: Color(0xFFFDE047), secondaryAccent: Color(0xFFF0ABFC), motif: 2),
    MeeqafAvatarSpec(index: 3, category: AvatarCategory.celestial, startColor: Color(0xFF082F49), endColor: Color(0xFF0284C7), accentColor: Color(0xFF67E8F9), secondaryAccent: Color(0xFFFFFFFF), motif: 3),
    MeeqafAvatarSpec(index: 4, category: AvatarCategory.celestial, startColor: Color(0xFF1F2937), endColor: Color(0xFF4B5563), accentColor: Color(0xFFF59E0B), secondaryAccent: Color(0xFFFEF3C7), motif: 4),
    MeeqafAvatarSpec(index: 5, category: AvatarCategory.celestial, startColor: Color(0xFF450A0A), endColor: Color(0xFFDC2626), accentColor: Color(0xFFFED7AA), secondaryAccent: Color(0xFFFBBF24), motif: 5),
    MeeqafAvatarSpec(index: 6, category: AvatarCategory.celestial, startColor: Color(0xFF042F2E), endColor: Color(0xFF0D9488), accentColor: Color(0xFF99F6E4), secondaryAccent: Color(0xFFFDE68A), motif: 6),
    MeeqafAvatarSpec(index: 7, category: AvatarCategory.celestial, startColor: Color(0xFF090D16), endColor: Color(0xFF334155), accentColor: Color(0xFF38BDF8), secondaryAccent: Color(0xFFA7F3D0), motif: 7),
    MeeqafAvatarSpec(index: 8, category: AvatarCategory.celestial, startColor: Color(0xFF4A044E), endColor: Color(0xFFDB2777), accentColor: Color(0xFFFCE7F3), secondaryAccent: Color(0xFFFCD34D), motif: 8),
    MeeqafAvatarSpec(index: 9, category: AvatarCategory.celestial, startColor: Color(0xFF172554), endColor: Color(0xFF2563EB), accentColor: Color(0xFFFDE047), secondaryAccent: Color(0xFFBAE6FD), motif: 9),

    // 10..19 Modern Islamic Geometry
    MeeqafAvatarSpec(index: 10, category: AvatarCategory.geometry, startColor: Color(0xFF064E3B), endColor: Color(0xFF10B981), accentColor: Color(0xFFFEF3C7), secondaryAccent: Color(0xFF6EE7B7), motif: 0),
    MeeqafAvatarSpec(index: 11, category: AvatarCategory.geometry, startColor: Color(0xFF78350F), endColor: Color(0xFFD97706), accentColor: Color(0xFFFFFBEB), secondaryAccent: Color(0xFFFDE68A), motif: 1),
    MeeqafAvatarSpec(index: 12, category: AvatarCategory.geometry, startColor: Color(0xFF1E3A8A), endColor: Color(0xFF0EA5E9), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFF7DD3FC), motif: 2),
    MeeqafAvatarSpec(index: 13, category: AvatarCategory.geometry, startColor: Color(0xFF3B0764), endColor: Color(0xFF7E22CE), accentColor: Color(0xFFFBBF24), secondaryAccent: Color(0xFFE9D5FF), motif: 3),
    MeeqafAvatarSpec(index: 14, category: AvatarCategory.geometry, startColor: Color(0xFF7C2D12), endColor: Color(0xFFEA580C), accentColor: Color(0xFFFFEDD5), secondaryAccent: Color(0xFFFDBA74), motif: 4),
    MeeqafAvatarSpec(index: 15, category: AvatarCategory.geometry, startColor: Color(0xFF134E4A), endColor: Color(0xFF14B8A6), accentColor: Color(0xFFF0FDFA), secondaryAccent: Color(0xFFFCD34D), motif: 5),
    MeeqafAvatarSpec(index: 16, category: AvatarCategory.geometry, startColor: Color(0xFF111827), endColor: Color(0xFF1F2937), accentColor: Color(0xFFD97706), secondaryAccent: Color(0xFFFDE68A), motif: 6),
    MeeqafAvatarSpec(index: 17, category: AvatarCategory.geometry, startColor: Color(0xFF831843), endColor: Color(0xFFE11D48), accentColor: Color(0xFFFFF1F2), secondaryAccent: Color(0xFFFDA4AF), motif: 7),
    MeeqafAvatarSpec(index: 18, category: AvatarCategory.geometry, startColor: Color(0xFF1E293B), endColor: Color(0xFF0F766E), accentColor: Color(0xFF5EEAD4), secondaryAccent: Color(0xFFCCFBF1), motif: 8),
    MeeqafAvatarSpec(index: 19, category: AvatarCategory.geometry, startColor: Color(0xFF312E81), endColor: Color(0xFF6366F1), accentColor: Color(0xFFFDE047), secondaryAccent: Color(0xFFC7D2FE), motif: 9),

    // 20..29 Nature & Serenity
    MeeqafAvatarSpec(index: 20, category: AvatarCategory.nature, startColor: Color(0xFF0284C7), endColor: Color(0xFF38BDF8), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFFFDE047), motif: 0),
    MeeqafAvatarSpec(index: 21, category: AvatarCategory.nature, startColor: Color(0xFF14532D), endColor: Color(0xFF22C55E), accentColor: Color(0xFFDCFCE7), secondaryAccent: Color(0xFF86EFAC), motif: 1),
    MeeqafAvatarSpec(index: 22, category: AvatarCategory.nature, startColor: Color(0xFFEA580C), endColor: Color(0xFFFBBF24), accentColor: Color(0xFFFFFBEB), secondaryAccent: Color(0xFF7C2D12), motif: 2),
    MeeqafAvatarSpec(index: 23, category: AvatarCategory.nature, startColor: Color(0xFF0F766E), endColor: Color(0xFF2DD4BF), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFF99F6E4), motif: 3),
    MeeqafAvatarSpec(index: 24, category: AvatarCategory.nature, startColor: Color(0xFF4C1D95), endColor: Color(0xFFF43F5E), accentColor: Color(0xFFFFE4E6), secondaryAccent: Color(0xFFFDE68A), motif: 4),
    MeeqafAvatarSpec(index: 25, category: AvatarCategory.nature, startColor: Color(0xFF065F46), endColor: Color(0xFF34D399), accentColor: Color(0xFFECFDF5), secondaryAccent: Color(0xFF047857), motif: 5),
    MeeqafAvatarSpec(index: 26, category: AvatarCategory.nature, startColor: Color(0xFF9A3412), endColor: Color(0xFFF59E0B), accentColor: Color(0xFFFFF7ED), secondaryAccent: Color(0xFFFEF3C7), motif: 6),
    MeeqafAvatarSpec(index: 27, category: AvatarCategory.nature, startColor: Color(0xFF1E40AF), endColor: Color(0xFF06B6D4), accentColor: Color(0xFFE0F2FE), secondaryAccent: Color(0xFFBAE6FD), motif: 7),
    MeeqafAvatarSpec(index: 28, category: AvatarCategory.nature, startColor: Color(0xFF701A75), endColor: Color(0xFFEC4899), accentColor: Color(0xFFFDF2F8), secondaryAccent: Color(0xFFFBCFE8), motif: 8),
    MeeqafAvatarSpec(index: 29, category: AvatarCategory.nature, startColor: Color(0xFF365314), endColor: Color(0xFF84CC16), accentColor: Color(0xFFECFCCB), secondaryAccent: Color(0xFFBEF264), motif: 9),

    // 30..39 Cyber & Neon Minimal
    MeeqafAvatarSpec(index: 30, category: AvatarCategory.neon, startColor: Color(0xFF09090B), endColor: Color(0xFF18181B), accentColor: Color(0xFF00F5D4), secondaryAccent: Color(0xFF3B82F6), motif: 0),
    MeeqafAvatarSpec(index: 31, category: AvatarCategory.neon, startColor: Color(0xFF0B0F19), endColor: Color(0xFF1E1B4B), accentColor: Color(0xFFFF2A85), secondaryAccent: Color(0xFF22D3EE), motif: 1),
    MeeqafAvatarSpec(index: 32, category: AvatarCategory.neon, startColor: Color(0xFF0F172A), endColor: Color(0xFF0F172A), accentColor: Color(0xFFA3E635), secondaryAccent: Color(0xFF10B981), motif: 2),
    MeeqafAvatarSpec(index: 33, category: AvatarCategory.neon, startColor: Color(0xFF111827), endColor: Color(0xFF1F2937), accentColor: Color(0xFFC084FC), secondaryAccent: Color(0xFFF472B6), motif: 3),
    MeeqafAvatarSpec(index: 34, category: AvatarCategory.neon, startColor: Color(0xFF020617), endColor: Color(0xFF082F49), accentColor: Color(0xFF38BDF8), secondaryAccent: Color(0xFF818CF8), motif: 4),
    MeeqafAvatarSpec(index: 35, category: AvatarCategory.neon, startColor: Color(0xFF18181B), endColor: Color(0xFF27272A), accentColor: Color(0xFFFACC15), secondaryAccent: Color(0xFFFB923C), motif: 5),
    MeeqafAvatarSpec(index: 36, category: AvatarCategory.neon, startColor: Color(0xFF090D16), endColor: Color(0xFF1E293B), accentColor: Color(0xFF2DD4BF), secondaryAccent: Color(0xFFF43F5E), motif: 6),
    MeeqafAvatarSpec(index: 37, category: AvatarCategory.neon, startColor: Color(0xFF1A1025), endColor: Color(0xFF3B0764), accentColor: Color(0xFFE879F9), secondaryAccent: Color(0xFF67E8F9), motif: 7),
    MeeqafAvatarSpec(index: 38, category: AvatarCategory.neon, startColor: Color(0xFF0C0A09), endColor: Color(0xFF292524), accentColor: Color(0xFFFB7185), secondaryAccent: Color(0xFFFDE047), motif: 8),
    MeeqafAvatarSpec(index: 39, category: AvatarCategory.neon, startColor: Color(0xFF052E16), endColor: Color(0xFF064E3B), accentColor: Color(0xFF4ADE80), secondaryAccent: Color(0xFF22D3EE), motif: 9),

    // 40..49 Stylized Emblems & Icons
    MeeqafAvatarSpec(index: 40, category: AvatarCategory.emblems, startColor: Color(0xFF1E3A8A), endColor: Color(0xFF3B82F6), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFFFDE047), motif: 0),
    MeeqafAvatarSpec(index: 41, category: AvatarCategory.emblems, startColor: Color(0xFF991B1B), endColor: Color(0xFFF43F5E), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFFFED7AA), motif: 1),
    MeeqafAvatarSpec(index: 42, category: AvatarCategory.emblems, startColor: Color(0xFF047857), endColor: Color(0xFF10B981), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFFA7F3D0), motif: 2),
    MeeqafAvatarSpec(index: 43, category: AvatarCategory.emblems, startColor: Color(0xFF6D28D9), endColor: Color(0xFFA855F7), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFFFDE68A), motif: 3),
    MeeqafAvatarSpec(index: 44, category: AvatarCategory.emblems, startColor: Color(0xFFB45309), endColor: Color(0xFFF59E0B), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFFFEF3C7), motif: 4),
    MeeqafAvatarSpec(index: 45, category: AvatarCategory.emblems, startColor: Color(0xFF0F172A), endColor: Color(0xFF475569), accentColor: Color(0xFF38BDF8), secondaryAccent: Color(0xFFFFFFFF), motif: 5),
    MeeqafAvatarSpec(index: 46, category: AvatarCategory.emblems, startColor: Color(0xFF0E7490), endColor: Color(0xFF06B6D4), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFFCFFAFE), motif: 6),
    MeeqafAvatarSpec(index: 47, category: AvatarCategory.emblems, startColor: Color(0xFF9D174D), endColor: Color(0xFFEC4899), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFFFBCFE8), motif: 7),
    MeeqafAvatarSpec(index: 48, category: AvatarCategory.emblems, startColor: Color(0xFF3730A3), endColor: Color(0xFF6366F1), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFF5EEAD4), motif: 8),
    MeeqafAvatarSpec(index: 49, category: AvatarCategory.emblems, startColor: Color(0xFF115E59), endColor: Color(0xFF2DD4BF), accentColor: Color(0xFFFFFFFF), secondaryAccent: Color(0xFFFBBF24), motif: 9),
  ];

  static MeeqafAvatarSpec specFor(int index) {
    final safeIdx = index.clamp(0, specs.length - 1);
    return specs[safeIdx];
  }

  static List<MeeqafAvatarSpec> byCategory(AvatarCategory category) {
    return specs.where((s) => s.category == category).toList();
  }
}

/// Renders either the user's custom uploaded photo or one of the 50 code-drawn
/// vector avatars inside a smooth circle.
class MeeqafAvatarPreview extends StatelessWidget {
  final int avatarIndex;
  final String? customAvatarBase64;
  final double size;
  final Color? borderColor;
  final double borderWidth;

  const MeeqafAvatarPreview({
    super.key,
    required this.avatarIndex,
    this.customAvatarBase64,
    this.size = 44.0,
    this.borderColor,
    this.borderWidth = 0.0,
  });

  Uint8List? _decodeCustomBytes() {
    final raw = customAvatarBase64;
    if (raw == null || raw.isEmpty) return null;
    try {
      final clean = raw.contains(',') ? raw.split(',').last : raw;
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final customBytes = _decodeCustomBytes();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: borderWidth > 0 && borderColor != null
            ? Border.all(color: borderColor!, width: borderWidth)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: customBytes != null
            ? Image.memory(
                customBytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => CustomPaint(
                  size: Size.square(size),
                  painter: MeeqafAvatarPainter(MeeqafAvatars.specFor(avatarIndex)),
                ),
              )
            : CustomPaint(
                size: Size.square(size),
                painter: MeeqafAvatarPainter(MeeqafAvatars.specFor(avatarIndex)),
              ),
      ),
    );
  }
}

/// CustomPainter drawing 50 distinct artistic vector emblems across 5 themes.
class MeeqafAvatarPainter extends CustomPainter {
  final MeeqafAvatarSpec spec;

  const MeeqafAvatarPainter(this.spec);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;

    // Gradient backdrop
    final bgPaint = Paint()
      ..shader = LinearGradient(
        colors: [spec.startColor, spec.endColor],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);
    canvas.drawCircle(center, r, bgPaint);

    // Subtle soft ambient highlight
    final glowPaint = Paint()
      ..color = spec.secondaryAccent.withOpacity(0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(center.translate(-r * 0.25, -r * 0.28), r * 0.52, glowPaint);

    switch (spec.category) {
      case AvatarCategory.celestial:
        _paintCelestial(canvas, center, r);
        break;
      case AvatarCategory.geometry:
        _paintGeometry(canvas, center, r);
        break;
      case AvatarCategory.nature:
        _paintNature(canvas, center, r);
        break;
      case AvatarCategory.neon:
        _paintNeon(canvas, center, r);
        break;
      case AvatarCategory.emblems:
        _paintEmblem(canvas, center, r);
        break;
    }

    // Crisp rim specular border
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.055
      ..color = Colors.white.withOpacity(0.20);
    canvas.drawCircle(center, r - (r * 0.028), rimPaint);
  }

  void _paintCelestial(Canvas canvas, Offset c, double r) {
    final primary = Paint()..color = spec.accentColor;
    final secondary = Paint()
      ..color = spec.secondaryAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.075
      ..strokeCap = StrokeCap.round;

    switch (spec.motif % 10) {
      case 0: // Crescent + twilight star
        final moonPath = Path()
          ..addOval(Rect.fromCircle(center: c, radius: r * 0.48));
        final cutPath = Path()
          ..addOval(Rect.fromCircle(center: c.translate(r * 0.22, -r * 0.14), radius: r * 0.42));
        canvas.drawPath(Path.combine(PathOperation.difference, moonPath, cutPath), primary);
        _drawFourPointStar(canvas, c.translate(r * 0.28, -r * 0.22), r * 0.14, spec.secondaryAccent);
        break;
      case 1: // Saturn ringed planet
        canvas.drawCircle(c, r * 0.34, primary);
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(-0.4);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 1.25, height: r * 0.36),
          secondary,
        );
        canvas.restore();
        break;
      case 2: // Constellation cluster
        final pts = [
          c.translate(-r * 0.36, r * 0.18),
          c.translate(-r * 0.08, -r * 0.26),
          c.translate(r * 0.28, -r * 0.12),
          c.translate(r * 0.34, r * 0.28),
        ];
        final lineP = Paint()
          ..color = spec.secondaryAccent.withOpacity(0.65)
          ..strokeWidth = r * 0.045;
        for (int i = 0; i < pts.length - 1; i++) {
          canvas.drawLine(pts[i], pts[i + 1], lineP);
        }
        for (final pt in pts) {
          _drawFourPointStar(canvas, pt, r * 0.13, spec.accentColor);
        }
        break;
      case 3: // Polar North Star
        _drawEightPointStar(canvas, c, r * 0.56, r * 0.20, spec.accentColor);
        canvas.drawCircle(c, r * 0.12, Paint()..color = spec.secondaryAccent);
        break;
      case 4: // Astrolabe dial
        canvas.drawCircle(c, r * 0.54, secondary);
        canvas.drawCircle(c, r * 0.28, secondary..strokeWidth = r * 0.05);
        canvas.drawLine(c.translate(-r * 0.56, 0), c.translate(r * 0.56, 0), primary..strokeWidth = r * 0.05);
        canvas.drawLine(c.translate(0, -r * 0.56), c.translate(0, r * 0.56), primary..strokeWidth = r * 0.05);
        break;
      case 5: // Solar eclipse corona
        canvas.drawCircle(c, r * 0.46, Paint()..color = spec.accentColor.withOpacity(0.35));
        canvas.drawCircle(c, r * 0.38, secondary..strokeWidth = r * 0.09..color = spec.accentColor);
        canvas.drawCircle(c, r * 0.31, Paint()..color = spec.startColor);
        break;
      case 6: // Double moon phase
        canvas.drawCircle(c.translate(-r * 0.16, 0), r * 0.28, primary);
        canvas.drawArc(
          Rect.fromCircle(center: c.translate(r * 0.22, 0), radius: r * 0.26),
          -math.pi / 2,
          math.pi,
          true,
          Paint()..color = spec.secondaryAccent,
        );
        break;
      case 7: // Shooting comet
        final tail = Path()
          ..moveTo(c.dx + r * 0.22, c.dy - r * 0.22)
          ..lineTo(c.dx - r * 0.45, c.dy + r * 0.30)
          ..lineTo(c.dx - r * 0.18, c.dy + r * 0.42)
          ..close();
        canvas.drawPath(tail, Paint()..color = spec.secondaryAccent.withOpacity(0.6));
        canvas.drawCircle(c.translate(r * 0.20, -r * 0.20), r * 0.20, primary);
        break;
      case 8: // Supernova bloom
        for (int i = 0; i < 12; i++) {
          final a = (i * math.pi) / 6;
          final len = i.isEven ? r * 0.54 : r * 0.34;
          canvas.drawLine(
            c,
            c + Offset(math.cos(a) * len, math.sin(a) * len),
            Paint()
              ..color = i.isEven ? spec.accentColor : spec.secondaryAccent
              ..strokeWidth = r * 0.05
              ..strokeCap = StrokeCap.round,
          );
        }
        canvas.drawCircle(c, r * 0.16, primary);
        break;
      default: // Orbital triad
        for (int i = 0; i < 3; i++) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(i * math.pi / 3);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: r * 1.10, height: r * 0.42),
            secondary..strokeWidth = r * 0.05,
          );
          canvas.restore();
        }
        canvas.drawCircle(c, r * 0.15, primary);
    }
  }

  void _paintGeometry(Canvas canvas, Offset c, double r) {
    final fillP = Paint()..color = spec.accentColor;
    final strokeP = Paint()
      ..color = spec.accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.075
      ..strokeJoin = StrokeJoin.round;
    final altStroke = Paint()
      ..color = spec.secondaryAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.055;

    switch (spec.motif % 10) {
      case 0: // Classic 8-point Rub el Hizb
        for (final rot in [0.0, math.pi / 4]) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(rot);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: r * 0.86, height: r * 0.86),
              Radius.circular(r * 0.10),
            ),
            strokeP,
          );
          canvas.restore();
        }
        canvas.drawCircle(c, r * 0.14, Paint()..color = spec.secondaryAccent);
        break;
      case 1: // Mihrab pointed arch
        final arch = Path()
          ..moveTo(c.dx - r * 0.36, c.dy + r * 0.42)
          ..lineTo(c.dx - r * 0.36, c.dy - r * 0.04)
          ..quadraticBezierTo(c.dx - r * 0.36, c.dy - r * 0.36, c.dx, c.dy - r * 0.50)
          ..quadraticBezierTo(c.dx + r * 0.36, c.dy - r * 0.36, c.dx + r * 0.36, c.dy - r * 0.04)
          ..lineTo(c.dx + r * 0.36, c.dy + r * 0.42)
          ..close();
        canvas.drawPath(arch, strokeP);
        canvas.drawCircle(c.translate(0, -r * 0.08), r * 0.12, fillP);
        break;
      case 2: // Nested Hexagon Cube
        _drawPolygon(canvas, c, r * 0.55, 6, strokeP);
        _drawPolygon(canvas, c, r * 0.32, 6, altStroke);
        for (int i = 0; i < 6; i += 2) {
          final a = (i * math.pi / 3) - math.pi / 2;
          canvas.drawLine(c, c + Offset(math.cos(a) * r * 0.55, math.sin(a) * r * 0.55), altStroke);
        }
        break;
      case 3: // Sunburst rosette 12
        _drawPolygon(canvas, c, r * 0.56, 12, strokeP);
        _drawEightPointStar(canvas, c, r * 0.40, r * 0.18, spec.secondaryAccent);
        break;
      case 4: // Diamond weave
        for (int i = 0; i < 4; i++) {
          final dx = (i - 1.5) * r * 0.22;
          _drawPolygon(canvas, c.translate(dx, 0), r * 0.26, 4, i.isEven ? strokeP : altStroke);
        }
        break;
      case 5: // Stylized Meem calligraphy emblem
        canvas.drawCircle(c.translate(-r * 0.10, -r * 0.08), r * 0.26, strokeP);
        final tail = Path()
          ..moveTo(c.dx + r * 0.14, c.dy - r * 0.08)
          ..quadraticBezierTo(c.dx + r * 0.42, c.dy - r * 0.02, c.dx + r * 0.16, c.dy + r * 0.45);
        canvas.drawPath(tail, strokeP..strokeCap = StrokeCap.round);
        break;
      case 6: // Mandala flower 6 petals
        for (int i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          canvas.drawCircle(c + Offset(math.cos(a) * r * 0.24, math.sin(a) * r * 0.24), r * 0.22, altStroke);
        }
        canvas.drawCircle(c, r * 0.13, fillP);
        break;
      case 7: // Concentric octagon
        _drawPolygon(canvas, c, r * 0.58, 8, strokeP);
        _drawPolygon(canvas, c, r * 0.36, 4, fillP);
        break;
      case 8: // Crescent Dome Silhouette
        canvas.drawArc(
          Rect.fromCenter(center: c.translate(0, r * 0.08), width: r * 0.85, height: r * 0.78),
          math.pi,
          math.pi,
          true,
          fillP,
        );
        canvas.drawRect(
          Rect.fromLTWH(c.dx - r * 0.42, c.dy + r * 0.08, r * 0.84, r * 0.28),
          fillP,
        );
        _drawFourPointStar(canvas, c.translate(0, -r * 0.42), r * 0.12, spec.secondaryAccent);
        break;
      default: // Interlocking infinity squares
        for (final off in [Offset(-r * 0.14, -r * 0.14), Offset(r * 0.14, r * 0.14)]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: c + off, width: r * 0.60, height: r * 0.60),
              Radius.circular(r * 0.14),
            ),
            off.dx < 0 ? strokeP : altStroke,
          );
        }
    }
  }

  void _paintNature(Canvas canvas, Offset c, double r) {
    final fillP = Paint()..color = spec.accentColor;
    final altP = Paint()..color = spec.secondaryAccent;
    final strokeP = Paint()
      ..color = spec.accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (spec.motif % 10) {
      case 0: // Ocean wave
        for (int i = -1; i <= 1; i++) {
          final y = c.dy + i * r * 0.24;
          final wave = Path()
            ..moveTo(c.dx - r * 0.56, y)
            ..quadraticBezierTo(c.dx - r * 0.28, y - r * 0.18, c.dx, y)
            ..quadraticBezierTo(c.dx + r * 0.28, y + r * 0.18, c.dx + r * 0.56, y);
          canvas.drawPath(wave, i == 0 ? strokeP : (strokeP..color = spec.secondaryAccent));
        }
        break;
      case 1: // Botanical leaf
        final leaf = Path()
          ..moveTo(c.dx, c.dy - r * 0.54)
          ..quadraticBezierTo(c.dx + r * 0.48, c.dy - r * 0.10, c.dx, c.dy + r * 0.50)
          ..quadraticBezierTo(c.dx - r * 0.48, c.dy - r * 0.10, c.dx, c.dy - r * 0.54);
        canvas.drawPath(leaf, fillP..color = spec.accentColor.withOpacity(0.9));
        canvas.drawLine(c.translate(0, -r * 0.36), c.translate(0, r * 0.44), strokeP..color = spec.startColor);
        break;
      case 2: // Rising sun & horizon
        canvas.drawArc(Rect.fromCircle(center: c.translate(0, r * 0.12), radius: r * 0.36), math.pi, math.pi, true, fillP);
        canvas.drawLine(c.translate(-r * 0.56, r * 0.18), c.translate(r * 0.56, r * 0.18), strokeP);
        canvas.drawLine(c.translate(-r * 0.38, r * 0.36), c.translate(r * 0.38, r * 0.36), strokeP..color = spec.secondaryAccent);
        break;
      case 3: // Twin mountain peaks
        final m1 = Path()
          ..moveTo(c.dx - r * 0.58, c.dy + r * 0.38)
          ..lineTo(c.dx - r * 0.14, c.dy - r * 0.38)
          ..lineTo(c.dx + r * 0.30, c.dy + r * 0.38)
          ..close();
        final m2 = Path()
          ..moveTo(c.dx - r * 0.12, c.dy + r * 0.38)
          ..lineTo(c.dx + r * 0.24, c.dy - r * 0.22)
          ..lineTo(c.dx + r * 0.60, c.dy + r * 0.38)
          ..close();
        canvas.drawPath(m2, altP);
        canvas.drawPath(m1, fillP);
        break;
      case 4: // Palm oasis crescent
        canvas.drawCircle(c.translate(-r * 0.25, -r * 0.26), r * 0.16, altP);
        final hill = Path()
          ..moveTo(c.dx - r * 0.55, c.dy + r * 0.42)
          ..quadraticBezierTo(c.dx, c.dy + r * 0.08, c.dx + r * 0.55, c.dy + r * 0.42)
          ..close();
        canvas.drawPath(hill, fillP);
        break;
      case 5: // Pine tree silhouette
        for (int i = 0; i < 3; i++) {
          final top = c.dy - r * 0.52 + i * r * 0.20;
          final w = r * (0.28 + i * 0.14);
          final tri = Path()
            ..moveTo(c.dx, top)
            ..lineTo(c.dx + w, top + r * 0.30)
            ..lineTo(c.dx - w, top + r * 0.30)
            ..close();
          canvas.drawPath(tri, i.isEven ? fillP : altP);
        }
        break;
      case 6: // Desert dune ribbons
        final dune1 = Path()
          ..moveTo(c.dx - r * 0.60, c.dy + r * 0.18)
          ..quadraticBezierTo(c.dx - r * 0.15, c.dy - r * 0.22, c.dx + r * 0.60, c.dy + r * 0.22);
        canvas.drawPath(dune1, strokeP);
        canvas.drawCircle(c.translate(r * 0.24, -r * 0.28), r * 0.14, fillP);
        break;
      case 7: // Raindrop pure droplet
        final drop = Path()
          ..moveTo(c.dx, c.dy - r * 0.52)
          ..quadraticBezierTo(c.dx + r * 0.48, c.dy + r * 0.06, c.dx, c.dy + r * 0.48)
          ..quadraticBezierTo(c.dx - r * 0.48, c.dy + r * 0.06, c.dx, c.dy - r * 0.52);
        canvas.drawPath(drop, fillP);
        canvas.drawArc(Rect.fromCircle(center: c.translate(-r * 0.08, r * 0.14), radius: r * 0.16), 1.8, 1.4, false, strokeP..color = spec.startColor);
        break;
      case 8: // Lotus blossom
        for (final ang in [-0.45, 0.0, 0.45]) {
          canvas.save();
          canvas.translate(c.dx, c.dy + r * 0.22);
          canvas.rotate(ang);
          canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.28), width: r * 0.28, height: r * 0.64), ang == 0 ? fillP : altP);
          canvas.restore();
        }
        break;
      default: // Rolling breeze clouds
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c.translate(0, r * 0.08), width: r * 0.96, height: r * 0.36), Radius.circular(r * 0.2)), fillP);
        canvas.drawCircle(c.translate(-r * 0.12, -r * 0.10), r * 0.22, fillP);
        canvas.drawCircle(c.translate(r * 0.14, -r * 0.04), r * 0.18, altP);
    }
  }

  void _paintNeon(Canvas canvas, Offset c, double r) {
    final neon1 = Paint()
      ..color = spec.accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final neon2 = Paint()
      ..color = spec.secondaryAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.065
      ..strokeCap = StrokeCap.round;

    switch (spec.motif % 10) {
      case 0: // Cyber ring + core pulse
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.56), -0.8, 4.4, false, neon1);
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.34), 1.0, 4.0, false, neon2);
        canvas.drawCircle(c, r * 0.12, Paint()..color = spec.accentColor);
        break;
      case 1: // Synth triangle prism
        _drawPolygon(canvas, c.translate(0, r * 0.06), r * 0.54, 3, neon1);
        _drawPolygon(canvas, c.translate(0, -r * 0.06), r * 0.36, 3, neon2);
        break;
      case 2: // Digital waveform equalizer
        for (int i = -2; i <= 2; i++) {
          final h = r * (0.24 + ((i.abs() == 1) ? 0.24 : (i == 0 ? 0.38 : 0.08)));
          canvas.drawLine(
            Offset(c.dx + i * r * 0.22, c.dy - h),
            Offset(c.dx + i * r * 0.22, c.dy + h),
            i.isEven ? neon1 : neon2,
          );
        }
        break;
      case 3: // Infinity neon loop
        final loop = Path()
          ..moveTo(c.dx, c.dy)
          ..cubicTo(c.dx + r * 0.45, c.dy - r * 0.45, c.dx + r * 0.65, c.dy + r * 0.45, c.dx, c.dy)
          ..cubicTo(c.dx - r * 0.45, c.dy - r * 0.45, c.dx - r * 0.65, c.dy + r * 0.45, c.dx, c.dy);
        canvas.drawPath(loop, neon1);
        break;
      case 4: // Hex circuit node
        _drawPolygon(canvas, c, r * 0.48, 6, neon1);
        canvas.drawCircle(c, r * 0.16, neon2);
        break;
      case 5: // Lightning bolt vector
        final bolt = Path()
          ..moveTo(c.dx + r * 0.12, c.dy - r * 0.50)
          ..lineTo(c.dx - r * 0.24, c.dy + r * 0.04)
          ..lineTo(c.dx + r * 0.04, c.dy + r * 0.04)
          ..lineTo(c.dx - r * 0.14, c.dy + r * 0.50)
          ..lineTo(c.dx + r * 0.26, c.dy - r * 0.06)
          ..lineTo(c.dx - r * 0.02, c.dy - r * 0.06)
          ..close();
        canvas.drawPath(bolt, Paint()..color = spec.accentColor);
        break;
      case 6: // Radar reticle
        canvas.drawCircle(c, r * 0.54, neon2);
        canvas.drawLine(c.translate(-r * 0.66, 0), c.translate(-r * 0.24, 0), neon1);
        canvas.drawLine(c.translate(r * 0.24, 0), c.translate(r * 0.66, 0), neon1);
        canvas.drawLine(c.translate(0, -r * 0.66), c.translate(0, -r * 0.24), neon1);
        canvas.drawLine(c.translate(0, r * 0.24), c.translate(0, r * 0.66), neon1);
        canvas.drawCircle(c, r * 0.10, Paint()..color = spec.accentColor);
        break;
      case 7: // Isometric cyber diamond
        _drawPolygon(canvas, c, r * 0.54, 4, neon1);
        canvas.drawLine(c.translate(-r * 0.54, 0), c.translate(r * 0.54, 0), neon2);
        canvas.drawLine(c.translate(0, -r * 0.54), c.translate(0, r * 0.54), neon2);
        break;
      case 8: // Neon hourglass
        final hg = Path()
          ..moveTo(c.dx - r * 0.36, c.dy - r * 0.42)
          ..lineTo(c.dx + r * 0.36, c.dy - r * 0.42)
          ..lineTo(c.dx - r * 0.36, c.dy + r * 0.42)
          ..lineTo(c.dx + r * 0.36, c.dy + r * 0.42)
          ..close();
        canvas.drawPath(hg, neon1);
        break;
      default: // Futuristic dual chevron
        for (final dy in [-r * 0.14, r * 0.18]) {
          final chev = Path()
            ..moveTo(c.dx - r * 0.36, c.dy + dy + r * 0.14)
            ..lineTo(c.dx, c.dy + dy - r * 0.18)
            ..lineTo(c.dx + r * 0.36, c.dy + dy + r * 0.14);
          canvas.drawPath(chev, dy < 0 ? neon1 : neon2);
        }
    }
  }

  void _paintEmblem(Canvas canvas, Offset c, double r) {
    final fillP = Paint()..color = spec.accentColor;
    final altP = Paint()..color = spec.secondaryAccent;
    final strokeP = Paint()
      ..color = spec.accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.08
      ..strokeCap = StrokeCap.round;

    switch (spec.motif % 10) {
      case 0: // Minimalist hooded scholar / traveler silhouette
        canvas.drawCircle(c.translate(0, -r * 0.18), r * 0.22, fillP);
        final shoulders = Path()
          ..moveTo(c.dx - r * 0.48, c.dy + r * 0.52)
          ..quadraticBezierTo(c.dx, c.dy + r * 0.02, c.dx + r * 0.48, c.dy + r * 0.52)
          ..close();
        canvas.drawPath(shoulders, fillP);
        break;
      case 1: // Compass explorer needle
        final north = Path()
          ..moveTo(c.dx, c.dy - r * 0.56)
          ..lineTo(c.dx + r * 0.20, c.dy)
          ..lineTo(c.dx - r * 0.20, c.dy)
          ..close();
        final south = Path()
          ..moveTo(c.dx, c.dy + r * 0.56)
          ..lineTo(c.dx + r * 0.20, c.dy)
          ..lineTo(c.dx - r * 0.20, c.dy)
          ..close();
        canvas.drawPath(north, fillP);
        canvas.drawPath(south, altP);
        canvas.drawCircle(c, r * 0.08, Paint()..color = spec.startColor);
        break;
      case 2: // Noble Shield Crest
        final shield = Path()
          ..moveTo(c.dx - r * 0.40, c.dy - r * 0.40)
          ..lineTo(c.dx + r * 0.40, c.dy - r * 0.40)
          ..lineTo(c.dx + r * 0.40, c.dy + r * 0.06)
          ..quadraticBezierTo(c.dx, c.dy + r * 0.58, c.dx, c.dy + r * 0.58)
          ..quadraticBezierTo(c.dx, c.dy + r * 0.58, c.dx - r * 0.40, c.dy + r * 0.06)
          ..close();
        canvas.drawPath(shield, strokeP);
        _drawFourPointStar(canvas, c, r * 0.20, spec.secondaryAccent);
        break;
      case 3: // Royal Crown Emblem
        final crown = Path()
          ..moveTo(c.dx - r * 0.46, c.dy + r * 0.28)
          ..lineTo(c.dx - r * 0.50, c.dy - r * 0.20)
          ..lineTo(c.dx - r * 0.20, c.dy + r * 0.04)
          ..lineTo(c.dx, c.dy - r * 0.34)
          ..lineTo(c.dx + r * 0.20, c.dy + r * 0.04)
          ..lineTo(c.dx + r * 0.50, c.dy - r * 0.20)
          ..lineTo(c.dx + r * 0.46, c.dy + r * 0.28)
          ..close();
        canvas.drawPath(crown, fillP);
        break;
      case 4: // Horizon Lantern / Fanous
        final lantern = Path()
          ..moveTo(c.dx, c.dy - r * 0.54)
          ..lineTo(c.dx + r * 0.30, c.dy - r * 0.16)
          ..lineTo(c.dx + r * 0.22, c.dy + r * 0.36)
          ..lineTo(c.dx - r * 0.22, c.dy + r * 0.36)
          ..lineTo(c.dx - r * 0.30, c.dy - r * 0.16)
          ..close();
        canvas.drawPath(lantern, strokeP);
        canvas.drawCircle(c.translate(0, r * 0.06), r * 0.12, altP);
        break;
      case 5: // Chronos Clock Emblem
        canvas.drawCircle(c, r * 0.52, strokeP);
        canvas.drawLine(c, c.translate(0, -r * 0.30), strokeP);
        canvas.drawLine(c, c.translate(r * 0.24, r * 0.14), strokeP..color = spec.secondaryAccent);
        break;
      case 6: // Open Book of Wisdom
        final left = Path()
          ..moveTo(c.dx, c.dy - r * 0.24)
          ..quadraticBezierTo(c.dx - r * 0.28, c.dy - r * 0.38, c.dx - r * 0.50, c.dy - r * 0.22)
          ..lineTo(c.dx - r * 0.50, c.dy + r * 0.32)
          ..quadraticBezierTo(c.dx - r * 0.25, c.dy + r * 0.18, c.dx, c.dy + r * 0.32);
        final right = Path()
          ..moveTo(c.dx, c.dy - r * 0.24)
          ..quadraticBezierTo(c.dx + r * 0.28, c.dy - r * 0.38, c.dx + r * 0.50, c.dy - r * 0.22)
          ..lineTo(c.dx + r * 0.50, c.dy + r * 0.32)
          ..quadraticBezierTo(c.dx + r * 0.25, c.dy + r * 0.18, c.dx, c.dy + r * 0.32);
        canvas.drawPath(left, strokeP);
        canvas.drawPath(right, strokeP);
        break;
      case 7: // Stylized Owl Guardian Eyes
        canvas.drawCircle(c.translate(-r * 0.22, -r * 0.04), r * 0.20, strokeP);
        canvas.drawCircle(c.translate(r * 0.22, -r * 0.04), r * 0.20, strokeP);
        canvas.drawCircle(c.translate(-r * 0.22, -r * 0.04), r * 0.07, altP);
        canvas.drawCircle(c.translate(r * 0.22, -r * 0.04), r * 0.07, altP);
        final beak = Path()
          ..moveTo(c.dx - r * 0.10, c.dy + r * 0.16)
          ..lineTo(c.dx + r * 0.10, c.dy + r * 0.16)
          ..lineTo(c.dx, c.dy + r * 0.32)
          ..close();
        canvas.drawPath(beak, altP);
        break;
      case 8: // Origami Falcon Wings
        final wings = Path()
          ..moveTo(c.dx - r * 0.56, c.dy - r * 0.26)
          ..lineTo(c.dx, c.dy + r * 0.04)
          ..lineTo(c.dx + r * 0.56, c.dy - r * 0.26)
          ..lineTo(c.dx + r * 0.26, c.dy + r * 0.28)
          ..lineTo(c.dx, c.dy + r * 0.14)
          ..lineTo(c.dx - r * 0.26, c.dy + r * 0.28)
          ..close();
        canvas.drawPath(wings, fillP);
        break;
      default: // Flame of Focus
        final flame = Path()
          ..moveTo(c.dx, c.dy - r * 0.56)
          ..quadraticBezierTo(c.dx + r * 0.50, c.dy + r * 0.04, c.dx, c.dy + r * 0.50)
          ..quadraticBezierTo(c.dx - r * 0.50, c.dy + r * 0.04, c.dx, c.dy - r * 0.56);
        canvas.drawPath(flame, fillP);
        final inner = Path()
          ..moveTo(c.dx, c.dy - r * 0.14)
          ..quadraticBezierTo(c.dx + r * 0.22, c.dy + r * 0.16, c.dx, c.dy + r * 0.40)
          ..quadraticBezierTo(c.dx - r * 0.22, c.dy + r * 0.16, c.dx, c.dy - r * 0.14);
        canvas.drawPath(inner, altP);
    }
  }

  void _drawFourPointStar(Canvas canvas, Offset c, double radius, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - radius)
      ..quadraticBezierTo(c.dx + radius * 0.2, c.dy - radius * 0.2, c.dx + radius, c.dy)
      ..quadraticBezierTo(c.dx + radius * 0.2, c.dy + radius * 0.2, c.dx, c.dy + radius)
      ..quadraticBezierTo(c.dx - radius * 0.2, c.dy + radius * 0.2, c.dx - radius, c.dy)
      ..quadraticBezierTo(c.dx - radius * 0.2, c.dy - radius * 0.2, c.dx, c.dy - radius);
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawEightPointStar(Canvas canvas, Offset c, double outerR, double innerR, Color color) {
    final path = Path();
    for (int i = 0; i < 16; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = (i * math.pi / 8) - math.pi / 2;
      final pt = Offset(c.dx + math.cos(angle) * r, c.dy + math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawPolygon(Canvas canvas, Offset c, double radius, int sides, Paint paint) {
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final a = (i * 2 * math.pi / sides) - math.pi / 2;
      final pt = Offset(c.dx + math.cos(a) * radius, c.dy + math.sin(a) * radius);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant MeeqafAvatarPainter oldDelegate) {
    return oldDelegate.spec.index != spec.index;
  }
}

/// Picks an image from the device, center-crops to square, resizes to 256x256,
/// and encodes as a compact JPEG data URL (`<= 35 KB`) safe for Firestore sync.
class AvatarImageProcessor {
  static Future<String?> pickAndCompressAvatar() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (file == null) return null;

    final rawBytes = await file.readAsBytes();
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) return null;

    final cropSize = math.min(decoded.width, decoded.height);
    final xOffset = ((decoded.width - cropSize) / 2).round();
    final yOffset = ((decoded.height - cropSize) / 2).round();

    final cropped = img.copyCrop(
      decoded,
      x: xOffset,
      y: yOffset,
      width: cropSize,
      height: cropSize,
    );
    final resized = img.copyResize(cropped, width: 256, height: 256);

    List<int> jpgBytes = img.encodeJpg(resized, quality: 82);
    if (jpgBytes.length > 35000) {
      jpgBytes = img.encodeJpg(resized, quality: 65);
    }
    if (jpgBytes.length > 35000) {
      jpgBytes = img.encodeJpg(resized, quality: 45);
    }

    return 'data:image/jpeg;base64,${base64Encode(jpgBytes)}';
  }
}
