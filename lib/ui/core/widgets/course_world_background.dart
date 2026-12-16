import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Nine immersive, water-inclusive interactive backgrounds for Course Detail.
///
/// Course 1 always uses `ocean` (existing underwater fish world). Subsequent
/// courses receive a random non-repeating world from the other 8 scenes:
/// - 4 distinct blue water worlds (`glacialAurora`, `skyGliders`, `cobaltRain`,
///   `sapphireCosmos`)
/// - 4 distinct colorful water worlds (`sakuraTwilight`, `emeraldFireflies`,
///   `amberLanterns`, `royalAmethyst`)
enum CourseWorldTheme {
  ocean,

  // Blue water worlds (no fishes)
  glacialAurora,
  skyGliders,
  cobaltRain,
  sapphireCosmos,

  // Colorful water worlds (no fishes)
  sakuraTwilight,
  emeraldFireflies,
  amberLanterns,
  royalAmethyst,
}

class CourseWorldPalette {
  const CourseWorldPalette({
    required this.scaffoldBg,
    required this.gradientColors,
    required this.accent,
    required this.accentSecondary,
    required this.shadowTint,
  });

  final Color scaffoldBg;
  final List<Color> gradientColors;
  final Color accent;
  final Color accentSecondary;
  final Color shadowTint;

  static CourseWorldPalette of(CourseWorldTheme theme, double progress) {
    return switch (theme) {
      CourseWorldTheme.ocean => CourseWorldPalette(
          scaffoldBg: const Color(0xFF0E68B0),
          gradientColors: [
            Color.lerp(
              const Color(0xFF56C6F8),
              const Color(0xFF38BDF8),
              0.35 + progress * 0.25,
            )!,
            const Color(0xFF2FA8EA),
            const Color(0xFF1988D1),
            const Color(0xFF0E68B0),
          ],
          accent: const Color(0xFF7CE8FF),
          accentSecondary: const Color(0xFF38BDF8),
          shadowTint: const Color(0xFF094B82),
        ),
      CourseWorldTheme.glacialAurora => const CourseWorldPalette(
          scaffoldBg: Color(0xFF031936),
          gradientColors: [
            Color(0xFF0A2E52),
            Color(0xFF0F4C81),
            Color(0xFF0B3B6E),
            Color(0xFF031936),
          ],
          accent: Color(0xFF67E8F9),
          accentSecondary: Color(0xFF2DD4BF),
          shadowTint: Color(0xFF021126),
        ),
      CourseWorldTheme.skyGliders => const CourseWorldPalette(
          scaffoldBg: Color(0xFF14357A),
          gradientColors: [
            Color(0xFF4A90D9),
            Color(0xFF6BB5F0),
            Color(0xFF2A73C5),
            Color(0xFF12306E),
          ],
          accent: Color(0xFFBAE6FD),
          accentSecondary: Color(0xFF38BDF8),
          shadowTint: Color(0xFF0D214F),
        ),
      CourseWorldTheme.cobaltRain => const CourseWorldPalette(
          scaffoldBg: Color(0xFF09122E),
          gradientColors: [
            Color(0xFF254578),
            Color(0xFF1C3A6E),
            Color(0xFF152C59),
            Color(0xFF081026),
          ],
          accent: Color(0xFF93C5FD),
          accentSecondary: Color(0xFF38BDF8),
          shadowTint: Color(0xFF050A1B),
        ),
      CourseWorldTheme.sapphireCosmos => const CourseWorldPalette(
          scaffoldBg: Color(0xFF050A21),
          gradientColors: [
            Color(0xFF0B153D),
            Color(0xFF14286E),
            Color(0xFF0F1E54),
            Color(0xFF04081A),
          ],
          accent: Color(0xFF7DD3FC),
          accentSecondary: Color(0xFFA5B4FC),
          shadowTint: Color(0xFF030614),
        ),
      CourseWorldTheme.sakuraTwilight => const CourseWorldPalette(
          scaffoldBg: Color(0xFF3B061E),
          gradientColors: [
            Color(0xFF5D2152),
            Color(0xFF9E3668),
            Color(0xFF7A1D49),
            Color(0xFF330618),
          ],
          accent: Color(0xFFFBCFE8),
          accentSecondary: Color(0xFFF9A8D4),
          shadowTint: Color(0xFF260311),
        ),
      CourseWorldTheme.emeraldFireflies => const CourseWorldPalette(
          scaffoldBg: Color(0xFF02261E),
          gradientColors: [
            Color(0xFF0A4D41),
            Color(0xFF0E6856),
            Color(0xFF074C3F),
            Color(0xFF022119),
          ],
          accent: Color(0xFFA7F3D0),
          accentSecondary: Color(0xFFFDE047),
          shadowTint: Color(0xFF011711),
        ),
      CourseWorldTheme.amberLanterns => const CourseWorldPalette(
          scaffoldBg: Color(0xFF431308),
          gradientColors: [
            Color(0xFF4A2545),
            Color(0xFFB5492B),
            Color(0xFF8C2D19),
            Color(0xFF3B1007),
          ],
          accent: Color(0xFFFDE68A),
          accentSecondary: Color(0xFFFDBA74),
          shadowTint: Color(0xFF2B0A04),
        ),
      CourseWorldTheme.royalAmethyst => const CourseWorldPalette(
          scaffoldBg: Color(0xFF1B093D),
          gradientColors: [
            Color(0xFF2D1259),
            Color(0xFF4C1D95),
            Color(0xFF3B1373),
            Color(0xFF160733),
          ],
          accent: Color(0xFFE9D5FF),
          accentSecondary: Color(0xFFC084FC),
          shadowTint: Color(0xFF110529),
        ),
    };
  }
}

/// Always assigns the interactive Ocean fishes world for every course.
class CourseWorldSelector {
  CourseWorldSelector._();

  static CourseWorldTheme worldForCourse(
    String courseId, {
    bool? isFirst,
    math.Random? random,
  }) =>
      CourseWorldTheme.ocean;

  static void resetForTest() {}
}

class CourseWorldParticle {
  CourseWorldParticle({
    required this.xFrac,
    required this.yFrac,
    required this.scale,
    required this.speed,
    required this.phase,
    required this.variant,
  });

  double xFrac;
  double yFrac;
  final double scale;
  final double speed;
  double phase;
  final int variant;
  double boostTimer = 0.0;
}

class CourseTapRipple {
  CourseTapRipple({
    required this.center,
    required this.progress,
    this.strength = 1.0,
  });

  final Offset center;
  double progress;
  final double strength;
}

/// Shared simulation state & cached shaders rendered directly via
/// [ValueListenable] repaint without rebuilding widget subtrees.
class CourseWorldController {
  CourseWorldController({required this.world});

