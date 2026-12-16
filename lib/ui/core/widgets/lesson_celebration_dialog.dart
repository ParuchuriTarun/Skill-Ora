import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/sound_fx.dart';
import '../../../domain/models/customization.dart';
import '../../features/onboarding/widgets/onboarding_motion.dart';
import 'streak_celebration_page.dart';

int _lessonVictorySeed = 0;

/// Metadata for each of the 30 looped Splashy winning animations in
/// `assets/animations/`.
class SplashyAnimationSpec {
  const SplashyAnimationSpec({
    required this.id,
    required this.assetPath,
    required this.cols,
    required this.rows,
    required this.frameCount,
    required this.loopDurationMs,
    required this.bgTop,
    required this.bgBottom,
    required this.accent,
  });

  final int id;
  final String assetPath;
  final int cols;
  final int rows;
  final int frameCount;
  final int loopDurationMs;
  final Color bgTop;
  final Color bgBottom;
  final Color accent;
}

/// All 30 looped Splashy animations sourced from the `Animations/` folder.
const List<SplashyAnimationSpec> kSplashyCelebrationAnimations = [
  // 1..8: 30-frame looped GIF animations
  SplashyAnimationSpec(
    id: 1,
    assetPath: 'assets/animations/anim_01.webp',
    cols: 5,
    rows: 6,
    frameCount: 30,
    loopDurationMs: 2000,
    bgTop: Color(0xFFFFFBEB),
    bgBottom: Color(0xFFFEF3C7),
    accent: Color(0xFFD97706),
  ),
  SplashyAnimationSpec(
    id: 2,
    assetPath: 'assets/animations/anim_02.webp',
    cols: 5,
    rows: 6,
    frameCount: 30,
    loopDurationMs: 2000,
    bgTop: Color(0xFFE0F2FE),
    bgBottom: Color(0xFFBAE6FD),
    accent: Color(0xFF0284C7),
  ),
  SplashyAnimationSpec(
    id: 3,
    assetPath: 'assets/animations/anim_03.webp',
    cols: 5,
    rows: 6,
    frameCount: 30,
    loopDurationMs: 2000,
    bgTop: Color(0xFFEEF2FF),
    bgBottom: Color(0xFFC7D2FE),
    accent: Color(0xFF4F46E5),
  ),
  SplashyAnimationSpec(
    id: 4,
    assetPath: 'assets/animations/anim_04.webp',
    cols: 5,
    rows: 6,
    frameCount: 30,
    loopDurationMs: 2000,
    bgTop: Color(0xFFFDF2F8),
    bgBottom: Color(0xFFFBCFE8),
    accent: Color(0xFFDB2777),
  ),
  SplashyAnimationSpec(
    id: 5,
    assetPath: 'assets/animations/anim_05.webp',
    cols: 5,
    rows: 6,
    frameCount: 30,
    loopDurationMs: 2000,
    bgTop: Color(0xFFECFDF5),
    bgBottom: Color(0xFFA7F3D0),
    accent: Color(0xFF059669),
  ),
  SplashyAnimationSpec(
    id: 6,
    assetPath: 'assets/animations/anim_06.webp',
    cols: 5,
    rows: 6,
    frameCount: 30,
    loopDurationMs: 2000,
    bgTop: Color(0xFFFFF7ED),
    bgBottom: Color(0xFFFED7AA),
    accent: Color(0xFFEA580C),
  ),
  SplashyAnimationSpec(
    id: 7,
    assetPath: 'assets/animations/anim_07.webp',
    cols: 5,
    rows: 6,
    frameCount: 30,
    loopDurationMs: 2000,
    bgTop: Color(0xFFFFF1F2),
    bgBottom: Color(0xFFFFE4E6),
    accent: Color(0xFFE11D48),
  ),
  SplashyAnimationSpec(
    id: 8,
    assetPath: 'assets/animations/anim_08.webp',
    cols: 5,
    rows: 6,
    frameCount: 30,
    loopDurationMs: 2000,
    bgTop: Color(0xFFECFEFF),
    bgBottom: Color(0xFFA5F3FC),
    accent: Color(0xFF0891B2),
  ),

  // 9..30: Multi-frame looped Splashy sprite-sheet animations
  SplashyAnimationSpec(
    id: 9,
    assetPath: 'assets/animations/anim_09.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1100,
    bgTop: Color(0xFFE0F2FE),
    bgBottom: Color(0xFFDBEAFE),
    accent: Color(0xFF258BE6),
  ),
  SplashyAnimationSpec(
    id: 10,
    assetPath: 'assets/animations/anim_10.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1100,
    bgTop: Color(0xFFFEFCE8),
    bgBottom: Color(0xFFFEF08A),
    accent: Color(0xFFCA8A04),
  ),
  SplashyAnimationSpec(
    id: 11,
    assetPath: 'assets/animations/anim_11.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1100,
    bgTop: Color(0xFFEFF6FF),
    bgBottom: Color(0xFFBFDBFE),
    accent: Color(0xFF2563EB),
  ),
  SplashyAnimationSpec(
    id: 12,
    assetPath: 'assets/animations/anim_12.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1150,
    bgTop: Color(0xFFFDF2F8),
    bgBottom: Color(0xFFFCE7F3),
    accent: Color(0xFFEC4899),
  ),
  SplashyAnimationSpec(
    id: 13,
    assetPath: 'assets/animations/anim_13.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1150,
    bgTop: Color(0xFFF5F3FF),
    bgBottom: Color(0xFFDDD6FE),
    accent: Color(0xFF7C3AED),
  ),
  SplashyAnimationSpec(
    id: 14,
    assetPath: 'assets/animations/anim_14.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1150,
    bgTop: Color(0xFFFFF7ED),
    bgBottom: Color(0xFFFFEDD5),
    accent: Color(0xFFF97316),
  ),
  SplashyAnimationSpec(
    id: 15,
    assetPath: 'assets/animations/anim_15.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1200,
    bgTop: Color(0xFFEEF2FF),
    bgBottom: Color(0xFFE0E7FF),
    accent: Color(0xFF4338CA),
  ),
  SplashyAnimationSpec(
    id: 16,
    assetPath: 'assets/animations/anim_16.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1150,
    bgTop: Color(0xFFFFF1F2),
    bgBottom: Color(0xFFFECDD3),
    accent: Color(0xFFE11D48),
  ),
  SplashyAnimationSpec(
    id: 17,
    assetPath: 'assets/animations/anim_17.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1150,
    bgTop: Color(0xFFECFEFF),
    bgBottom: Color(0xFFCFFAFE),
    accent: Color(0xFF06B6D4),
  ),
  SplashyAnimationSpec(
    id: 18,
    assetPath: 'assets/animations/anim_18.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1100,
    bgTop: Color(0xFFF0FDF4),
    bgBottom: Color(0xFFDCFCE7),
    accent: Color(0xFF16A34A),
  ),
  SplashyAnimationSpec(
    id: 19,
    assetPath: 'assets/animations/anim_19.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1100,
    bgTop: Color(0xFFFAF5FF),
    bgBottom: Color(0xFFF3E8FF),
    accent: Color(0xFF9333EA),
  ),
  SplashyAnimationSpec(
    id: 20,
    assetPath: 'assets/animations/anim_20.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1050,
    bgTop: Color(0xFFE0F2FE),
    bgBottom: Color(0xFFBAE6FD),
    accent: Color(0xFF0284C7),
  ),
  SplashyAnimationSpec(
    id: 21,
    assetPath: 'assets/animations/anim_21.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1200,
    bgTop: Color(0xFFF0FDFA),
    bgBottom: Color(0xFFCCFBF1),
    accent: Color(0xFF0D9488),
  ),
  SplashyAnimationSpec(
    id: 22,
    assetPath: 'assets/animations/anim_22.webp',
    cols: 4,
    rows: 2,
    frameCount: 8,
    loopDurationMs: 1300,
    bgTop: Color(0xFFEFF6FF),
    bgBottom: Color(0xFFDBEAFE),
    accent: Color(0xFF258BE6),
  ),
  SplashyAnimationSpec(
    id: 23,
    assetPath: 'assets/animations/anim_23.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1100,
    bgTop: Color(0xFFECFEFF),
    bgBottom: Color(0xFFE0F2FE),
    accent: Color(0xFF0EA5E9),
  ),
  SplashyAnimationSpec(
    id: 24,
    assetPath: 'assets/animations/anim_24.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1050,
    bgTop: Color(0xFFFFF7ED),
    bgBottom: Color(0xFFFED7AA),
    accent: Color(0xFFEA580C),
  ),
  SplashyAnimationSpec(
    id: 25,
    assetPath: 'assets/animations/anim_25.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1150,
    bgTop: Color(0xFFFEFCE8),
    bgBottom: Color(0xFFFEF3C7),
    accent: Color(0xFFD97706),
  ),
  SplashyAnimationSpec(
    id: 26,
    assetPath: 'assets/animations/anim_26.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1150,
    bgTop: Color(0xFFEEF2FF),
    bgBottom: Color(0xFFC7D2FE),
    accent: Color(0xFF4F46E5),
  ),
  SplashyAnimationSpec(
    id: 27,
    assetPath: 'assets/animations/anim_27.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1050,
    bgTop: Color(0xFFFEFCE8),
    bgBottom: Color(0xFFFEF08A),
    accent: Color(0xFFEAB308),
  ),
  SplashyAnimationSpec(
    id: 28,
    assetPath: 'assets/animations/anim_28.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1150,
    bgTop: Color(0xFFFDF4FF),
    bgBottom: Color(0xFFFAE8FF),
    accent: Color(0xFFC026D3),
  ),
  SplashyAnimationSpec(
    id: 29,
    assetPath: 'assets/animations/anim_29.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1150,
    bgTop: Color(0xFFECFDF5),
    bgBottom: Color(0xFFD1FAE5),
    accent: Color(0xFF10B981),
  ),
  SplashyAnimationSpec(
    id: 30,
    assetPath: 'assets/animations/anim_30.webp',
    cols: 3,
    rows: 2,
    frameCount: 6,
    loopDurationMs: 1100,
    bgTop: Color(0xFFE0F2FE),
    bgBottom: Color(0xFFBAE6FD),
    accent: Color(0xFF258BE6),
  ),
];

