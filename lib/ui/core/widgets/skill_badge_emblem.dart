import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../domain/models/customization.dart';
import '../app_theme.dart';

/// Custom-shaped, vector-painted achievement badge emblem where every
/// [SkillBadge] has its own distinct silhouette, bevel, and surface finish.
class SkillBadgeEmblem extends StatelessWidget {
  const SkillBadgeEmblem({
    super.key,
    required this.badge,
    this.size = 54,
    this.unlocked = true,
    this.showShine = false,
    this.shinePhase = 0.0,
  });

  final SkillBadge badge;
  final double size;
  final bool unlocked;
  final bool showShine;
  final double shinePhase;

  @override
  Widget build(BuildContext context) {
    final iconSize = size * 0.42;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _BadgeShapePainter(
              badgeId: badge.id,
              color: badge.color,
              unlocked: unlocked,
              showShine: showShine,
              shinePhase: shinePhase,
            ),
          ),
          Icon(
            badge.icon,
            size: iconSize,
            color: unlocked ? Colors.white : SkillOraColors.textTertiary,
            shadows: unlocked
                ? [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      offset: const Offset(0, 2),
                      blurRadius: 4,
                    ),
                  ]
                : null,
          ),
        ],
      ),
    );
  }
}

class _BadgeShapePainter extends CustomPainter {
  _BadgeShapePainter({
    required this.badgeId,
    required this.color,
    required this.unlocked,
    required this.showShine,
    this.shinePhase = 0.0,
  });

  final String badgeId;
  final Color color;
  final bool unlocked;
  final bool showShine;
  final double shinePhase;

  Path _buildShapePath(Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = math.min(w, h) * 0.45;

    switch (badgeId) {
      case 'started':
        // Crisp upright hexagon crest.
        return _regularPolygon(cx, cy, r, 6, -math.pi / 2);

      case 'goals':
        // Faceted diamond-shield (4-point chamfered kite).
        final path = Path()
          ..moveTo(cx, cy - r * 1.04)
          ..lineTo(cx + r * 0.96, cy - r * 0.12)
          ..lineTo(cx + r * 0.56, cy + r * 0.88)
          ..lineTo(cx, cy + r * 1.05)
          ..lineTo(cx - r * 0.56, cy + r * 0.88)
          ..lineTo(cx - r * 0.96, cy - r * 0.12)
          ..close();
        return path;

      case 'scholar':
        // Classic heraldic pointed shield.
        final path = Path()
          ..moveTo(cx - r * 0.86, cy - r * 0.78)
          ..quadraticBezierTo(cx, cy - r * 1.06, cx + r * 0.86, cy - r * 0.78)
          ..lineTo(cx + r * 0.86, cy + r * 0.04)
          ..quadraticBezierTo(
            cx + r * 0.80,
            cy + r * 0.72,
            cx,
            cy + r * 1.04,
          )
          ..quadraticBezierTo(
            cx - r * 0.80,
            cy + r * 0.72,
            cx - r * 0.86,
            cy + r * 0.04,
          )
          ..close();
        return path;

      case 'focus':
        // Sharp octagonal bolt medal.
        return _regularPolygon(cx, cy, r * 1.02, 8, math.pi / 8);

      case 'streak':
        // 10-point scalloped sunburst rosette.
        return _scallopedSeal(cx, cy, r * 1.04, r * 0.86, 10);

      case 'walker':
        // Trophy pennant crest with bottom ribbon notch.
        final path = Path()
          ..moveTo(cx - r * 0.84, cy - r * 0.62)
          ..quadraticBezierTo(cx, cy - r * 1.12, cx + r * 0.84, cy - r * 0.62)
          ..lineTo(cx + r * 0.84, cy + r * 0.74)
          ..lineTo(cx + r * 0.36, cy + r * 1.02)
          ..lineTo(cx, cy + r * 0.76)
          ..lineTo(cx - r * 0.36, cy + r * 1.02)
          ..lineTo(cx - r * 0.84, cy + r * 0.74)
          ..close();
        return path;

      default:
        return _regularPolygon(cx, cy, r, 6, -math.pi / 2);
    }
  }

