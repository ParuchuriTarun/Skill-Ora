import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/sound_fx.dart';
import '../../../domain/models/customization.dart';
import '../../features/onboarding/widgets/onboarding_motion.dart';
import '../app_theme.dart';
import 'clay_widgets.dart';

/// Scenic customizable vector Avatar card/banner designed to fit comfortably inside
/// the stretched Profile Top Panel as well as customizer previews.
class AvatarBannerCanvas extends StatelessWidget {
  const AvatarBannerCanvas({
    super.key,
    required this.config,
    this.height = 178,
    this.borderRadius = 24,
    this.onTapEdit,
    this.badgeText,
  });

  final AvatarConfig config;
  final double height;
  final double borderRadius;
  final VoidCallback? onTapEdit;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _ScenicAvatarPainter(config: config),
            ),
            if (badgeText != null)
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    badgeText!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            if (onTapEdit != null)
              Positioned(
                right: 12,
                top: 12,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    SoundFx.tap();
                    onTapEdit!();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.palette_rounded,
                          size: 14,
                          color: SkillOraColors.primary,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Customize Avatar',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: SkillOraColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScenicAvatarPainter extends CustomPainter {
  const _ScenicAvatarPainter({required this.config});

  final AvatarConfig config;

  Color _palette(int idx) =>
      AvatarConfig.paletteColors[idx.clamp(0, AvatarConfig.paletteColors.length - 1)];

  Color get _skin =>
      AvatarConfig.skinTones[config.skinIndex.clamp(0, AvatarConfig.skinTones.length - 1)];

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackground(canvas, size);
    _paintCharacter(canvas, size);
  }

  void _paintBackground(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    switch (config.bgTheme) {
      case 'dubai':
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFB923C), Color(0xFFFCD34D), Color(0xFFFEF3C7)],
            ).createShader(rect),
        );
        // Sun glow
        canvas.drawCircle(
          Offset(size.width * 0.22, size.height * 0.30),
          size.height * 0.20,
          Paint()..color = const Color(0xFFFFFBEB).withValues(alpha: 0.85),
        );
        // Distant Dubai skyline + Burj silhouette
        final skylinePaint = Paint()..color = const Color(0xFFD97706).withValues(alpha: 0.35);
        canvas.drawRect(
          Rect.fromLTWH(size.width * 0.08, size.height * 0.44, 18, size.height * 0.40),
          skylinePaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(size.width * 0.16, size.height * 0.36, 14, size.height * 0.48),
          skylinePaint,
        );
        final burj = Path()
          ..moveTo(size.width * 0.78, size.height * 0.84)
          ..lineTo(size.width * 0.805, size.height * 0.40)
          ..lineTo(size.width * 0.818, size.height * 0.10)
          ..lineTo(size.width * 0.822, size.height * 0.03)
          ..lineTo(size.width * 0.826, size.height * 0.10)
          ..lineTo(size.width * 0.84, size.height * 0.40)
          ..lineTo(size.width * 0.865, size.height * 0.84)
          ..close();
        canvas.drawPath(burj, Paint()..color = const Color(0xFFB45309).withValues(alpha: 0.45));
        // Golden dunes
        final dune1 = Path()
          ..moveTo(0, size.height * 0.78)
          ..quadraticBezierTo(size.width * 0.28, size.height * 0.65, size.width * 0.58, size.height * 0.76)
          ..quadraticBezierTo(size.width * 0.82, size.height * 0.84, size.width, size.height * 0.72)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(dune1, Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.65));
        break;

      case 'india':
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0EA5E9), Color(0xFFFED7AA), Color(0xFFFDA4AF)],
            ).createShader(rect),
        );
        // Taj-inspired dome & minarets silhouette
        final monument = Paint()..color = Colors.white.withValues(alpha: 0.68);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(size.width * 0.12, size.height * 0.50, size.width * 0.26, size.height * 0.36),
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(6),
          ),
          monument,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(size.width * 0.25, size.height * 0.44),
            width: 34,
            height: 36,
          ),
          monument,
        );
        // Minarets
        for (final mx in [0.09, 0.41, 0.82, 0.90]) {
          canvas.drawRect(
            Rect.fromLTWH(size.width * mx, size.height * 0.36, 7, size.height * 0.50),
            monument,
          );
          canvas.drawCircle(
            Offset(size.width * mx + 3.5, size.height * 0.34),
            5,
            monument,
          );
        }
        // Lotus pond foreground
        canvas.drawRect(
          Rect.fromLTWH(0, size.height * 0.78, size.width, size.height * 0.22),
          Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.45),
        );
        break;

      case 'africa':
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFEA580C), Color(0xFFF59E0B), Color(0xFFFDE047)],
            ).createShader(rect),
        );
        // Large savannah sun
        canvas.drawCircle(
          Offset(size.width * 0.76, size.height * 0.44),
          size.height * 0.28,
          Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.85),
        );
        // Acacia tree silhouette
        final treePaint = Paint()
          ..color = const Color(0xFF451A03).withValues(alpha: 0.78)
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(size.width * 0.20, size.height * 0.82),
          Offset(size.width * 0.22, size.height * 0.44),
          treePaint..strokeWidth = 6,
        );
        canvas.drawLine(
          Offset(size.width * 0.215, size.height * 0.56),
          Offset(size.width * 0.14, size.height * 0.44),
          treePaint..strokeWidth = 3.5,
        );
        canvas.drawLine(
          Offset(size.width * 0.215, size.height * 0.54),
          Offset(size.width * 0.29, size.height * 0.44),
          treePaint..strokeWidth = 3.5,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(size.width * 0.21, size.height * 0.40),
            width: 82,
            height: 22,
          ),
          treePaint..style = PaintingStyle.fill,
        );
        // Horizon savanna ground
        canvas.drawRect(
          Rect.fromLTWH(0, size.height * 0.78, size.width, size.height * 0.22),
          Paint()..color = const Color(0xFF78350F).withValues(alpha: 0.60),
        );
        break;

      case 'space':
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F172A), Color(0xFF312E81), Color(0xFF4C1D95)],
            ).createShader(rect),
        );
        final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.82);
        for (final pt in const [
          Offset(0.10, 0.22),
          Offset(0.19, 0.54),
          Offset(0.31, 0.18),
          Offset(0.68, 0.20),
          Offset(0.84, 0.28),
          Offset(0.90, 0.58),
          Offset(0.75, 0.70),
        ]) {
          canvas.drawCircle(
            Offset(size.width * pt.dx, size.height * pt.dy),
            2.2,
            starPaint,
          );
        }
        // Ringed planet
        final planetCenter = Offset(size.width * 0.18, size.height * 0.32);
        canvas.drawCircle(
          planetCenter,
          20,
          Paint()..color = const Color(0xFF38BDF8),
        );
        canvas.save();
        canvas.translate(planetCenter.dx, planetCenter.dy);
        canvas.rotate(-0.35);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 58, height: 14),
          Paint()
            ..color = const Color(0xFFFDE047).withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2,
        );
        canvas.restore();
        break;

      case 'forest':
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF6EE7B7), Color(0xFF10B981), Color(0xFF047857)],
            ).createShader(rect),
        );
        for (final tree in [
          (0.12, 0.54, 42.0),
          (0.24, 0.48, 52.0),
          (0.78, 0.50, 48.0),
          (0.90, 0.56, 40.0),
        ]) {
          final cx = size.width * tree.$1;
          final baseY = size.height * 0.86;
          final topY = size.height * tree.$2;
          final tri = Path()
            ..moveTo(cx, topY)
            ..lineTo(cx - tree.$3 * 0.5, baseY)
            ..lineTo(cx + tree.$3 * 0.5, baseY)
            ..close();
          canvas.drawPath(
            tri,
            Paint()..color = const Color(0xFF064E3B).withValues(alpha: 0.55),
          );
        }
        canvas.drawRect(
          Rect.fromLTWH(0, size.height * 0.82, size.width, size.height * 0.18),
          Paint()..color = const Color(0xFF065F46),
        );
        break;

      case 'ocean':
      default:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7DD3FC), Color(0xFF258BE6), Color(0xFF1D4ED8)],
            ).createShader(rect),
        );
        // Sun + soft waves
        canvas.drawCircle(
          Offset(size.width * 0.18, size.height * 0.28),
          size.height * 0.14,
          Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.85),
        );
        final wave1 = Path()
          ..moveTo(0, size.height * 0.74)
          ..quadraticBezierTo(size.width * 0.25, size.height * 0.64, size.width * 0.50, size.height * 0.74)
          ..quadraticBezierTo(size.width * 0.75, size.height * 0.84, size.width, size.height * 0.72)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(wave1, Paint()..color = Colors.white.withValues(alpha: 0.22));
        final wave2 = Path()
          ..moveTo(0, size.height * 0.84)
          ..quadraticBezierTo(size.width * 0.30, size.height * 0.90, size.width * 0.65, size.height * 0.80)
          ..quadraticBezierTo(size.width * 0.85, size.height * 0.74, size.width, size.height * 0.82)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(wave2, Paint()..color = const Color(0xFF0C4A6E).withValues(alpha: 0.26));
        break;
    }
  }

  void _paintCharacter(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final bottom = size.height;
    final headCenter = Offset(cx, size.height * 0.48);
    final headR = math.min(size.height * 0.24, 42.0);

    final shirtColor = _palette(config.shirtColorIndex);
    final hairColor = _palette(config.hairColorIndex);
    final capColor = _palette(config.capColorIndex);
    final glassesColor = _palette(config.glassesColorIndex);
    final strokePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Back long hair layer (behind head & shoulders)
    if (config.hairStyle == 'long') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, headCenter.dy + headR * 0.55),
            width: headR * 2.35,
            height: headR * 2.35,
          ),
          Radius.circular(headR),
        ),
        Paint()..color = hairColor,
      );
    }

    // Shoulders & shirt
    final shoulderW = headR * 2.75;
    final torsoTop = headCenter.dy + headR * 0.95;
    final torsoRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - shoulderW / 2, torsoTop, shoulderW, bottom - torsoTop + 8),
      topLeft: Radius.circular(headR * 1.15),
      topRight: Radius.circular(headR * 1.15),
    );
    canvas.drawRRect(torsoRect, Paint()..color = shirtColor);
    canvas.drawRRect(torsoRect, strokePaint);

    // Shirt style details
    if (config.shirtStyle == 'hoodie') {
      // Hoodie collar + drawstrings
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, torsoTop + 6), width: headR * 1.05, height: 18),
        Paint()..color = Color.lerp(shirtColor, Colors.black, 0.20)!,
      );
      final stringPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.88)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx - 10, torsoTop + 14), Offset(cx - 12, torsoTop + 34), stringPaint);
      canvas.drawLine(Offset(cx + 10, torsoTop + 14), Offset(cx + 12, torsoTop + 34), stringPaint);
    } else if (config.shirtStyle == 'collar') {
      final collarPaint = Paint()..color = Colors.white.withValues(alpha: 0.92);
      final leftCollar = Path()
        ..moveTo(cx - 18, torsoTop)
        ..lineTo(cx - 3, torsoTop + 14)
        ..lineTo(cx - 18, torsoTop + 18)
        ..close();
      final rightCollar = Path()
        ..moveTo(cx + 18, torsoTop)
        ..lineTo(cx + 3, torsoTop + 14)
        ..lineTo(cx + 18, torsoTop + 18)
        ..close();
      canvas.drawPath(leftCollar, collarPaint);
      canvas.drawPath(rightCollar, collarPaint);
    } else if (config.shirtStyle == 'kurta') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 4, torsoTop + 4, 8, 34),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFFFDE68A),
      );
      for (final by in [torsoTop + 12, torsoTop + 21, torsoTop + 30]) {
        canvas.drawCircle(Offset(cx, by), 1.8, Paint()..color = const Color(0xFFB45309));
      }
    }

    // Neck
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, headCenter.dy + headR * 0.82),
          width: headR * 0.56,
          height: headR * 0.64,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = Color.lerp(_skin, Colors.black, 0.08)!,
    );

    // Ears
    for (final side in [-1.0, 1.0]) {
      canvas.drawCircle(
        Offset(cx + side * (headR - 2), headCenter.dy + 4),
        headR * 0.24,
        Paint()..color = _skin,
      );
    }

    // Head
    canvas.drawCircle(headCenter, headR, Paint()..color = _skin);
    canvas.drawCircle(headCenter, headR, strokePaint);

    // Rosy cheeks
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + side * headR * 0.52, headCenter.dy + headR * 0.26),
          width: headR * 0.34,
          height: headR * 0.20,
        ),
        Paint()..color = const Color(0xFFFB7185).withValues(alpha: 0.28),
      );
    }

    // Hair
    _paintHair(canvas, headCenter, headR, hairColor);

    // Eyes
    final eyeY = headCenter.dy - headR * 0.02;
    for (final side in [-1.0, 1.0]) {
      final ex = cx + side * headR * 0.34;
      canvas.drawCircle(Offset(ex, eyeY), headR * 0.13, Paint()..color = const Color(0xFF0F172A));
      canvas.drawCircle(
        Offset(ex - 1.5, eyeY - 1.5),
        headR * 0.045,
        Paint()..color = Colors.white,
      );
    }

    // Friendly smile
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx, headCenter.dy + headR * 0.34),
        width: headR * 0.56,
        height: headR * 0.38,
      ),
      0.15,
      math.pi - 0.30,
      false,
      Paint()
        ..color = const Color(0xFF5A2E1A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Spectacles / Sunglasses
    _paintGlasses(canvas, headCenter, headR, glassesColor);

    // Cap / Headwear
    _paintCap(canvas, headCenter, headR, capColor);
  }

  void _paintHair(Canvas canvas, Offset c, double r, Color color) {
    final p = Paint()..color = color;
    switch (config.hairStyle) {
      case 'none':
        break;
      case 'buzz':
        canvas.drawArc(
          Rect.fromCenter(center: c, width: r * 2.02, height: r * 2.02),
          math.pi,
          math.pi,
          true,
          p,
        );
        break;
      case 'curly':
        for (final offset in [
          Offset(-r * 0.72, -r * 0.46),
          Offset(-r * 0.42, -r * 0.80),
          Offset(0, -r * 0.90),
          Offset(r * 0.42, -r * 0.80),
          Offset(r * 0.72, -r * 0.46),
        ]) {
          canvas.drawCircle(c + offset, r * 0.38, p);
        }
        break;
      case 'spiky':
        final spikes = Path()
          ..moveTo(c.dx - r * 0.92, c.dy - r * 0.25)
          ..lineTo(c.dx - r * 0.65, c.dy - r * 1.15)
          ..lineTo(c.dx - r * 0.22, c.dy - r * 0.82)
          ..lineTo(c.dx, c.dy - r * 1.28)
          ..lineTo(c.dx + r * 0.24, c.dy - r * 0.82)
          ..lineTo(c.dx + r * 0.68, c.dy - r * 1.12)
          ..lineTo(c.dx + r * 0.92, c.dy - r * 0.25)
          ..close();
        canvas.drawPath(spikes, p);
        break;
      case 'long':
      case 'short':
      default:
        canvas.drawArc(
          Rect.fromCenter(center: Offset(c.dx, c.dy - r * 0.08), width: r * 2.12, height: r * 1.98),
          math.pi * 0.96,
          math.pi * 1.08,
          true,
          p,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(c.dx - r * 0.20, c.dy - r * 0.72), width: r * 1.30, height: r * 0.56),
          p,
        );
        break;
    }
  }

  void _paintGlasses(Canvas canvas, Offset c, double r, Color frameColor) {
    if (config.glassesStyle == 'none') return;
    final eyeY = c.dy - r * 0.02;
    final leftCx = c.dx - r * 0.34;
    final rightCx = c.dx + r * 0.34;
    final frame = Paint()
      ..color = frameColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;

    switch (config.glassesStyle) {
      case 'shades':
        final lens = Paint()..color = frameColor.withValues(alpha: 0.92);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(leftCx, eyeY), width: r * 0.62, height: r * 0.42),
            const Radius.circular(6),
          ),
          lens,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(rightCx, eyeY), width: r * 0.62, height: r * 0.42),
            const Radius.circular(6),
          ),
          lens,
        );
        canvas.drawLine(Offset(leftCx + r * 0.28, eyeY - 3), Offset(rightCx - r * 0.28, eyeY - 3), frame);
        break;

      case 'round':
        canvas.drawCircle(Offset(leftCx, eyeY), r * 0.27, frame);
        canvas.drawCircle(Offset(rightCx, eyeY), r * 0.27, frame);
        canvas.drawLine(Offset(leftCx + r * 0.27, eyeY), Offset(rightCx - r * 0.27, eyeY), frame);
        break;

      case 'aviator':
        final tint = Paint()..color = const Color(0xFF0EA5E9).withValues(alpha: 0.32);
        for (final cx in [leftCx, rightCx]) {
          final rect = Rect.fromCenter(center: Offset(cx, eyeY + 2), width: r * 0.60, height: r * 0.48);
          canvas.drawOval(rect, tint);
          canvas.drawOval(rect, frame);
        }
        canvas.drawLine(Offset(leftCx + r * 0.26, eyeY - 4), Offset(rightCx - r * 0.26, eyeY - 4), frame);
        break;

      case 'square':
      default:
        for (final cx in [leftCx, rightCx]) {
          final rect = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, eyeY), width: r * 0.58, height: r * 0.40),
            const Radius.circular(4),
          );
          canvas.drawRRect(rect, frame);
        }
        canvas.drawLine(Offset(leftCx + r * 0.29, eyeY - 2), Offset(rightCx - r * 0.29, eyeY - 2), frame);
        break;
    }
  }

  void _paintCap(Canvas canvas, Offset c, double r, Color color) {
    if (config.capStyle == 'none') return;
    final p = Paint()..color = color;
    final trim = Paint()..color = Colors.white.withValues(alpha: 0.88);
    switch (config.capStyle) {
      case 'baseball':
        canvas.drawArc(
          Rect.fromCenter(center: Offset(c.dx, c.dy - r * 0.34), width: r * 2.04, height: r * 1.48),
          math.pi,
          math.pi,
          true,
          p,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(c.dx - r * 0.30, c.dy - r * 0.42, r * 1.62, r * 0.22),
            const Radius.circular(8),
          ),
          Paint()..color = Color.lerp(color, Colors.black, 0.22)!,
        );
        break;

      case 'beanie':
        canvas.drawArc(
          Rect.fromCenter(center: Offset(c.dx, c.dy - r * 0.30), width: r * 2.05, height: r * 1.65),
          math.pi,
          math.pi,
          true,
          p,
        );
        canvas.drawCircle(Offset(c.dx, c.dy - r * 1.18), r * 0.22, trim);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(c.dx, c.dy - r * 0.34), width: r * 2.10, height: r * 0.32),
            const Radius.circular(8),
          ),
          Paint()..color = Color.lerp(color, Colors.white, 0.24)!,
        );
        break;

      case 'keffiyeh':
        // Flowing drape behind ears
        final drape = Path()
          ..moveTo(c.dx - r * 1.05, c.dy - r * 0.48)
          ..quadraticBezierTo(c.dx, c.dy - r * 1.25, c.dx + r * 1.05, c.dy - r * 0.48)
          ..lineTo(c.dx + r * 1.22, c.dy + r * 0.78)
          ..lineTo(c.dx - r * 1.22, c.dy + r * 0.78)
          ..close();
        canvas.drawPath(drape, Paint()..color = Colors.white.withValues(alpha: 0.94));
        // Red/colored check accents + Agal black headband ring
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(c.dx, c.dy - r * 0.62), width: r * 1.92, height: r * 0.22),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFF0F172A),
        );
        break;

      case 'turban':
        canvas.drawOval(
          Rect.fromCenter(center: Offset(c.dx - r * 0.12, c.dy - r * 0.74), width: r * 1.98, height: r * 0.92),
          p,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(c.dx + r * 0.14, c.dy - r * 0.68), width: r * 1.90, height: r * 0.80),
          Paint()..color = Color.lerp(color, Colors.white, 0.16)!,
        );
        canvas.drawCircle(Offset(c.dx, c.dy - r * 0.82), r * 0.14, Paint()..color = const Color(0xFFFBBF24));
        break;

      case 'crown':
        final crown = Path()
          ..moveTo(c.dx - r * 0.78, c.dy - r * 0.72)
          ..lineTo(c.dx - r * 0.85, c.dy - r * 1.32)
          ..lineTo(c.dx - r * 0.34, c.dy - r * 0.96)
          ..lineTo(c.dx, c.dy - r * 1.42)
          ..lineTo(c.dx + r * 0.34, c.dy - r * 0.96)
          ..lineTo(c.dx + r * 0.85, c.dy - r * 1.32)
          ..lineTo(c.dx + r * 0.78, c.dy - r * 0.72)
          ..close();
        canvas.drawPath(crown, Paint()..color = const Color(0xFFFBBF24));
        canvas.drawCircle(Offset(c.dx, c.dy - r * 0.95), r * 0.10, Paint()..color = const Color(0xFFEF4444));
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ScenicAvatarPainter oldDelegate) =>
      oldDelegate.config.bgTheme != config.bgTheme ||
      oldDelegate.config.skinIndex != config.skinIndex ||
      oldDelegate.config.hairStyle != config.hairStyle ||
      oldDelegate.config.hairColorIndex != config.hairColorIndex ||
      oldDelegate.config.shirtStyle != config.shirtStyle ||
      oldDelegate.config.shirtColorIndex != config.shirtColorIndex ||
      oldDelegate.config.capStyle != config.capStyle ||
      oldDelegate.config.capColorIndex != config.capColorIndex ||
      oldDelegate.config.glassesStyle != config.glassesStyle ||
      oldDelegate.config.glassesColorIndex != config.glassesColorIndex;
}