/// Opens a full-screen looped Splashy celebration page using the 30 animations
/// from `Animations/`, revealing a Done button after the opening animation.
/// If [isFirstToday] is true, tapping Done flows into the Streak Celebration Page.
Future<void> showLessonCelebrationDialog(
  BuildContext context, {
  required int videoIndex,
  required String videoTitle,
  SplashyConfig splashyConfig = const SplashyConfig(),
  int streakDays = 0,
  bool isFirstToday = false,
  List<bool> last7Days = const [false, false, false, false, false, false, true],
  DateTime? nowOverride,
}) async {
  SoundFx.success();
  HapticFeedback.heavyImpact();

  final variant =
      (videoIndex.abs() + (_lessonVictorySeed++)) % kSplashyCelebrationAnimations.length;

  await Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => LessonCelebrationPage(
        variant: variant,
        splashyConfig: splashyConfig,
      ),
      transitionsBuilder: (_, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
        child: child,
      ),
    ),
  );

  if (isFirstToday && streakDays > 0 && context.mounted) {
    await showStreakCelebrationPage(
      context,
      streakDays: streakDays,
      last7Days: last7Days,
      splashyConfig: splashyConfig,
      nowOverride: nowOverride,
    );
  }
}

class LessonCelebrationPage extends StatefulWidget {
  const LessonCelebrationPage({
    super.key,
    required this.variant,
    this.splashyConfig = const SplashyConfig(),
  });

