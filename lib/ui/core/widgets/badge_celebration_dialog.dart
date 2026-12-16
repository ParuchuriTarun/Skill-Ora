import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/sound_fx.dart';
import '../../../domain/models/customization.dart';
import '../../features/onboarding/widgets/onboarding_motion.dart';
import 'skill_badge_emblem.dart';

/// Opens a full-screen Duolingo-style Badge Celebration Page showcasing the
/// badge's custom shape and exaggerated, continuously looped 3D squash-and-stretch
/// choreography alongside haptic/vibration and sound effects.
Future<void> showBadgeCelebrationDialog(
  BuildContext context, {
  required SkillBadge badge,
  SplashyConfig? splashyConfig,
  bool isNewUnlock = true,
}) async {
  SoundFx.success();
  if (isNewUnlock) {
    SoundFx.vibrateLong();
  } else {
    HapticFeedback.mediumImpact();
  }

  await Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => BadgeCelebrationPage(
        badge: badge,
        splashyConfig: splashyConfig ?? const SplashyConfig(),
        isNewUnlock: isNewUnlock,
      ),
      transitionsBuilder: (_, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
        child: child,
      ),
    ),
  );
}

class BadgeCelebrationPage extends StatefulWidget {
  const BadgeCelebrationPage({
    super.key,
    required this.badge,
    required this.isNewUnlock,
    this.splashyConfig = const SplashyConfig(),
  });

  final SkillBadge badge;
  final bool isNewUnlock;
  final SplashyConfig splashyConfig;

  @override
  State<BadgeCelebrationPage> createState() => _BadgeCelebrationPageState();
}