  final CourseWorldTheme world;
  double time = 0.0;
  double meteorBoost = 0.0;
  Size lastSize = Size.zero;
  Shader? cachedBgShader;
  CourseWorldTheme? cachedShaderTheme;
  Size cachedShaderSize = Size.zero;

  final List<CourseWorldParticle> particles = [];
  final List<CourseTapRipple> ripples = [];
  final ValueNotifier<int> repaintTick = ValueNotifier<int>(0);

  void dispose() {
    repaintTick.dispose();
  }
}

/// Atmospheric, physically grounded water-world CustomPainter driven cleanly
/// by [CourseWorldController.repaintTick] (zero subtree rebuilds per frame).
class CourseWorldScenePainter extends CustomPainter {
  CourseWorldScenePainter({
    required this.controller,
    required this.palette,
  }) : super(repaint: controller.repaintTick);

  final CourseWorldController controller;
  final CourseWorldPalette palette;

  // Pooled Paint instances for zero per-frame allocations.
  final Paint _fillPaint = Paint()..isAntiAlias = true;
  final Paint _softGlowPaint = Paint()
    ..isAntiAlias = true
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
  final Paint _subtleBlurPaint = Paint()
    ..isAntiAlias = true
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
  final Paint _strokePaint = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  final Path _tmpPathA = Path();
  final Path _tmpPathB = Path();