  Path _regularPolygon(
    double cx,
    double cy,
    double radius,
    int sides,
    double startAngle,
  ) {
    final path = Path();
    for (var i = 0; i < sides; i++) {
      final a = startAngle + (i * 2 * math.pi / sides);
      final x = cx + radius * math.cos(a);
      final y = cy + radius * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  Path _scallopedSeal(
    double cx,
    double cy,
    double outerR,
    double innerR,
    int lobes,
  ) {
    final path = Path();
    final steps = lobes * 2;
    for (var i = 0; i < steps; i++) {
      final a = -math.pi / 2 + (i * math.pi / lobes);
      final nextA = -math.pi / 2 + ((i + 1) * math.pi / lobes);
      final midA = (a + nextA) / 2;
      final r1 = i.isEven ? outerR : innerR;
      final r2 = i.isEven ? innerR : outerR;
      final ctrlR = outerR * 1.08;
      final p1 = Offset(cx + r1 * math.cos(a), cy + r1 * math.sin(a));
      final p2 = Offset(cx + r2 * math.cos(nextA), cy + r2 * math.sin(nextA));
      final ctrl = Offset(cx + ctrlR * math.cos(midA), cy + ctrlR * math.sin(midA));
      if (i == 0) path.moveTo(p1.dx, p1.dy);
      path.quadraticBezierTo(ctrl.dx, ctrl.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildShapePath(size);
    final rect = Offset.zero & size;

    if (unlocked) {
      // Soft ambient badge glow.
      canvas.drawPath(
        path.shift(Offset(0, size.height * 0.05)),
        Paint()
          ..color = color.withValues(alpha: 0.34)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.08),
      );

      final light = Color.lerp(color, Colors.white, 0.28)!;
      final deep = Color.lerp(color, Colors.black, 0.18)!;

      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light, color, deep],
          ).createShader(rect),
      );

      // Glossy upper bevel highlight + animated sweeping sheen.
      canvas.save();
      canvas.clipPath(path);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.36, size.height * 0.22),
          width: size.width * 0.82,
          height: size.height * 0.42,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.22),
      );
      if (showShine) {
        final sweepX = (-0.5 + (shinePhase % 1.0) * 2.0) * size.width;
        canvas.save();
        canvas.translate(sweepX, size.height * 0.5);
        canvas.rotate(0.45);
        final bandRect = Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 0.36,
          height: size.height * 1.8,
        );
        canvas.drawRect(
          bandRect,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.0),
                Colors.white.withValues(alpha: 0.52),
                Colors.white.withValues(alpha: 0.0),
              ],
            ).createShader(bandRect),
        );
        canvas.restore();
      }
      canvas.restore();

      // Crisp inner rim.
      canvas.save();
      canvas.translate(size.width / 2, size.height / 2);
      canvas.scale(0.84);
      canvas.translate(-size.width / 2, -size.height / 2);
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, size.width * 0.03),
      );
      canvas.restore();

      // Outer white rim.
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, size.width * 0.034),
      );

      if (showShine) {
        final twinkle = 0.65 + 0.35 * math.sin(shinePhase * math.pi * 4).abs();
        final sparklePaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.92 * twinkle);
        _drawFourPointSparkle(
          canvas,
          Offset(size.width * 0.16, size.height * 0.18),
          size.width * (0.055 + 0.02 * twinkle),
          sparklePaint,
        );
        _drawFourPointSparkle(
          canvas,
          Offset(size.width * 0.84, size.height * 0.22),
          size.width * (0.042 + 0.015 * (1.0 - twinkle)),
          sparklePaint,
        );
      }
    } else {
      canvas.drawPath(
        path,
        Paint()..color = SkillOraColors.clayTrack,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, size.width * 0.03),
      );
    }
  }

  void _drawFourPointSparkle(
    Canvas canvas,
    Offset c,
    double r,
    Paint paint,
  ) {
    final star = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(star, paint);
  }

  @override
  bool shouldRepaint(covariant _BadgeShapePainter old) =>
      old.badgeId != badgeId ||
      old.color != color ||
      old.unlocked != unlocked ||
      old.showShine != showShine ||
      old.shinePhase != shinePhase;
}