/// Interactive pop-up dialog allowing the user to customize Background, Skin,
/// Hair, Cap/Headwear, Spectacles, and Shirt with instant live preview.
Future<void> showAvatarCustomizerSheet(
  BuildContext context, {
  required AvatarConfig initial,
  required ValueChanged<AvatarConfig> onChanged,
}) async {
  var current = initial;
  await showClayPopupDialog<void>(
    context: context,
    backgroundColor: SkillOraColors.clayCanvas,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        void update(AvatarConfig next) {
          HapticFeedback.selectionClick();
          SoundFx.toggle();
          setSheetState(() => current = next);
          onChanged(next);
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.face_retouching_natural_rounded,
                      color: SkillOraColors.primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Customize Avatar',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: SkillOraColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
                const SizedBox(height: 12),
                AvatarBannerCanvas(config: current, height: 158),
                const SizedBox(height: 16),
                _SectionLabel('BACKGROUND WORLD'),
                _OptionChipWrap(
                  options: AvatarConfig.bgThemes,
                  selected: current.bgTheme,
                  onSelect: (v) => update(current.copyWith(bgTheme: v)),
                ),
                const SizedBox(height: 14),
                _SectionLabel('SKIN TONE'),
                _ColorDotRow(
                  colors: AvatarConfig.skinTones,
                  selectedIndex: current.skinIndex,
                  onSelect: (i) => update(current.copyWith(skinIndex: i)),
                ),
                const SizedBox(height: 14),
                _SectionLabel('CAP & HEADWEAR'),
                _OptionChipWrap(
                  options: AvatarConfig.capStyles,
                  selected: current.capStyle,
                  onSelect: (v) => update(current.copyWith(capStyle: v)),
                ),
                const SizedBox(height: 8),
                _ColorDotRow(
                  colors: AvatarConfig.paletteColors,
                  selectedIndex: current.capColorIndex,
                  onSelect: (i) => update(current.copyWith(capColorIndex: i)),
                ),
                const SizedBox(height: 14),
                _SectionLabel('HAIR STYLE & COLOR'),
                _OptionChipWrap(
                  options: AvatarConfig.hairStyles,
                  selected: current.hairStyle,
                  onSelect: (v) => update(current.copyWith(hairStyle: v)),
                ),
                const SizedBox(height: 8),
                _ColorDotRow(
                  colors: AvatarConfig.paletteColors,
                  selectedIndex: current.hairColorIndex,
                  onSelect: (i) => update(current.copyWith(hairColorIndex: i)),
                ),
                const SizedBox(height: 14),
                _SectionLabel('SPECTACLES'),
                _OptionChipWrap(
                  options: AvatarConfig.glassesStyles,
                  selected: current.glassesStyle,
                  onSelect: (v) => update(current.copyWith(glassesStyle: v)),
                ),
                const SizedBox(height: 8),
                _ColorDotRow(
                  colors: AvatarConfig.paletteColors,
                  selectedIndex: current.glassesColorIndex,
                  onSelect: (i) => update(current.copyWith(glassesColorIndex: i)),
                ),
                const SizedBox(height: 14),
                _SectionLabel('SHIRT STYLE & COLOR'),
                _OptionChipWrap(
                  options: AvatarConfig.shirtStyles,
                  selected: current.shirtStyle,
                  onSelect: (v) => update(current.copyWith(shirtStyle: v)),
                ),
                const SizedBox(height: 8),
                _ColorDotRow(
                  colors: AvatarConfig.paletteColors,
                  selectedIndex: current.shirtColorIndex,
                  onSelect: (i) => update(current.copyWith(shirtColorIndex: i)),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    SoundFx.tap();
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Done'),
                ),
              ],
            ),
        );
      },
    ),
  );
}