  final int variant;
  final SplashyConfig splashyConfig;

  @override
  State<LessonCelebrationPage> createState() => _LessonCelebrationPageState();
}

class _LessonCelebrationPageState extends State<LessonCelebrationPage>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final AnimationController _bgCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  )..repeat();

  bool _doneVisible = false;

  @override
  void initState() {
    super.initState();
    _introCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        HapticFeedback.mediumImpact();
        setState(() => _doneVisible = true);
      }
    });
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _bgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = kSplashyCelebrationAnimations[
        widget.variant.abs() % kSplashyCelebrationAnimations.length];
    final isWideAspect = spec.cols == 5;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [spec.bgTop, spec.bgBottom],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _bgCtrl,
                    builder: (context, _) => CustomPaint(
                      isComplex: false,
                      willChange: true,
                      painter: _CelebrationBackgroundFxPainter(
                        progress: _bgCtrl.value,
                        accent: spec.accent,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 20, 12, 28),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final spriteSize = math
                        .min(
                          constraints.maxWidth * 0.96,
                          constraints.maxHeight * 0.56,
                        )
                        .clamp(240.0, 420.0);
                    final useCustomSplashy = widget.splashyConfig.isCustomized;
                    return Column(
                      children: [
                        const Spacer(flex: 2),
                        AnimatedBuilder(
                          animation: Listenable.merge([_introCtrl, _bgCtrl]),
                          builder: (context, child) {
                            final pop =
                                Curves.easeOutBack.transform(_introCtrl.value);
                            final sway = useCustomSplashy
                                ? math.sin(_bgCtrl.value * math.pi * 6) * 0.04
                                : 0.0;
                            final jump = useCustomSplashy
                                ? -math.sin(_bgCtrl.value * math.pi * 6).abs() *
                                    14.0
                                : 0.0;
                            return Transform.translate(
                              offset: Offset(0, jump),
                              child: Transform.rotate(
                                angle: sway,
                                child: Transform.scale(
                                  scale: (0.55 + 0.45 * pop) *
                                      (useCustomSplashy
                                          ? 1.0
                                          : (isWideAspect ? 1.24 : 1.08)),
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: useCustomSplashy
                              ? FloatingSplashy(
                                  height: spriteSize * 0.85,
                                  mood: SplashyMood.celebrate,
                                  autoWave: true,
                                  intensity: 1.0,
                                  config: widget.splashyConfig,
                                )
                              : SplashySpriteAnimation(
                                  spec: spec,
                                  size: spriteSize,
                                ),
                        ),
                        const Spacer(flex: 3),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: AnimatedOpacity(
                            opacity: _doneVisible ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 280),
                            child: AnimatedScale(
                              scale: _doneVisible ? 1.0 : 0.85,
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutBack,
                              child: IgnorePointer(
                                ignoring: !_doneVisible,
                                child: SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: spec.accent,
                                      foregroundColor: Colors.white,
                                      elevation: 8,
                                      shadowColor:
                                          spec.accent.withValues(alpha: 0.42),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      SoundFx.tap();
                                      Navigator.of(context).pop();
                                    },
                                    child: const Text(
                                      'Done',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CelebrationBackgroundFxPainter extends CustomPainter {
  const _CelebrationBackgroundFxPainter({
    required this.progress,
    required this.accent,
  });

  final double progress;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.43);
    final maxRadius =
        math.sqrt(size.width * size.width + size.height * size.height) * 0.72;

    // Soft radial spotlight glow behind Splashy
    final glowRadius = size.width * (0.48 + 0.05 * math.sin(progress * math.pi * 2));
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.55),
          accent.withValues(alpha: 0.18),
          accent.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);

    // Slowly rotating hero sunburst rays
    const rayCount = 12;
    final raySweep = (math.pi * 2) / (rayCount * 2);
    final baseAngle = progress * math.pi * 2;
    for (var i = 0; i < rayCount; i++) {
      final start = baseAngle + i * (raySweep * 2);
      final rayPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            (i.isEven ? Colors.white : accent).withValues(alpha: 0.16),
            (i.isEven ? Colors.white : accent).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(start) * maxRadius,
          center.dy + math.sin(start) * maxRadius,
        )
        ..lineTo(
          center.dx + math.cos(start + raySweep) * maxRadius,
          center.dy + math.sin(start + raySweep) * maxRadius,
        )
        ..close();
      canvas.drawPath(path, rayPaint);
    }

    // Expanding celebratory pulse rings around Splashy
    for (var i = 0; i < 3; i++) {
      final phase = (progress + i / 3) % 1.0;
      final r = size.width * (0.24 + phase * 0.42);
      final alpha = ((1.0 - phase) * 0.24).clamp(0.0, 0.24);
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0 * (1.0 - phase * 0.5)
        ..color = (i.isEven ? accent : Colors.white).withValues(alpha: alpha);
      canvas.drawCircle(center, r, ringPaint);
    }

    // Seamless rising confetti & twinkling stars
    const palette = [
      Color(0xFFFFD54F),
      Color(0xFF4DD0E1),
      Color(0xFFFF8A65),
      Color(0xFF81C784),
      Color(0xFFBA68C8),
      Colors.white,
    ];
    for (var i = 0; i < 24; i++) {
      final seed = (i * 0.61803398875) % 1.0;
      final t = (progress + seed) % 1.0;
      final xFrac = ((i * 37 + 13) % 100) / 100.0;
      final sway = math.sin(t * math.pi * 4 + i) * 18.0;
      final x = xFrac * size.width + sway;
      final y = size.height * (1.06 - t * 1.14);
      final fade = (math.sin(t * math.pi)).clamp(0.0, 1.0);
      final color = (i % 4 == 0 ? accent : palette[i % palette.length])
          .withValues(alpha: 0.48 * fade);
      final p = Paint()..color = color;

      if (i % 3 == 0) {
        // 4-point sparkle star
        final r = 5.5 + (i % 3) * 2.5;
        final star = Path()
          ..moveTo(x, y - r)
          ..quadraticBezierTo(x, y, x + r, y)
          ..quadraticBezierTo(x, y, x, y + r)
          ..quadraticBezierTo(x, y, x - r, y)
          ..quadraticBezierTo(x, y, x, y - r)
          ..close();
        canvas.drawPath(star, p);
      } else if (i % 3 == 1) {
        // Tilted confetti pill
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(t * math.pi * 3 + i);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-6, -3, 12, 6),
            const Radius.circular(3),
          ),
          p,
        );
        canvas.restore();
      } else {
        // Soft floating bubble dot
        canvas.drawCircle(Offset(x, y), 3.5 + (i % 4) * 1.4, p);
      }
    }

    // Subtle rolling water wave swells along the bottom horizon
    for (var layer = 0; layer < 2; layer++) {
      final baseY = size.height * (0.86 + layer * 0.045);
      final wavePath = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width; x += 14) {
        final y = baseY +
            math.sin(
                  (x / 54.0) +
                      progress * math.pi * 2 * (layer == 0 ? 1 : -1) +
                      layer * 1.4,
                ) *
                (8.0 - layer * 2.0);
        wavePath.lineTo(x, y);
      }
      wavePath
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        wavePath,
        Paint()
          ..color = Color.lerp(const Color(0xFF0EA5E9), accent, 0.35)!
              .withValues(alpha: layer == 0 ? 0.14 : 0.20),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationBackgroundFxPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.accent != accent;
}

/// Continuously looped GPU sprite-sheet player for the 30 Splashy animations.
class SplashySpriteAnimation extends StatefulWidget {
  const SplashySpriteAnimation({
    super.key,
    required this.spec,
    this.size = 300,
  });

  final SplashyAnimationSpec spec;
  final double size;

  @override
  State<SplashySpriteAnimation> createState() => _SplashySpriteAnimationState();
}

class _SplashySpriteAnimationState extends State<SplashySpriteAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loopCtrl = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.spec.loopDurationMs),
  )..repeat();

  ui.Image? _spriteImage;

  @override
  void initState() {
    super.initState();
    _loadSpriteSheet();
  }

  @override
  void didUpdateWidget(covariant SplashySpriteAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec.assetPath != widget.spec.assetPath) {
      _loopCtrl.duration = Duration(milliseconds: widget.spec.loopDurationMs);
      _loopCtrl.repeat();
      _loadSpriteSheet();
    }
  }

  Future<void> _loadSpriteSheet() async {
    try {
      final data = await rootBundle.load(widget.spec.assetPath);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      final prev = _spriteImage;
      setState(() => _spriteImage = frame.image);
      prev?.dispose();
    } catch (_) {
      // Safe fallback when asset decoding is unavailable in isolated contexts.
    }
  }

  @override
  void dispose() {
    _loopCtrl.dispose();
    _spriteImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWideAspect = widget.spec.cols == 5;
    final boxW = widget.size;
    final boxH = isWideAspect ? widget.size * (180 / 320) : widget.size;

    return SizedBox(
      width: boxW,
      height: boxH,
      child: AnimatedBuilder(
        animation: _loopCtrl,
        builder: (context, _) {
          final img = _spriteImage;
          if (img == null) {
            return const SizedBox.shrink();
          }
          final t = _loopCtrl.value;
          final frameIdx =
              (t * widget.spec.frameCount).floor() % widget.spec.frameCount;
          final bobY = widget.spec.frameCount <= 8
              ? math.sin(t * math.pi * 2) * 5.0
              : 0.0;

          return Transform.translate(
            offset: Offset(0, bobY),
            child: CustomPaint(
              size: Size(boxW, boxH),
              painter: _SpriteSheetPainter(
                image: img,
                cols: widget.spec.cols,
                rows: widget.spec.rows,
                frameIndex: frameIdx,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SpriteSheetPainter extends CustomPainter {
  _SpriteSheetPainter({
    required this.image,
    required this.cols,
    required this.rows,
    required this.frameIndex,
  });

  final ui.Image image;
  final int cols;
  final int rows;
  final int frameIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = image.width / cols;
    final cellH = image.height / rows;
    final col = frameIndex % cols;
    final row = frameIndex ~/ cols;

    final src = Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH);
    final dst = Offset.zero & size;
    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  @override
  bool shouldRepaint(covariant _SpriteSheetPainter old) =>
      old.image != image ||
      old.frameIndex != frameIndex ||
      old.cols != cols ||
      old.rows != rows;
}