class _BadgeCelebrationPageState extends State<BadgeCelebrationPage>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final AnimationController _loopCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  late final AnimationController _tapFlipCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );

  @override
  void dispose() {
    _introCtrl.dispose();
    _loopCtrl.dispose();
    _tapFlipCtrl.dispose();
    super.dispose();
  }

  void _triggerBadgeFlourish() {
    HapticFeedback.mediumImpact();
    SoundFx.tap();
    _tapFlipCtrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final badge = widget.badge;
    final lightBg = Color.lerp(badge.color, Colors.white, 0.88)!;
    final deeperBg = Color.lerp(badge.color, Colors.white, 0.70)!;

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_introCtrl, _loopCtrl, _tapFlipCtrl]),
        builder: (context, _) {
          final intro = Curves.elasticOut.transform(
            _introCtrl.value.clamp(0.0, 1.0),
          );
          final loop = _loopCtrl.value;
          final tapT = _tapFlipCtrl.value;
          final motion = _computeDuolingoMotion(badge.id, intro, loop, tapT);

          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.0018)
            ..rotateX(motion.tiltX)
            ..rotateY(motion.tiltY)
            ..rotateZ(motion.rotation);

          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [lightBg, deeperBg],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _PerBadgeScenePainter(
                      badgeId: badge.id,
                      color: badge.color,
                      intro: _introCtrl.value,
                      loop: loop,
                      tapBurst: tapT,
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                    child: Column(
                      children: [
                        const Spacer(flex: 2),
                        GestureDetector(
                          onTap: _triggerBadgeFlourish,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Transform.translate(
                                offset: motion.offset,
                                child: Transform(
                                  alignment: Alignment.center,
                                  transform: matrix,
                                  child: Transform.scale(
                                    scaleX: motion.scaleX,
                                    scaleY: motion.scaleY,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    alignment: Alignment.center,
                                    children: [
                                      SkillBadgeEmblem(
                                        badge: badge,
                                        size: 184,
                                        unlocked: true,
                                        showShine: true,
                                        shinePhase: loop,
                                      ),
                                      Positioned(
                                        right: -34,
                                        bottom: -14,
                                        child: FloatingSplashy(
                                          height: 82,
                                          mood: SplashyMood.celebrate,
                                          autoWave: true,
                                          config: widget.splashyConfig,
                                        ),
                                      ),
                                    ],
                                  ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Dynamic ground shadow that responds to badge bounce height
                              Transform.scale(
                                scaleX: (1.0 -
                                        ((-motion.offset.dy / 48.0)
                                            .clamp(-0.2, 0.45)))
                                    .clamp(0.55, 1.25),
                                child: Container(
                                  width: 112,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    color: badge.color.withValues(alpha: 0.24),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        Opacity(
                          opacity:
                              (_introCtrl.value * 1.4).clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              (1.0 - _introCtrl.value.clamp(0.0, 1.0)) * 22,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '${badge.title} Badge',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.7,
                                    color: Color(0xFF132642),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  badge.description,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF4D6485),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(flex: 3),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: badge.color,
                              foregroundColor: Colors.white,
                              elevation: 8,
                              shadowColor: badge.color.withValues(alpha: 0.44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              SoundFx.tap();
                              Navigator.of(context).pop();
                            },
                            child: Text(
                              widget.isNewUnlock ? 'Awesome!' : 'Close',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  _BadgeMotion _computeDuolingoMotion(
    String id,
    double intro,
    double loop,
    double tapT,
  ) {
    final twoPi = math.pi * 2;
    final theta = loop * twoPi;

    // Periodic exaggerated Duolingo-style leap + squash-and-stretch landing.
    final leapEnv = math.pow(math.sin(theta * 2).abs(), 1.3).toDouble();
    final squash = math.sin(theta * 4);
    final tapFlip = tapT > 0 && tapT < 1
        ? Curves.easeInOutCubic.transform(tapT) * twoPi
        : 0.0;
    final tapLeap = tapT > 0 && tapT < 1
        ? -math.sin(tapT * math.pi) * 34.0
        : 0.0;

    final baseScale = 0.45 + 0.55 * intro;
    final squashX = baseScale * (1.0 - squash * 0.075);
    final squashY = baseScale * (1.0 + squash * 0.085);

    switch (id) {
      case 'started':
        // Rocket Launch: dramatic thruster recoil bounce + continuous 3D tilt
        return _BadgeMotion(
          offset: Offset(
            math.sin(theta * 4) * 5.0,
            (1 - intro) * 180 - leapEnv * 22.0 + tapLeap,
          ),
          rotation: math.sin(theta * 2) * 0.14,
          tiltX: math.cos(theta) * 0.18,
          tiltY: math.sin(theta) * 0.34 + tapFlip,
          scaleX: squashX,
          scaleY: squashY,
        );
      case 'goals':
        // Bullseye Lock-on: snappy elastic pulse + triumphant trophy rock
        return _BadgeMotion(
          offset: Offset(0, -(1 - intro) * 90 - leapEnv * 18.0 + tapLeap),
          rotation: math.sin(theta * 2) * 0.16,
          tiltX: math.sin(theta * 2) * 0.16,
          tiltY: math.cos(theta) * 0.38 + tapFlip,
          scaleX: baseScale * (1.0 + math.sin(theta * 2).abs() * 0.11),
          scaleY: baseScale * (1.0 + math.sin(theta * 2).abs() * 0.11),
        );
      case 'scholar':
        // Wisdom Vortex: sweeping figure-8 levitation + regal 3D coin rock
        return _BadgeMotion(
          offset: Offset(
            math.sin(theta) * 16.0,
            (1 - intro) * 110 - math.sin(theta * 2).abs() * 20.0 + tapLeap,
          ),
          rotation: math.sin(theta) * 0.15,
          tiltX: math.sin(theta * 2) * 0.18,
          tiltY: math.sin(theta) * 0.42 + tapFlip,
          scaleX: squashX,
          scaleY: squashY,
        );
      case 'focus':
        // Thunderstrike Shield: electric surge bounce + dramatic zing tilt
        return _BadgeMotion(
          offset: Offset(
            math.sin(theta * 6) * 4.5,
            -(1 - intro) * 130 - leapEnv * 20.0 + tapLeap,
          ),
          rotation: math.sin(theta * 3) * 0.14,
          tiltX: math.cos(theta * 2) * 0.20,
          tiltY: math.sin(theta * 2) * 0.36 + tapFlip,
          scaleX: squashX * 1.03,
          scaleY: squashY * 1.03,
        );
      case 'streak':
        // Solar Ember Tornado: energetic spin flourish every loop + roaring hop
        final spinBurst = loop < 0.36
            ? Curves.easeInOutBack.transform(loop / 0.36) * twoPi
            : 0.0;
        return _BadgeMotion(
          offset: Offset(
            math.cos(theta) * 8.0,
            -leapEnv * 26.0 + tapLeap,
          ),
          rotation: math.sin(theta * 2) * 0.12,
          tiltX: math.sin(theta * 2) * 0.15,
          tiltY: spinBurst + math.sin(theta) * 0.22 + tapFlip,
          scaleX: squashX,
          scaleY: squashY,
        );
      case 'walker':
        // Step Champ: playful high victory jumps with squash-and-stretch landing
        final hop = math.sin(theta * 2).abs();
        return _BadgeMotion(
          offset: Offset(
            math.sin(theta) * 14.0,
            -hop * 28.0 + tapLeap,
          ),
          rotation: math.sin(theta) * 0.18,
          tiltX: (0.5 - hop) * 0.26,
          tiltY: math.cos(theta) * 0.34 + tapFlip,
          scaleX: baseScale * (1.0 + (1.0 - hop) * 0.10),
          scaleY: baseScale * (1.0 + hop * 0.12),
        );
      default:
        return _BadgeMotion(
          offset: Offset(0, -leapEnv * 18.0 + tapLeap),
          rotation: math.sin(theta) * 0.12,
          tiltX: math.cos(theta) * 0.12,
          tiltY: math.sin(theta) * 0.32 + tapFlip,
          scaleX: squashX,
          scaleY: squashY,
        );
    }
  }
}

class _BadgeMotion {
  const _BadgeMotion({
    required this.offset,
    required this.rotation,
    required this.tiltX,
    required this.tiltY,
    required this.scaleX,
    required this.scaleY,
  });

  final Offset offset;
  final double rotation;
  final double tiltX;
  final double tiltY;
  final double scaleX;
  final double scaleY;
}

class _PerBadgeScenePainter extends CustomPainter {
  _PerBadgeScenePainter({
    required this.badgeId,
    required this.color,
    required this.intro,
    required this.loop,
    required this.tapBurst,
  });

  final String badgeId;
  final Color color;
  final double intro;
  final double loop;
  final double tapBurst;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.37);
    final maxR = size.longestSide * 0.72;
    final twoPi = math.pi * 2;

    // 1. Rotating Duolingo-style celebratory sunburst rays
    const rayCount = 14;
    final sweep = twoPi / (rayCount * 2);
    final baseRot = loop * twoPi;
    for (var i = 0; i < rayCount; i++) {
      final a = baseRot + i * (sweep * 2);
      final rayColor = (i.isEven ? Colors.white : color).withValues(alpha: 0.16);
      final rayPath = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + math.cos(a) * maxR, center.dy + math.sin(a) * maxR)
        ..lineTo(
          center.dx + math.cos(a + sweep) * maxR,
          center.dy + math.sin(a + sweep) * maxR,
        )
        ..close();
      canvas.drawPath(rayPath, Paint()..color = rayColor);
    }

    // 2. Pulsing radial spotlight glow behind badge
    final glowR = 160.0 + math.sin(loop * twoPi * 2) * 22.0;
    canvas.drawCircle(
      center,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.65),
            color.withValues(alpha: 0.34),
            Colors.transparent,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: glowR)),
    );

    // 3. Continuous expanding celebration shockwaves
    for (var i = 0; i < 3; i++) {
      final p = (loop + i / 3.0) % 1.0;
      final r = 74.0 + p * 165.0;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = (i.isEven ? color : Colors.white)
              .withValues(alpha: (1.0 - p) * 0.36)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5 * (1.0 - p * 0.55),
      );
    }

    if (tapBurst > 0.01 && tapBurst < 0.99) {
      final r = 80.0 + tapBurst * 180.0;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: (1.0 - tapBurst) * 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0 * (1.0 - tapBurst),
      );
    }

    // 4. Continuous Duolingo-style confetti ribbons & 4-point sparkles
    const confettiPalette = [
      Color(0xFFFFD54F),
      Color(0xFF38BDF8),
      Color(0xFFFF7849),
      Color(0xFF34D399),
      Color(0xFFA78BFA),
      Colors.white,
    ];
    for (var i = 0; i < 22; i++) {
      final seed = (i * 0.61803398875) % 1.0;
      final t = (loop + seed) % 1.0;
      final angle = (i * 2.39996) + t * 1.4;
      final radius = 92.0 + t * 185.0;
      final pos = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius * 0.85 - t * 30.0,
      );
      final alpha = math.sin(t * math.pi).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = (i % 4 == 0 ? color : confettiPalette[i % confettiPalette.length])
            .withValues(alpha: 0.78 * alpha);

      if (i % 3 == 0) {
        _drawSparkle(canvas, pos, 7.0 + (i % 3) * 2.5, paint);
      } else {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(t * math.pi * 4 + i);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-7, -3.2, 14, 6.4),
            const Radius.circular(3.2),
          ),
          paint,
        );
        canvas.restore();
      }
    }

    // 5. Per-badge signature looped FX
    switch (badgeId) {
      case 'started':
        for (var i = 0; i < 14; i++) {
          final frac = (loop + i / 14) % 1.0;
          final px = center.dx + math.sin(i * 2.3 + frac * 8) * (20 + frac * 42);
          final py = center.dy + 86 + frac * 190;
          canvas.drawCircle(
            Offset(px, py),
            14 * (1 - frac * 0.65),
            Paint()..color = Colors.white.withValues(alpha: (1 - frac) * 0.7),
          );
        }
        break;

      case 'goals':
        for (var i = 0; i < 3; i++) {
          final p = (loop + i / 3) % 1.0;
          final r = 230 - p * 145;
          canvas.drawCircle(
            center,
            r,
            Paint()
              ..color = color.withValues(alpha: p * 0.42)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.0,
          );
        }
        break;

      case 'scholar':
        for (var i = 0; i < 2; i++) {
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate((i == 0 ? 0.42 : -0.42) + loop * twoPi * 0.25);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: 280, height: 106),
            Paint()
              ..color = color.withValues(alpha: 0.34)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.8,
          );
          canvas.restore();
        }
        for (var i = 0; i < 12; i++) {
          final a = (i * twoPi / 12) + loop * twoPi;
          final pt = Offset(
            center.dx + math.cos(a) * 138.0,
            center.dy + math.sin(a) * 56.0,
          );
          _drawSparkle(
            canvas,
            pt,
            7.5,
            Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.85),
          );
        }
        break;

      case 'focus':
        for (var i = 0; i < 8; i++) {
          final a = (i * math.pi / 4) + loop * twoPi;
          final p1 = Offset(center.dx + math.cos(a) * 102, center.dy + math.sin(a) * 102);
          final pMid = Offset(
            center.dx + math.cos(a + 0.18) * 144,
            center.dy + math.sin(a + 0.18) * 144,
          );
          final p2 = Offset(center.dx + math.cos(a) * 186, center.dy + math.sin(a) * 186);
          final bolt = Path()
            ..moveTo(p1.dx, p1.dy)
            ..lineTo(pMid.dx, pMid.dy)
            ..lineTo(p2.dx, p2.dy);
          canvas.drawPath(
            bolt,
            Paint()
              ..color = color.withValues(alpha: 0.65)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.0
              ..strokeCap = StrokeCap.round,
          );
        }
        break;

      case 'streak':
        for (var i = 0; i < 20; i++) {
          final frac = (loop + i / 20) % 1.0;
          final a = frac * twoPi * 2 + i * 0.7;
          final r = 78 + frac * 125;
          final pt = Offset(
            center.dx + math.cos(a) * r,
            center.dy + math.sin(a) * r * 0.75 - frac * 40,
          );
          canvas.drawCircle(
            pt,
            6.5 * (1 - frac * 0.4),
            Paint()..color = color.withValues(alpha: (1 - frac) * 0.82),
          );
        }
        break;

      case 'walker':
        for (var lane = 0; lane < 3; lane++) {
          final yOff = center.dy + 72 + lane * 18;
          final path = Path()
            ..moveTo(0, yOff + 42)
            ..quadraticBezierTo(
              size.width * 0.5,
              yOff - 58 + math.sin(loop * twoPi + lane) * 10,
              size.width,
              yOff + 42,
            );
          canvas.drawPath(
            path,
            Paint()
              ..color = color.withValues(alpha: 0.28 - lane * 0.06)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6,
          );
        }
        break;
    }
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Paint paint) {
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
  bool shouldRepaint(covariant _PerBadgeScenePainter old) =>
      old.badgeId != badgeId ||
      old.color != color ||
      old.intro != intro ||
      old.loop != loop ||
      old.tapBurst != tapBurst;
}