  double get _t => controller.time;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (controller.cachedBgShader == null ||
        controller.cachedShaderSize != size ||
        controller.cachedShaderTheme != controller.world) {
      controller.cachedBgShader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.36, 0.64, 1.0],
        colors: palette.gradientColors,
      ).createShader(rect);
      controller.cachedShaderSize = size;
      controller.cachedShaderTheme = controller.world;
    }

    _fillPaint
      ..shader = controller.cachedBgShader
      ..color = Colors.white;
    canvas.drawRect(rect, _fillPaint);
    _fillPaint.shader = null;

    switch (controller.world) {
      case CourseWorldTheme.ocean:
        break;
      case CourseWorldTheme.glacialAurora:
        _paintGlacialAurora(canvas, size);
        break;
      case CourseWorldTheme.skyGliders:
        _paintSkyGliders(canvas, size);
        break;
      case CourseWorldTheme.cobaltRain:
        _paintCobaltRain(canvas, size);
        break;
      case CourseWorldTheme.sapphireCosmos:
        _paintSapphireCosmos(canvas, size);
        break;
      case CourseWorldTheme.sakuraTwilight:
        _paintSakuraTwilight(canvas, size);
        break;
      case CourseWorldTheme.emeraldFireflies:
        _paintEmeraldFireflies(canvas, size);
        break;
      case CourseWorldTheme.amberLanterns:
        _paintAmberLanterns(canvas, size);
        break;
      case CourseWorldTheme.royalAmethyst:
        _paintRoyalAmethyst(canvas, size);
        break;
    }

    _paintInteractiveRipples(canvas);
  }

  /// Natural 3-octave wave height + slope + damped localized tap-ripple wave.
  ({double y, double slope}) _sampleWave(
    double x,
    Size size,
    double surfaceYFrac,
    double amp,
    double speedMult,
  ) {
    final baseY = size.height * surfaceYFrac;
    final k1 = 1.0 / 54.0;
    final k2 = 1.0 / 112.0;
    final k3 = 1.0 / 26.0;
    final w1 = _t * 1.40 * speedMult;
    final w2 = -_t * 0.78 * speedMult;
    final w3 = _t * 2.15 * speedMult;

    var y = baseY +
        math.sin(x * k1 + w1) * amp +
        math.cos(x * k2 + w2) * (amp * 0.45) +
        math.sin(x * k3 + w3) * (amp * 0.16);
    var dydx = k1 * math.cos(x * k1 + w1) * amp -
        k2 * math.sin(x * k2 + w2) * (amp * 0.45) +
        k3 * math.cos(x * k3 + w3) * (amp * 0.16);

    for (final r in controller.ripples) {
      if ((r.center.dy - baseY).abs() < 130.0) {
        final ringRadius = 12.0 + r.progress * 78.0;
        final dx = x - r.center.dx;
        final dist = dx.abs();
        if (dist < ringRadius + 28.0) {
          final env = (1.0 - r.progress) *
              math.exp(-((dist - ringRadius).abs() * 0.042));
          final disp =
              math.sin((dist - ringRadius) * 0.22) * 5.2 * env * r.strength;
          y += disp;
          dydx += (dx >= 0 ? 1 : -1) *
              math.cos((dist - ringRadius) * 0.22) *
              0.22 *
              env;
        }
      }
    }

    return (y: y, slope: math.atan(dydx).clamp(-0.26, 0.26));
  }

  /// Renders atmospheric mist smoothing the sky-to-water transition, multi-depth
  /// water body, subsurface scattering ribbon, optical shimmer column, and
  /// 3D specular underwater bubbles.
  void _paintRealisticWater(
    Canvas canvas,
    Size size, {
    required double surfaceYFrac,
    required Color mistColor,
    required Color farColor,
    required Color topColor,
    required Color deepColor,
    required Color gleamColor,
    double amp = 6.5,
    double speedMult = 1.0,
    double? specularX,
    Color? specularColor,
  }) {
    final baseY = size.height * surfaceYFrac;

    // 1. Soft atmospheric horizon mist glow blending sky seamlessly into water
    _fillPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        mistColor.withValues(alpha: 0.0),
        mistColor.withValues(alpha: 0.26),
        mistColor.withValues(alpha: 0.0),
      ],
    ).createShader(Rect.fromLTWH(0, baseY - 58, size.width, 84));
    canvas.drawRect(Rect.fromLTWH(0, baseY - 58, size.width, 84), _fillPaint);
    _fillPaint.shader = null;

    // 2. Distant rolling horizon swell softened with mist
    _tmpPathA.reset();
    _tmpPathA.moveTo(0, size.height);
    for (double x = 0; x <= size.width + 16; x += 16) {
      final cx = math.min(x, size.width);
      final y = (baseY - 9) +
          math.sin((cx / 76.0) - _t * 0.85 * speedMult + 1.1) * (amp * 0.55) +
          math.cos((cx / 42.0) + _t * 0.55 * speedMult) * (amp * 0.25);
      _tmpPathA.lineTo(cx, y);
    }
    _tmpPathA
      ..lineTo(size.width, size.height)
      ..close();
    _fillPaint.color = farColor.withValues(alpha: 0.42);
    canvas.drawPath(_tmpPathA, _fillPaint);

    // 3. Main water volume with organic 3-octave wave crest
    _tmpPathA.reset();
    _tmpPathB.reset();
    _tmpPathA.moveTo(0, size.height);
    var first = true;
    for (double x = 0; x <= size.width + 14; x += 14) {
      final cx = math.min(x, size.width);
      final w = _sampleWave(cx, size, surfaceYFrac, amp, speedMult);
      _tmpPathA.lineTo(cx, w.y);
      if (first) {
        _tmpPathB.moveTo(cx, w.y);
        first = false;
      } else {
        _tmpPathB.lineTo(cx, w.y);
      }
    }
    _tmpPathA
      ..lineTo(size.width, size.height)
      ..close();

    _fillPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        topColor.withValues(alpha: 0.86),
        Color.lerp(topColor, deepColor, 0.50)!.withValues(alpha: 0.94),
        deepColor.withValues(alpha: 0.99),
      ],
      stops: const [0.0, 0.38, 1.0],
    ).createShader(
      Rect.fromLTWH(0, baseY - amp - 10, size.width, size.height - baseY + amp + 10),
    );
    canvas.drawPath(_tmpPathA, _fillPaint);
    _fillPaint.shader = null;

    // 4. Feathered subsurface light scattering glow just below surface crest
    _subtleBlurPaint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9.0
      ..color = gleamColor.withValues(alpha: 0.22);
    canvas.drawPath(_tmpPathB, _subtleBlurPaint);

    // Thin natural meniscus reflection edge (avoids heavy cartoon line)
    _strokePaint
      ..color = Colors.white.withValues(alpha: 0.42)
      ..strokeWidth = 1.25;
    canvas.drawPath(_tmpPathB, _strokePaint);

    // 5. Specular glitter reflection path from primary light source (moon, sun, lantern)
    if (specularX != null) {
      final refCol = specularColor ?? gleamColor;
      for (var row = 0; row < 12; row++) {
        final depthFrac = row / 11.0;
        final ry = baseY + 8.0 + depthFrac * (size.height - baseY - 22.0);
        if (ry >= size.height - 8) break;
        final spread = 14.0 + depthFrac * 34.0;
        final rx = specularX +
            math.sin(_t * (2.6 + row * 0.12) + row * 1.3) * (6.0 + depthFrac * 8.0);
        final rw = (18.0 + math.sin(_t * 3.4 + row) * 8.0) * (1.0 - depthFrac * 0.35);
        final alpha = (0.34 - depthFrac * 0.26).clamp(0.03, 0.36);

        _subtleBlurPaint
          ..style = PaintingStyle.fill
          ..color = refCol.withValues(alpha: alpha * 0.65);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(rx, ry), width: spread, height: 6.0),
          _subtleBlurPaint,
        );

        _fillPaint.color = Colors.white.withValues(alpha: alpha);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(rx, ry), width: rw, height: 2.2),
            const Radius.circular(1.1),
          ),
          _fillPaint,
        );
      }
    }

    // 6. Subtle broken ambient surface wave glints across depth
    for (var i = 0; i < 8; i++) {
      final df = (i + 0.5) / 8.0;
      final gy = baseY + 14.0 + df * (size.height - baseY - 26.0);
      final gx = size.width * ((0.12 + ((i * 0.29) % 0.76))) +
          math.sin(_t * 1.2 + i * 1.4) * 14.0;
      final gw = (22.0 + (i % 3) * 14.0) * (1.0 - df * 0.3);
      _strokePaint
        ..color = gleamColor.withValues(alpha: (0.16 - df * 0.11).clamp(0.02, 0.16))
        ..strokeWidth = 1.2;
      canvas.drawLine(
        Offset(gx - gw * 0.5, gy),
        Offset(gx + gw * 0.5, gy),
        _strokePaint,
      );
    }

    // 7. 3D spherical translucent bubbles rising cleanly with specular crescent
    for (var i = 0; i < 9; i++) {
      final cycle = (_t * (0.08 + (i % 4) * 0.025) + i * 0.19) % 1.0;
      final bx = size.width * (0.08 + ((i * 23) % 85) / 100.0) +
          math.sin(_t * 2.1 + i) * 5.0;
      final by = size.height - cycle * (size.height - baseY - 10);
      final br = 2.4 + (i % 3) * 1.5;
      final fade = (1.0 - cycle * 0.55).clamp(0.0, 1.0);
      _paintGlossyBubble(canvas, Offset(bx, by), br, gleamColor, fade * 0.75);
    }
  }

  void _paintGlossyBubble(
    Canvas canvas,
    Offset center,
    double radius,
    Color tint,
    double alpha,
  ) {
    _fillPaint.color = tint.withValues(alpha: 0.14 * alpha);
    canvas.drawCircle(center, radius, _fillPaint);
    _strokePaint
      ..color = Colors.white.withValues(alpha: 0.44 * alpha)
      ..strokeWidth = 0.9;
    canvas.drawCircle(center, radius, _strokePaint);
    _fillPaint.color = Colors.white.withValues(alpha: 0.72 * alpha);
    canvas.drawCircle(
      center + Offset(-radius * 0.34, -radius * 0.34),
      math.max(0.8, radius * 0.25),
      _fillPaint,
    );
  }

  void _paintSoftMountainLayer(
    Canvas canvas,
    Size size,
    double baseY,
    List<Offset> anchors,
    Color topColor,
    Color baseColor,
  ) {
    _tmpPathA
      ..reset()
      ..moveTo(0, baseY + 14);
    for (final pt in anchors) {
      _tmpPathA.lineTo(pt.dx * size.width, baseY - pt.dy);
    }
    _tmpPathA
      ..lineTo(size.width, baseY + 14)
      ..close();
    _fillPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [topColor, baseColor],
    ).createShader(Rect.fromLTWH(0, baseY - 130, size.width, 145));
    canvas.drawPath(_tmpPathA, _fillPaint);
    _fillPaint.shader = null;
  }

  void _paintGlacialAurora(Canvas canvas, Size size) {
    // Faint crisp background stars behind Aurora
    for (var i = 0; i < 16; i++) {
      final sx = size.width * ((i * 0.37 + 0.11) % 0.96 + 0.02);
      final sy = size.height * ((i * 0.19 + 0.05) % 0.44 + 0.04);
      final tw = 0.35 + 0.65 * math.sin(_t * 1.9 + i).abs();
      _fillPaint.color = Colors.white.withValues(alpha: 0.55 * tw);
      canvas.drawCircle(Offset(sx, sy), i % 3 == 0 ? 1.4 : 0.9, _fillPaint);
    }

    // Soft glowing Aurora Borealis curtains with vertical luminous falloff
    for (var band = 0; band < 3; band++) {
      _tmpPathA.reset();
      final baseY = size.height * (0.20 + band * 0.075);
      _tmpPathA.moveTo(0, baseY + 26);
      for (double x = 0; x <= size.width + 18; x += 18) {
        final cx = math.min(x, size.width);
        final y = baseY +
            math.sin(cx * 0.011 + _t * (0.55 + band * 0.18) + band) * 18.0 +
            math.cos(cx * 0.007 - _t * 0.38) * 10.0;
        _tmpPathA.lineTo(cx, y);
      }
      for (double x = size.width; x >= 0; x -= 18) {
        final cx = math.max(0.0, x);
        final topEdge = baseY -
            56.0 +
            math.sin(cx * 0.014 + _t * (0.45 + band * 0.15) + band) * 14.0;
        _tmpPathA.lineTo(cx, topEdge);
      }
      _tmpPathA.close();

      final bandColor = [
        const Color(0xFF2DD4BF),
        const Color(0xFF38BDF8),
        const Color(0xFF818CF8),
      ][band];
      _softGlowPaint.color = bandColor.withValues(alpha: 0.24 - band * 0.04);
      canvas.drawPath(_tmpPathA, _softGlowPaint);
    }

    const waterFrac = 0.65;
    final wy = size.height * waterFrac;

    // Distant hazy blue mountain layer
    _paintSoftMountainLayer(
      canvas,
      size,
      wy,
      const [
        Offset(0, 32),
        Offset(0.18, 68),
        Offset(0.36, 38),
        Offset(0.55, 84),
        Offset(0.78, 44),
        Offset(1.0, 60),
      ],
      const Color(0xFF38BDF8).withValues(alpha: 0.18),
      const Color(0xFF0A3D6B).withValues(alpha: 0.08),
    );

    // Foreground lit glacial peaks with snow gradient
    void drawShadedBerg(double cx, double w, double h) {
      _tmpPathA
        ..reset()
        ..moveTo(cx - w * 0.5, wy + 8)
        ..lineTo(cx - w * 0.08, wy - h)
        ..lineTo(cx + w * 0.06, wy - h * 0.58)
        ..lineTo(cx + w * 0.02, wy + 8)
        ..close();
      _fillPaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFF0F9FF).withValues(alpha: 0.42),
          const Color(0xFF7DD3FC).withValues(alpha: 0.16),
        ],
      ).createShader(Rect.fromLTWH(cx - w * 0.5, wy - h, w * 0.6, h + 10));
      canvas.drawPath(_tmpPathA, _fillPaint);
      _fillPaint.shader = null;

      _tmpPathA
        ..reset()
        ..moveTo(cx, wy + 8)
        ..lineTo(cx - w * 0.08, wy - h)
        ..lineTo(cx + w * 0.5, wy + 8)
        ..close();
      _fillPaint.color = const Color(0xFF0B3B6E).withValues(alpha: 0.36);
      canvas.drawPath(_tmpPathA, _fillPaint);

      // Subtle blurred underwater reflection below waterline
      _softGlowPaint.color = const Color(0xFF67E8F9).withValues(alpha: 0.12);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, wy + 22), width: w * 0.72, height: 22),
        _softGlowPaint,
      );
    }

    drawShadedBerg(size.width * 0.21, 134, 88);
    drawShadedBerg(size.width * 0.74, 162, 108);

    // Arctic icy ocean basin with aurora specular reflection column
    _paintRealisticWater(
      canvas,
      size,
      surfaceYFrac: waterFrac,
      mistColor: const Color(0xFF67E8F9),
      farColor: const Color(0xFF074985),
      topColor: const Color(0xFF0E7490),
      deepColor: const Color(0xFF02162E),
      gleamColor: const Color(0xFF67E8F9),
      amp: 6.5,
      specularX: size.width * 0.48,
      specularColor: const Color(0xFF2DD4BF),
    );

    // Buoyant bevelled ice floes rocking naturally with wave slope
    for (var i = 0; i < 3; i++) {
      final ix = size.width * (0.18 + i * 0.31) + math.sin(_t * 0.4 + i) * 6.0;
      final wave = _sampleWave(ix, size, waterFrac, 6.5, 1.0);
      final w = 50.0 - i * 6.0;
      canvas.save();
      canvas.translate(ix, wave.y + 3);
      canvas.rotate(wave.slope * 0.85);
      // Submerged translucent ice keel
      _fillPaint.color = const Color(0xFF38BDF8).withValues(alpha: 0.32);
      canvas.drawPath(
        Path()
          ..moveTo(-w * 0.46, 2)
          ..lineTo(w * 0.46, 2)
          ..lineTo(w * 0.32, 9)
          ..lineTo(-w * 0.34, 8)
          ..close(),
        _fillPaint,
      );
      // Crisp lit snow top bevel
      _fillPaint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.88),
          const Color(0xFFBAE6FD).withValues(alpha: 0.72),
        ],
      ).createShader(Rect.fromCenter(center: Offset.zero, width: w, height: 7));
      canvas.drawPath(
        Path()
          ..moveTo(-w * 0.48, 2)
          ..lineTo(-w * 0.36, -3)
          ..lineTo(w * 0.34, -3)
          ..lineTo(w * 0.48, 2)
          ..close(),
        _fillPaint,
      );
      _fillPaint.shader = null;
      canvas.restore();
    }

    // Soft bokeh snow & fine ice crystals
    for (final p in controller.particles) {
      final pos = Offset(p.xFrac * size.width, p.yFrac * size.height);
      final r = 3.2 * p.scale * (p.boostTimer > 0 ? 1.45 : 1.0);
      if (p.variant % 4 == 0) {
        _subtleBlurPaint
          ..style = PaintingStyle.fill
          ..color = Colors.white.withValues(alpha: 0.45);
        canvas.drawCircle(pos, r * 1.2, _subtleBlurPaint);
      } else {
        _fillPaint.color = Colors.white.withValues(alpha: 0.62);
        canvas.drawCircle(pos, r * 0.55, _fillPaint);
      }
    }
  }

  void _paintSkyGliders(Canvas canvas, Size size) {
    // 1. Warm backlit atmospheric sun glow near horizon
    final sunPos = Offset(size.width * 0.78, size.height * 0.46);
    _softGlowPaint.color = const Color(0xFFFEF08A).withValues(alpha: 0.22);
    canvas.drawCircle(sunPos, 68, _softGlowPaint);

    // 2. Soft blurred multi-puff cumulus clouds (organic sunlit tops + cool bases)
    for (var i = 0; i < 4; i++) {
      final cx =
          ((i * 0.28 + _t * (0.011 + i * 0.003)) % 1.34 - 0.17) * size.width;
      final cy = size.height * (0.16 + (i % 3) * 0.12);
      final sc = 0.90 + (i % 2) * 0.26;
      _softGlowPaint.color = Colors.white.withValues(alpha: 0.26);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy + 4 * sc), width: 92 * sc, height: 34 * sc),
        _softGlowPaint,
      );
      _subtleBlurPaint
        ..style = PaintingStyle.fill
        ..color = Colors.white.withValues(alpha: 0.36);
      canvas.drawCircle(Offset(cx - 16 * sc, cy + 2 * sc), 18 * sc, _subtleBlurPaint);
      canvas.drawCircle(Offset(cx + 6 * sc, cy - 4 * sc), 23 * sc, _subtleBlurPaint);
      canvas.drawCircle(Offset(cx + 26 * sc, cy + 4 * sc), 15 * sc, _subtleBlurPaint);
    }

    // 3. Far hazy island horizon silhouette
    const waterFrac = 0.62;
    final wy = size.height * waterFrac;
    _paintSoftMountainLayer(
      canvas,
      size,
      wy,
      const [
        Offset(0, 8),
        Offset(0.14, 24),
        Offset(0.32, 10),
        Offset(0.68, 6),
        Offset(0.84, 28),
        Offset(1.0, 12),
      ],
      const Color(0xFF93C5FD).withValues(alpha: 0.26),
      const Color(0xFF3B82F6).withValues(alpha: 0.10),
    );

    // 4. Shimmering sunlit sea with golden-cyan sun glitter path
    _paintRealisticWater(
      canvas,
      size,
      surfaceYFrac: waterFrac,
      mistColor: const Color(0xFFBAE6FD),
      farColor: const Color(0xFF0369A1),
      topColor: const Color(0xFF0284C7),
      deepColor: const Color(0xFF0C2461),
      gleamColor: const Color(0xFFBAE6FD),
      amp: 7.5,
      speedMult: 1.1,
      specularX: sunPos.dx,
      specularColor: const Color(0xFFFEF08A),
    );

    // 5. Shaded yachts/sailboats pitching smoothly on the sea + blurred hull reflection
    for (var i = 0; i < 2; i++) {
      final bx =
          ((i * 0.48 + _t * (0.022 + i * 0.007)) % 1.24 - 0.12) * size.width;
      final wave = _sampleWave(bx, size, waterFrac, 7.5, 1.1);

      canvas.save();
      canvas.translate(bx, wave.y - 1);
      canvas.rotate(wave.slope * 1.05);

      _subtleBlurPaint
        ..style = PaintingStyle.fill
        ..color = Colors.white.withValues(alpha: 0.16);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 10), width: 34, height: 7),
        _subtleBlurPaint,
      );

      // Curved yacht hull
      _tmpPathA
        ..reset()
        ..moveTo(-20, 0)
        ..lineTo(20, -1)
        ..quadraticBezierTo(15, 7, 10, 7)
        ..lineTo(-13, 7)
        ..close();
      _fillPaint.color = const Color(0xFFF8FAFC).withValues(alpha: 0.90);
      canvas.drawPath(_tmpPathA, _fillPaint);

      // Curved wind-filled mainsail & jib
      _tmpPathA
        ..reset()
        ..moveTo(-1, -18)
        ..quadraticBezierTo(-10, -8, -10, -1)
        ..lineTo(-1, -1)
        ..close();
      _fillPaint.color = Colors.white.withValues(alpha: 0.92);
      canvas.drawPath(_tmpPathA, _fillPaint);

      _tmpPathA
        ..reset()
        ..moveTo(1, -15)
        ..quadraticBezierTo(9, -7, 11, -1)
        ..lineTo(1, -1)
        ..close();
      _fillPaint.color = const Color(0xFFE0F2FE).withValues(alpha: 0.85);
      canvas.drawPath(_tmpPathA, _fillPaint);
      canvas.restore();
    }

    // 6. Sleek soaring silhouettes / gliders with faint atmospheric contrail ribbons
    for (final p in controller.particles) {
      if (p.variant >= 3) {
        _fillPaint.color = Colors.white.withValues(alpha: 0.36);
        canvas.drawCircle(
          Offset(p.xFrac * size.width, p.yFrac * size.height * 0.56),
          1.6 * p.scale,
          _fillPaint,
        );
        continue;
      }

      final px = p.xFrac * size.width;
      final py =
          p.yFrac * size.height * 0.54 + math.sin(_t * 2.0 + p.phase) * 14.0;
      final slope = math.cos(_t * 2.0 + p.phase) * 0.18;

      _strokePaint
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.28),
          ],
        ).createShader(Rect.fromLTWH(px - 56, py - 12, 56, 24))
        ..strokeWidth = 1.4;
      canvas.drawLine(
        Offset(px - 54, py - math.sin(_t * 2.0 + p.phase - 0.5) * 4),
        Offset(px - 6, py),
        _strokePaint,
      );
      _strokePaint.shader = null;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(slope);
      final s = 12.5 * p.scale;
      _tmpPathA
        ..reset()
        ..moveTo(s, 0)
        ..lineTo(-s * 0.85, -s * 0.52)
        ..lineTo(-s * 0.35, 0)
        ..close();
      _fillPaint.color = Colors.white.withValues(alpha: 0.92);
      canvas.drawPath(_tmpPathA, _fillPaint);

      _tmpPathA
        ..reset()
        ..moveTo(s, 0)
        ..lineTo(-s * 0.35, 0)
        ..lineTo(-s * 0.72, s * 0.42)
        ..close();
      _fillPaint.color = const Color(0xFF93C5FD).withValues(alpha: 0.84);
      canvas.drawPath(_tmpPathA, _fillPaint);
      canvas.restore();
    }
  }

  void _paintCobaltRain(Canvas canvas, Size size) {
    const waterFrac = 0.60;
    final wy = size.height * waterFrac;

    // Atmospheric raincloud haze along the upper sky
    _softGlowPaint.color = const Color(0xFF60A5FA).withValues(alpha: 0.14);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width * 0.5, 48), width: size.width * 1.1, height: 110),
      _softGlowPaint,
    );

    // Two layered misty mountain ridges faded by rain fog
    _paintSoftMountainLayer(
      canvas,
      size,
      wy,
      const [
        Offset(0, 52),
        Offset(0.22, 92),
        Offset(0.45, 58),
        Offset(0.72, 102),
        Offset(1.0, 62),
      ],
      const Color(0xFF60A5FA).withValues(alpha: 0.16),
      const Color(0xFF1E3A8A).withValues(alpha: 0.08),
    );
    _paintSoftMountainLayer(
      canvas,
      size,
      wy,
      const [
        Offset(0, 34),
        Offset(0.28, 66),
        Offset(0.56, 28),
        Offset(0.82, 54),
        Offset(1.0, 36),
      ],
      const Color(0xFF3B82F6).withValues(alpha: 0.24),
      const Color(0xFF0F2354).withValues(alpha: 0.18),
    );

    _paintRealisticWater(
      canvas,
      size,
      surfaceYFrac: waterFrac,
      mistColor: const Color(0xFF93C5FD),
      farColor: const Color(0xFF1E3A8A),
      topColor: const Color(0xFF1D4ED8),
      deepColor: const Color(0xFF060E24),
      gleamColor: const Color(0xFF93C5FD),
      amp: 7.5,
      speedMult: 1.25,
    );

    // Raindrop splash rings & rebounding fine droplets across the lagoon
    for (var i = 0; i < 6; i++) {
      final cycle = (_t * 0.72 + i * 0.19) % 1.0;
      final cx = size.width * (0.10 + ((i * 0.17) % 0.82));
      final cy = wy + 18.0 + ((i * 31) % 130);
      if (cy < size.height - 10) {
        final rx = 6.0 + cycle * 30.0;
        _strokePaint
          ..color = const Color(0xFFBAE6FD).withValues(alpha: (1 - cycle) * 0.45)
          ..strokeWidth = 1.2;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: rx * 0.48),
          _strokePaint,
        );
        if (cycle < 0.26) {
          final up = math.sin((cycle / 0.26) * math.pi) * 9.0;
          _fillPaint.color = Colors.white.withValues(alpha: 0.65 * (1 - cycle * 3));
          canvas.drawCircle(Offset(cx - 3.5, cy - up), 1.3, _fillPaint);
          canvas.drawCircle(Offset(cx + 3.5, cy - up * 0.75), 1.1, _fillPaint);
        }
      }
    }

    // Dual-depth motion-blurred rain streaks
    for (final p in controller.particles) {
      final sx = p.xFrac * size.width;
      final sy = p.yFrac * size.height * 0.90;
      final len = 18.0 + p.scale * 16.0;
      final farRain = p.variant % 2 == 1;
      _strokePaint
        ..strokeWidth = farRain ? 0.9 : 1.5
        ..color = Colors.white.withValues(
          alpha: (sy > wy ? 0.12 : (farRain ? 0.20 : 0.34)),
        );
      canvas.drawLine(
        Offset(sx, sy),
        Offset(sx - len * 0.18, sy + len),
        _strokePaint,
      );
    }
  }

  void _paintSapphireCosmos(Canvas canvas, Size size) {
    // Soft deep nebula cloud washes
    _softGlowPaint.color = const Color(0xFF38BDF8).withValues(alpha: 0.13);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.38, size.height * 0.26),
        width: size.width * 0.85,
        height: 160,
      ),
      _softGlowPaint,
    );
    _softGlowPaint.color = const Color(0xFF818CF8).withValues(alpha: 0.12);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.64, size.height * 0.36),
        width: size.width * 0.72,
        height: 130,
      ),
      _softGlowPaint,
    );

    // Subtle glowing crescent moon with atmospheric halo corona
    final moonPos = Offset(size.width * 0.79, size.height * 0.18);
    _softGlowPaint.color = const Color(0xFF7DD3FC).withValues(alpha: 0.32);
    canvas.drawCircle(moonPos, 32, _softGlowPaint);

    _fillPaint.color = const Color(0xFFF0F9FF).withValues(alpha: 0.92);
    canvas.drawCircle(moonPos, 19, _fillPaint);
    _fillPaint.color = const Color(0xFF10205E);
    canvas.drawCircle(moonPos + const Offset(7, -4), 16.5, _fillPaint);

    // Pinpoint stars & delicate constellation threads
    final pts = controller.particles
        .map((p) => Offset(p.xFrac * size.width, p.yFrac * size.height * 0.59))
        .toList();
    _strokePaint
      ..color = const Color(0xFF7DD3FC).withValues(alpha: 0.18)
      ..strokeWidth = 0.85;
    for (var i = 0; i < pts.length; i++) {
      for (var j = i + 1; j < pts.length; j++) {
        if ((pts[i] - pts[j]).distance < 108.0) {
          canvas.drawLine(pts[i], pts[j], _strokePaint);
        }
      }
    }

    for (var i = 0; i < controller.particles.length; i++) {
      final p = controller.particles[i];
      final pulse = 0.45 +
          0.55 * math.sin(_t * 2.2 + p.phase) +
          (p.boostTimer > 0 ? 0.35 : 0.0);
      final r = 1.6 * p.scale * (0.85 + 0.2 * pulse);
      if (p.variant == 0) {
        _subtleBlurPaint
          ..style = PaintingStyle.fill
          ..color = const Color(0xFF7DD3FC).withValues(alpha: (0.35 * pulse).clamp(0.0, 0.5));
        canvas.drawCircle(pts[i], r * 3.0, _subtleBlurPaint);
      }
      _fillPaint.color = Colors.white.withValues(alpha: (0.88 * pulse).clamp(0.0, 1.0));
      canvas.drawCircle(pts[i], r, _fillPaint);
    }

    // Meteor streak
    final meteorT = (_t * 0.24) % 1.0;
    if (meteorT < 0.24 || controller.meteorBoost > 0) {
      final prog = controller.meteorBoost > 0
          ? (1.0 - controller.meteorBoost).clamp(0.0, 1.0)
          : meteorT / 0.24;
      final head = Offset(
        size.width * (0.12 + prog * 0.74),
        size.height * (0.09 + prog * 0.22),
      );
      final tail = Offset(head.dx - 56, head.dy - 20);
      _strokePaint
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.90 * (1 - prog)),
          ],
        ).createShader(Rect.fromPoints(tail, head))
        ..strokeWidth = 2.0;
      canvas.drawLine(tail, head, _strokePaint);
      _strokePaint.shader = null;
    }

    const waterFrac = 0.64;
    _paintRealisticWater(
      canvas,
      size,
      surfaceYFrac: waterFrac,
      mistColor: const Color(0xFF6366F1),
      farColor: const Color(0xFF1E2978),
      topColor: const Color(0xFF1D4ED8),
      deepColor: const Color(0xFF04081A),
      gleamColor: const Color(0xFF7DD3FC),
      amp: 6.5,
      speedMult: 0.9,
      specularX: moonPos.dx,
      specularColor: const Color(0xFFE0F2FE),
    );
  }

  void _paintSakuraTwilight(Canvas canvas, Size size) {
    const waterFrac = 0.63;
    final wy = size.height * waterFrac;

    // Distant twilight hill horizon
    _paintSoftMountainLayer(
      canvas,
      size,
      wy,
      const [
        Offset(0, 28),
        Offset(0.24, 58),
        Offset(0.54, 24),
        Offset(0.84, 52),
        Offset(1.0, 30),
      ],
      const Color(0xFF9D174D).withValues(alpha: 0.35),
      const Color(0xFF4C0519).withValues(alpha: 0.16),
    );

    // Organic gnarled bough silhouetted with soft blossom bloom halo
    _tmpPathA
      ..reset()
      ..moveTo(0, size.height * 0.54)
      ..quadraticBezierTo(
          size.width * 0.22, size.height * 0.48, size.width * 0.36, size.height * 0.54);
    _strokePaint
      ..color = const Color(0xFF360312).withValues(alpha: 0.58)
      ..strokeWidth = 5.5;
    canvas.drawPath(_tmpPathA, _strokePaint);

    _softGlowPaint.color = const Color(0xFFF9A8D4).withValues(alpha: 0.18);
    canvas.drawCircle(Offset(size.width * 0.24, size.height * 0.50), 28, _softGlowPaint);

    _paintRealisticWater(
      canvas,
      size,
      surfaceYFrac: waterFrac,
      mistColor: const Color(0xFFF9A8D4),
      farColor: const Color(0xFF831843),
      topColor: const Color(0xFF9D174D),
      deepColor: const Color(0xFF2E0412),
      gleamColor: const Color(0xFFFBCFE8),
      amp: 6.5,
      speedMult: 1.05,
      specularX: size.width * 0.65,
      specularColor: const Color(0xFFFBCFE8),
    );

    // Natural curved teardrop petals tumbling in 3D onto the river
    for (final p in controller.particles) {
      final yRaw = p.yFrac * size.height;
      final onWater = yRaw > wy;
      final px = p.xFrac * size.width;
      final wave = _sampleWave(px, size, waterFrac, 6.5, 1.05);
      final pos = Offset(px, onWater ? wave.y + (p.variant * 8.0) + 5.0 : yRaw);

      if (onWater) {
        _strokePaint
          ..color = const Color(0xFFFBCFE8).withValues(alpha: 0.22)
          ..strokeWidth = 0.9;
        canvas.drawOval(
          Rect.fromCenter(center: pos, width: 16, height: 5),
          _strokePaint,
        );
      }

      final flutter = onWater ? 1.0 : (0.38 + 0.62 * math.cos(_t * 3.0 + p.phase).abs());
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(onWater ? wave.slope : _t * 1.1 * p.speed + p.phase);
      canvas.scale(1.0, flutter);

      final s = 4.6 * p.scale;
      _tmpPathA
        ..reset()
        ..moveTo(0, -s)
        ..quadraticBezierTo(s * 0.9, -s * 0.2, 0, s)
        ..quadraticBezierTo(-s * 0.9, -s * 0.2, 0, -s)
        ..close();
      _fillPaint.color = (p.variant.isEven
              ? const Color(0xFFFBCFE8)
              : Colors.white)
          .withValues(alpha: p.variant.isEven ? 0.84 : 0.72);
      canvas.drawPath(_tmpPathA, _fillPaint);
      canvas.restore();
    }
  }

  void _paintEmeraldFireflies(Canvas canvas, Size size) {
    const waterFrac = 0.63;
    final wy = size.height * waterFrac;

    // Misty distant forest treeline layers
    _paintSoftMountainLayer(
      canvas,
      size,
      wy,
      const [
        Offset(0, 42),
        Offset(0.16, 78),
        Offset(0.34, 48),
        Offset(0.56, 86),
        Offset(0.80, 44),
        Offset(1.0, 72),
      ],
      const Color(0xFF34D399).withValues(alpha: 0.18),
      const Color(0xFF064E3B).withValues(alpha: 0.12),
    );

    for (var i = 0; i < 12; i++) {
      final gx = size.width * (i / 11.0);
      final h = 40.0 + (i % 3) * 18.0;
      final tipX = gx + math.sin(_t * 1.4 + i * 0.6) * 9.0;
      _tmpPathA
        ..reset()
        ..moveTo(gx - 4, wy + 8)
        ..quadraticBezierTo(gx, wy - h * 0.5, tipX, wy - h)
        ..quadraticBezierTo(gx + 4, wy - h * 0.5, gx + 4, wy + 8)
        ..close();
      _fillPaint.color = const Color(0xFF064E3B).withValues(alpha: 0.45);
      canvas.drawPath(_tmpPathA, _fillPaint);
    }

    _paintRealisticWater(
      canvas,
      size,
      surfaceYFrac: waterFrac,
      mistColor: const Color(0xFF6EE7B7),
      farColor: const Color(0xFF065F46),
      topColor: const Color(0xFF047857),
      deepColor: const Color(0xFF011F17),
      gleamColor: const Color(0xFFA7F3D0),
      amp: 6.5,
      specularX: size.width * 0.5,
      specularColor: const Color(0xFFA7F3D0),
    );

    // Heart-notched lily pads pitching gently on the forest stream
    for (var i = 0; i < 4; i++) {
      final lx = size.width * (0.16 + i * 0.23) + math.sin(_t * 0.7 + i) * 5;
      final wave = _sampleWave(lx, size, waterFrac, 6.5, 1.0);
      final ly = wave.y + 8 + (i % 2) * 16;
      canvas.save();
      canvas.translate(lx, ly);
      canvas.rotate(wave.slope * 0.9);
      _fillPaint.color = const Color(0xFF10B981).withValues(alpha: 0.68);
      canvas.drawArc(
        Rect.fromCenter(center: Offset.zero, width: 28, height: 10),
        0.35,
        math.pi * 1.82,
        true,
        _fillPaint,
      );
      if (i.isEven) {
        _fillPaint.color = const Color(0xFFFBCFE8).withValues(alpha: 0.85);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -3), width: 9, height: 6),
          _fillPaint,
        );
      }
      canvas.restore();
    }

    // Soft bloomed bioluminescent fireflies + shimmering reflections below
    for (final p in controller.particles) {
      final fx = (p.xFrac + math.sin(_t * 0.65 * p.speed + p.phase) * 0.05) *
          size.width;
      final fy = (p.yFrac * 0.61 +
              math.cos(_t * 0.85 * p.speed + p.phase * 1.3) * 0.04) *
          size.height;
      final glow = (0.45 +
              0.55 * math.sin(_t * 2.8 + p.phase) +
              (p.boostTimer > 0 ? 0.35 : 0.0))
          .clamp(0.0, 1.0);
      final pos = Offset(fx, fy);
      _subtleBlurPaint
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFFDE047).withValues(alpha: 0.34 * glow);
      canvas.drawCircle(pos, 11.0 * p.scale, _subtleBlurPaint);
      _fillPaint.color = const Color(0xFFFEF9C3).withValues(alpha: 0.94 * glow);
      canvas.drawCircle(pos, 2.1 * p.scale, _fillPaint);

      final refY = wy + (wy - fy) * 0.36;
      if (refY < size.height - 8) {
        _subtleBlurPaint.color =
            const Color(0xFFFDE047).withValues(alpha: 0.16 * glow);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(fx, refY), width: 12, height: 4),
          _subtleBlurPaint,
        );
      }
    }
  }

  void _paintAmberLanterns(Canvas canvas, Size size) {
    const waterFrac = 0.63;
    final wy = size.height * waterFrac;

    // Warm horizon twilight glow
    _softGlowPaint.color = const Color(0xFFFB923C).withValues(alpha: 0.25);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width * 0.5, wy - 20), width: size.width * 0.95, height: 110),
      _softGlowPaint,
    );

    _paintSoftMountainLayer(
      canvas,
      size,
      wy,
      const [
        Offset(0, 38),
        Offset(0.28, 72),
        Offset(0.62, 30),
        Offset(0.86, 56),
        Offset(1.0, 42),
      ],
      const Color(0xFF7C2D12).withValues(alpha: 0.48),
      const Color(0xFF431105).withValues(alpha: 0.28),
    );

    _paintRealisticWater(
      canvas,
      size,
      surfaceYFrac: waterFrac,
      mistColor: const Color(0xFFFDBA74),
      farColor: const Color(0xFF9A3412),
      topColor: const Color(0xFFC2410C),
      deepColor: const Color(0xFF3B1007),
      gleamColor: const Color(0xFFFDE68A),
      amp: 7.5,
      specularX: size.width * 0.5,
      specularColor: const Color(0xFFFDE68A),
    );

    // Floating warm water lanterns rocking along waves
    for (var i = 0; i < 3; i++) {
      final wx = size.width * (0.20 + i * 0.30) + math.sin(_t * 0.55 + i) * 8;
      final wave = _sampleWave(wx, size, waterFrac, 7.5, 1.0);
      canvas.save();
      canvas.translate(wx, wave.y - 3);
      canvas.rotate(wave.slope * 0.9);
      _subtleBlurPaint
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFFDE68A).withValues(alpha: 0.38);
      canvas.drawCircle(Offset.zero, 15, _subtleBlurPaint);
      _fillPaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFFEF9C3).withValues(alpha: 0.95),
          const Color(0xFFF59E0B).withValues(alpha: 0.85),
        ],
      ).createShader(const Rect.fromLTWH(-6.5, -5.5, 13, 11));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6.5, -5.5, 13, 11),
          const Radius.circular(3),
        ),
        _fillPaint,
      );
      _fillPaint.shader = null;
      canvas.restore();
    }

    // Soft glowing ascending sky lanterns with warm radial core
    for (final p in controller.particles) {
      final pos = Offset(p.xFrac * size.width, p.yFrac * size.height * 0.61);
      final flicker = 0.78 + 0.22 * math.sin(_t * 4.2 + p.phase);
      final w = 13.0 * p.scale;
      final h = 18.0 * p.scale;
      _subtleBlurPaint
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFFDE68A).withValues(alpha: 0.28 * flicker);
      canvas.drawCircle(pos, 14.0 * p.scale, _subtleBlurPaint);

      _fillPaint.shader = RadialGradient(
        center: const Alignment(0, 0.35),
        radius: 0.85,
        colors: [
          Colors.white.withValues(alpha: 0.95 * flicker),
          const Color(0xFFFDE047).withValues(alpha: 0.85 * flicker),
          const Color(0xFFEA580C).withValues(alpha: 0.65 * flicker),
        ],
      ).createShader(Rect.fromCenter(center: pos, width: w, height: h));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: pos, width: w, height: h),
          const Radius.circular(5),
        ),
        _fillPaint,
      );
      _fillPaint.shader = null;
    }
  }

  void _paintRoyalAmethyst(Canvas canvas, Size size) {
    const waterFrac = 0.63;

    // Soft cosmic grotto aurora glow
    _softGlowPaint.color = const Color(0xFFC084FC).withValues(alpha: 0.20);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.38),
        width: size.width * 0.85,
        height: 180,
      ),
      _softGlowPaint,
    );

    _paintRealisticWater(
      canvas,
      size,
      surfaceYFrac: waterFrac,
      mistColor: const Color(0xFFC084FC),
      farColor: const Color(0xFF5B21B6),
      topColor: const Color(0xFF6D28D9),
      deepColor: const Color(0xFF13052E),
      gleamColor: const Color(0xFFE9D5FF),
      amp: 7.0,
      speedMult: 0.95,
      specularX: size.width * 0.5,
      specularColor: const Color(0xFFE9D5FF),
    );

    // Floating faceted crystal gems & glowing blurred spheres
    for (final p in controller.particles) {
      final pos = Offset(p.xFrac * size.width, p.yFrac * size.height * 0.62);
      final s = 13.0 * p.scale * (p.boostTimer > 0 ? 1.25 : 1.0);
      if (p.variant % 2 == 0) {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(_t * (p.boostTimer > 0 ? 1.6 : 0.45) + p.phase);
        _subtleBlurPaint
          ..style = PaintingStyle.fill
          ..color = const Color(0xFFC084FC).withValues(alpha: 0.24);
        canvas.drawCircle(Offset.zero, s * 0.95, _subtleBlurPaint);

        _tmpPathA
          ..reset()
          ..moveTo(0, -s)
          ..lineTo(-s * 0.68, 0)
          ..lineTo(0, s)
          ..close();
        _fillPaint.color = const Color(0xFFF3E8FF).withValues(alpha: 0.44);
        canvas.drawPath(_tmpPathA, _fillPaint);

        _tmpPathA
          ..reset()
          ..moveTo(0, -s)
          ..lineTo(s * 0.68, 0)
          ..lineTo(0, s)
          ..close();
        _fillPaint.color = const Color(0xFFA855F7).withValues(alpha: 0.34);
        canvas.drawPath(_tmpPathA, _fillPaint);

        _strokePaint
          ..color = Colors.white.withValues(alpha: 0.52)
          ..strokeWidth = 1.0;
        canvas.drawLine(Offset(0, -s), Offset(0, s), _strokePaint);
        canvas.restore();
      } else {
        _paintGlossyBubble(canvas, pos, s * 0.52, const Color(0xFFE9D5FF), 0.72);
      }
    }
  }

  void _paintInteractiveRipples(Canvas canvas) {
    for (final r in controller.ripples) {
      final radius = 10.0 + r.progress * 74.0;
      final alpha = (1.0 - r.progress).clamp(0.0, 1.0);
      _subtleBlurPaint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..color = palette.accent.withValues(alpha: alpha * 0.32);
      canvas.drawCircle(r.center, radius, _subtleBlurPaint);

      _strokePaint
        ..color = Colors.white.withValues(alpha: alpha * 0.46)
        ..strokeWidth = 1.6;
      canvas.drawCircle(r.center, radius, _strokePaint);

      _strokePaint
        ..color = palette.accent.withValues(alpha: alpha * 0.38)
        ..strokeWidth = 1.2;
      canvas.drawCircle(r.center, radius * 0.60, _strokePaint);

      if (r.progress < 0.34) {
        final arc = math.sin((r.progress / 0.34) * math.pi) * 13.0;
        _fillPaint.color = Colors.white.withValues(alpha: alpha * 0.72);
        canvas.drawCircle(r.center + Offset(-10 * r.progress * 3, -arc), 1.6, _fillPaint);
        canvas.drawCircle(r.center + Offset(10 * r.progress * 3, -arc * 0.8), 1.4, _fillPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CourseWorldScenePainter oldDelegate) =>
      oldDelegate.controller != controller ||
      oldDelegate.palette.accent != palette.accent;
}