/// Interactive pop-up dialog allowing the user to customize their Splashy mascot
/// colors, accessory, and water spout particles.
Future<void> showSplashyCustomizerSheet(
  BuildContext context, {
  required SplashyConfig initial,
  required ValueChanged<SplashyConfig> onChanged,
}) async {
  var current = initial;
  await showClayPopupDialog<void>(
    context: context,
    backgroundColor: SkillOraColors.clayCanvas,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        void update(SplashyConfig next) {
          HapticFeedback.selectionClick();
          SoundFx.toggle();
          setSheetState(() => current = next);
          onChanged(next);
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.water_drop_rounded,
                      color: SkillOraColors.primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Customize Splashy',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: SkillOraColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
                const SizedBox(height: 12),
                Container(
                  height: 150,
                  decoration: clayRecessedDecoration(radius: 22),
                  alignment: Alignment.center,
                  child: FloatingSplashy(
                    height: 128,
                    mood: SplashyMood.celebrate,
                    autoWave: true,
                    config: current,
                  ),
                ),
                const SizedBox(height: 16),
                _SectionLabel('SPLASHY COLOR'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: SplashyConfig.colorOptions.map((c) {
                    final selected = c.$1 == current.colorKey;
                    return GestureDetector(
                      onTap: () => update(current.copyWith(colorKey: c.$1)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? c.$4.withValues(alpha: 0.14)
                              : SkillOraColors.claySurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? c.$4 : SkillOraColors.border,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(colors: [c.$3, c.$4]),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              c.$2,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? c.$4
                                    : SkillOraColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                _SectionLabel('ACCESSORY'),
                _OptionChipWrap(
                  options: SplashyConfig.accessories,
                  selected: current.accessory,
                  onSelect: (v) => update(current.copyWith(accessory: v)),
                ),
                const SizedBox(height: 14),
                _SectionLabel('SPOUT EFFECT'),
                _OptionChipWrap(
                  options: SplashyConfig.spoutEffects,
                  selected: current.spoutEffect,
                  onSelect: (v) => update(current.copyWith(spoutEffect: v)),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    SoundFx.success();
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Save Splashy'),
                ),
              ],
            ),
        );
      },
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
          color: SkillOraColors.textSecondary,
        ),
      ),
    );
  }
}

class _OptionChipWrap extends StatelessWidget {
  const _OptionChipWrap({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final isSel = opt.$1 == selected;
        return GestureDetector(
          onTap: () => onSelect(opt.$1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: clayBoxDecoration(
              active: isSel,
              radius: 14,
            ),
            child: Text(
              opt.$2,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSel ? Colors.white : SkillOraColors.textPrimary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ColorDotRow extends StatelessWidget {
  const _ColorDotRow({
    required this.colors,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<Color> colors;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: List.generate(colors.length, (i) {
        final isSel = i == selectedIndex;
        return GestureDetector(
          onTap: () => onSelect(i),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors[i],
              border: Border.all(
                color: isSel ? Colors.white : Colors.black.withValues(alpha: 0.14),
                width: isSel ? 3 : 1.5,
              ),
              boxShadow: isSel
                  ? [
                      BoxShadow(
                        color: colors[i].withValues(alpha: 0.45),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: isSel
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : null,
          ),
        );
      }),
    );
  }
}
