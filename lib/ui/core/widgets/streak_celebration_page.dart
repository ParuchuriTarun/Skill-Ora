import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/sound_fx.dart';
import '../../../domain/models/customization.dart';
import '../../features/onboarding/widgets/onboarding_motion.dart';

int _streakSessionSeed = 0;

/// Opens a full-screen, eye-feast Streak Celebration Page with fiery rotating
/// visual themes and custom multi-layered animated vector flames + custom Splashy.
Future<void> showStreakCelebrationPage(
  BuildContext context, {
  required int streakDays,
  List<bool> last7Days = const [false, false, false, false, false, false, true],
  SplashyConfig splashyConfig = const SplashyConfig(),
  DateTime? nowOverride,
  int? variantOverride,
}) async {
  SoundFx.success();
  SoundFx.vibrateLong();
  HapticFeedback.heavyImpact();

  final today = nowOverride ?? DateTime.now();
  final baseVariant = variantOverride ??
      ((today.difference(DateTime(2025, 1, 1)).inDays.abs() +
              streakDays +
              _streakSessionSeed++) %
          4);

  await Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => StreakCelebrationPage(
        streakDays: streakDays,
        last7Days: last7Days,
        splashyConfig: splashyConfig,
        variant: baseVariant.abs() % 7,
      ),
      transitionsBuilder: (_, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
        child: child,
      ),
    ),
  );
}

class _StreakVisualTheme {
  const _StreakVisualTheme({
    required this.bgTop,
    required this.bgBottom,
    required this.flameOuter,
    required this.flameMid,
    required this.flameCore,
    required this.accent,
  });

  final Color bgTop;
  final Color bgBottom;
  final Color flameOuter;
  final Color flameMid;
  final Color flameCore;
  final Color accent;
}

class StreakCelebrationPage extends StatefulWidget {
  const StreakCelebrationPage({
    super.key,
    required this.streakDays,
    required this.variant,
    this.last7Days = const [false, false, false, false, false, false, true],
    this.splashyConfig = const SplashyConfig(),
  });

  final int streakDays;
  final int variant;
  final List<bool> last7Days;
  final SplashyConfig splashyConfig;

  @override
  State<StreakCelebrationPage> createState() => _StreakCelebrationPageState();
}

class _StreakCelebrationPageState extends State<StreakCelebrationPage>
    with TickerProviderStateMixin {
  static const _themes = <_StreakVisualTheme>[
    // 0: Solar Flare Ignition
    _StreakVisualTheme(
      bgTop: Color(0xFFFFF7ED),
      bgBottom: Color(0xFFFFEDD5),
      flameOuter: Color(0xFFEA580C),
      flameMid: Color(0xFFF59E0B),
      flameCore: Color(0xFFFEF08A),
      accent: Color(0xFFF97316),
    ),
    // 1: Volcanic Ember Blaze
    _StreakVisualTheme(
      bgTop: Color(0xFFFFF5ED),
      bgBottom: Color(0xFFFED7AA),
      flameOuter: Color(0xFFDC2626),
      flameMid: Color(0xFFF97316),
      flameCore: Color(0xFFFEF08A),
      accent: Color(0xFFEA580C),
    ),
    // 2: Molten Gold Inferno
    _StreakVisualTheme(
      bgTop: Color(0xFFFEFCE8),
      bgBottom: Color(0xFFFDE68A),
      flameOuter: Color(0xFFD97706),
      flameMid: Color(0xFFFBBF24),
      flameCore: Color(0xFFFFFFFF),
      accent: Color(0xFFF59E0B),
    ),
    // 3: Crimson Phoenix Rebirth
    _StreakVisualTheme(
      bgTop: Color(0xFFFFF1F2),
      bgBottom: Color(0xFFFECDD3),
      flameOuter: Color(0xFFDC2626),
      flameMid: Color(0xFFFB7185),
      flameCore: Color(0xFFFEF08A),
      accent: Color(0xFFEF4444),
    ),
    // 4: Cosmic Supernova Streak
    _StreakVisualTheme(
      bgTop: Color(0xFFF5F3FF),
      bgBottom: Color(0xFFEDE9FE),
      flameOuter: Color(0xFF7C3AED),
      flameMid: Color(0xFFA78BFA),
      flameCore: Color(0xFFFDE047),
      accent: Color(0xFF8B5CF6),
    ),
    // 5: Prism Crystal Flame
    _StreakVisualTheme(
      bgTop: Color(0xFFECFEFF),
      bgBottom: Color(0xFFCFFAFE),
      flameOuter: Color(0xFF0891B2),
      flameMid: Color(0xFF22D3EE),
      flameCore: Color(0xFFFFFFFF),
      accent: Color(0xFF06B6D4),
    ),
    // 6: Royal Crown Fireworks
    _StreakVisualTheme(
      bgTop: Color(0xFFFDF2F8),
      bgBottom: Color(0xFFFCE7F3),
      flameOuter: Color(0xFFDB2777),
      flameMid: Color(0xFFF472B6),
      flameCore: Color(0xFFFEF08A),
      accent: Color(0xFFEC4899),
    ),
  ];

  late final AnimationController _introCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..forward();

  late final AnimationController _loopCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  bool _showDoneButton = false;

  @override
  void initState() {
    super.initState();
    _introCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _showDoneButton = true);
      }
    });
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _loopCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = _themes[widget.variant % _themes.length];
    final weekDays = widget.last7Days.length == 7
        ? widget.last7Days
        : [false, false, false, false, false, false, true];

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_introCtrl, _loopCtrl]),
        builder: (context, _) {
          final intro = Curves.easeOutBack.transform(_introCtrl.value);
          final loop = _loopCtrl.value;
          final flameScale = (0.3 + 0.7 * intro) *
              (1.0 + 0.045 * math.sin(loop * math.pi * 2));

          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [theme.bgTop, theme.bgBottom],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _StreakBackdropPainter(
                    variant: widget.variant,
                    intro: _introCtrl.value,
                    loop: loop,
                    theme: theme,
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                    child: Column(
                      children: [
                        const Spacer(flex: 2),
                        Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Transform.scale(
                              scale: flameScale,
                              child: SizedBox(
                                width: 196,
                                height: 210,
                                child: CustomPaint(
                                  painter: _RoaringFlamePainter(
                                    loop: loop,
                                    intro: _introCtrl.value,
                                    theme: theme,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: -46,
                              bottom: 4,
                              child: Opacity(
                                opacity: _introCtrl.value.clamp(0.0, 1.0),
                                child: FloatingSplashy(
                                  height: 92,
                                  mood: SplashyMood.celebrate,
                                  autoWave: true,
                                  config: widget.splashyConfig,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Opacity(
                          opacity: _introCtrl.value.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, (1 - _introCtrl.value) * 26),
                            child: Column(
                              children: [
                                Text(
                                  '${widget.streakDays} Day Streak!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.8,
                                    color: const Color(0xFF132642),
                                    shadows: [
                                      Shadow(
                                        color: theme.accent
                                            .withValues(alpha: 0.22),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 22),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: theme.accent
                                            .withValues(alpha: 0.16),
                                        blurRadius: 18,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (var i = 0; i < 7; i++) ...[
                                        if (i > 0) const SizedBox(width: 10),
                                        _StreakDayDot(
                                          active: weekDays[i],
                                          isToday: i == 6,
                                          accent: theme.accent,
                                          revealProgress: ((_introCtrl.value *
                                                      7) -
                                                  i * 0.65)
                                              .clamp(0.0, 1.0),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(flex: 3),
                        AnimatedOpacity(
                          opacity: _showDoneButton ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 280),
                          child: AnimatedScale(
                            scale: _showDoneButton ? 1.0 : 0.85,
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeOutBack,
                            child: IgnorePointer(
                              ignoring: !_showDoneButton,
                              child: SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: theme.accent,
                                    foregroundColor: Colors.white,
                                    elevation: 6,
                                    shadowColor:
                                        theme.accent.withValues(alpha: 0.45),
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
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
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
}

class _StreakDayDot extends StatelessWidget {
  const _StreakDayDot({
    required this.active,
    required this.isToday,
    required this.accent,
    required this.revealProgress,
  });

  final bool active;
  final bool isToday;
  final Color accent;
  final double revealProgress;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.7 + 0.3 * revealProgress,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? accent : const Color(0xFFE2E8F0),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: isToday ? 0.45 : 0.25),
                    blurRadius: isToday ? 10 : 5,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Icon(
          active ? Icons.local_fire_department_rounded : Icons.circle,
          size: active ? 18 : 8,
          color: active ? Colors.white : const Color(0xFF94A3B8),
        ),
      ),
    );
  }
}

class _RoaringFlamePainter extends CustomPainter {
  _RoaringFlamePainter({
    required this.loop,
    required this.intro,
    required this.theme,
  });

  final double loop;
  final double intro;
  final _StreakVisualTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final bottom = size.height * 0.88;
    final flicker1 = math.sin(loop * math.pi * 2) * 8;
    final flicker2 = math.cos(loop * math.pi * 4) * 6;

    // Radiant heat aura behind the flame
    canvas.drawCircle(
      Offset(cx, size.height * 0.54),
      size.width * 0.44,
      Paint()
        ..shader = RadialGradient(
          colors: [
            theme.flameMid.withValues(alpha: 0.42),
            theme.flameOuter.withValues(alpha: 0.14),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(
          center: Offset(cx, size.height * 0.54),
          radius: size.width * 0.48,
        )),
    );

    // Outer flame silhouette
    final outerPath = Path()
      ..moveTo(cx, bottom)
      ..cubicTo(
        cx - 72,
        bottom - 14,
        cx - 74,
        bottom - 95,
        cx - 24 + flicker2 * 0.5,
        bottom - 138,
      )
      ..quadraticBezierTo(
        cx - 10,
        bottom - 165,
        cx + flicker1,
        bottom - 182,
      )
      ..quadraticBezierTo(
        cx + 24,
        bottom - 152,
        cx + 34 - flicker2 * 0.5,
        bottom - 122,
      )
      ..cubicTo(
        cx + 76,
        bottom - 88,
        cx + 70,
        bottom - 12,
        cx,
        bottom,
      )
      ..close();

    canvas.drawPath(
      outerPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.flameMid, theme.flameOuter],
        ).createShader(Offset.zero & size),
    );

    // Mid flame layer
    final midPath = Path()
      ..moveTo(cx, bottom - 10)
      ..cubicTo(
        cx - 46,
        bottom - 18,
        cx - 46,
        bottom - 76,
        cx - 8 + flicker1 * 0.6,
        bottom - 128,
      )
      ..quadraticBezierTo(
        cx + 12,
        bottom - 106,
        cx + 22 - flicker2 * 0.4,
        bottom - 86,
      )
      ..cubicTo(
        cx + 46,
        bottom - 66,
        cx + 44,
        bottom - 16,
        cx,
        bottom - 10,
      )
      ..close();

    canvas.drawPath(
      midPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.flameCore, theme.flameMid],
        ).createShader(Offset.zero & size),
    );

    // White-hot inner core
    final corePath = Path()
      ..moveTo(cx, bottom - 20)
      ..cubicTo(
        cx - 22,
        bottom - 24,
        cx - 20,
        bottom - 62,
        cx + flicker2 * 0.4,
        bottom - 84,
      )
      ..cubicTo(
        cx + 20,
        bottom - 62,
        cx + 22,
        bottom - 24,
        cx,
        bottom - 20,
      )
      ..close();

    canvas.drawPath(
      corePath,
      Paint()..color = theme.flameCore.withValues(alpha: 0.94),
    );
  }

  @override
  bool shouldRepaint(covariant _RoaringFlamePainter old) => true;
}

class _StreakBackdropPainter extends CustomPainter {
  _StreakBackdropPainter({
    required this.variant,
    required this.intro,
    required this.loop,
    required this.theme,
  });

  final int variant;
  final double intro;
  final double loop;
  final _StreakVisualTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.36);
    final maxR = size.longestSide * 0.55;

    // Continuous looped energy shockwave rings behind the flame
    for (var ring = 0; ring < 2; ring++) {
      final p = (loop + ring * 0.5) % 1.0;
      final r = 56 + p * maxR * 0.55;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = theme.accent.withValues(alpha: (1 - p) * 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5 * (1 - p * 0.4),
      );
    }

    switch (variant % 7) {
      case 0:
        // Solar Flare Ignition: rotating sunbeams + rising embers
        for (var i = 0; i < 12; i++) {
          final a = (i * math.pi / 6) + loop * math.pi * 0.5;
          final beam = Path()
            ..moveTo(center.dx, center.dy)
            ..lineTo(
              center.dx + math.cos(a - 0.08) * maxR,
              center.dy + math.sin(a - 0.08) * maxR,
            )
            ..lineTo(
              center.dx + math.cos(a + 0.08) * maxR,
              center.dy + math.sin(a + 0.08) * maxR,
            )
            ..close();
          canvas.drawPath(
            beam,
            Paint()..color = theme.accent.withValues(alpha: 0.08),
          );
        }
        _drawRisingEmbers(canvas, size, center);
        break;

      case 1:
        // Blue Plasma Inferno: twin counter-rotating energy rings + sparks
        for (var i = 0; i < 3; i++) {
          final r = 104.0 + i * 28.0;
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r),
            loop * math.pi * 2 * (i.isEven ? 1 : -1) + i,
            math.pi * 1.1,
            false,
            Paint()
              ..color = theme.accent.withValues(alpha: 0.25 - i * 0.05)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round,
          );
        }
        _drawRisingEmbers(canvas, size, center);
        break;

      case 2:
        // Emerald Aurora Blaze: flowing northern lights ribbons
        for (var layer = 0; layer < 3; layer++) {
          final path = Path()..moveTo(0, size.height * (0.24 + layer * 0.12));
          for (double x = 0; x <= size.width; x += 24) {
            final y = size.height * (0.24 + layer * 0.12) +
                math.sin((x / 85) + loop * math.pi * 2 + layer) * 32;
            path.lineTo(x, y);
          }
          canvas.drawPath(
            path,
            Paint()
              ..color = theme.accent.withValues(alpha: 0.16)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 22
              ..strokeCap = StrokeCap.round,
          );
        }
        _drawRisingEmbers(canvas, size, center);
        break;

      case 3:
        // Crimson Phoenix Rebirth: sweeping fiery wings
        final wingSpan = 90.0 + math.sin(loop * math.pi * 2).abs() * 55;
        for (final sign in [-1.0, 1.0]) {
          for (var w = 0; w < 3; w++) {
            canvas.drawArc(
              Rect.fromCenter(
                center: Offset(
                  center.dx + sign * (wingSpan * 0.45 + w * 18),
                  center.dy + w * 12,
                ),
                width: wingSpan * 1.6,
                height: 200 - w * 26,
              ),
              sign > 0 ? -math.pi * 0.42 : math.pi * 0.58,
              math.pi * 0.84,
              false,
              Paint()
                ..color = theme.accent.withValues(alpha: 0.26 - w * 0.06)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 8 - w * 1.5
                ..strokeCap = StrokeCap.round,
            );
          }
        }
        _drawRisingEmbers(canvas, size, center);
        break;

      case 4:
        // Cosmic Supernova Streak: diagonal meteors & constellations
        for (var i = 0; i < 10; i++) {
          final p = (loop + i / 10) % 1.0;
          final sx = size.width * ((i * 0.17) % 1.0) - 40 + p * 180;
          final sy = size.height * (0.05 + (i % 4) * 0.14) + p * 180;
          canvas.drawLine(
            Offset(sx, sy),
            Offset(sx + 34, sy + 34),
            Paint()
              ..color = theme.accent.withValues(alpha: (1 - p) * 0.45)
              ..strokeWidth = 3.5
              ..strokeCap = StrokeCap.round,
          );
        }
        _drawBurstParticles(canvas, center);
        break;

      case 5:
        // Prism Crystal Flame: rotating diamond shards
        for (var i = 0; i < 4; i++) {
          final p = (loop + i / 4) % 1.0;
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(p * math.pi / 2 + i * 0.35);
          final side = 120 + p * 190;
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: side, height: side),
            Paint()
              ..color = theme.accent.withValues(alpha: (1 - p) * 0.28)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4,
          );
          canvas.restore();
        }
        _drawBurstParticles(canvas, center);
        break;

      default:
        // Royal Crown Fireworks: multi-burst starburst confetti
        _drawBurstParticles(canvas, center);
        _drawBurstParticles(
          canvas,
          Offset(size.width * 0.22, size.height * 0.22),
          offsetPhase: 0.35,
        );
        _drawBurstParticles(
          canvas,
          Offset(size.width * 0.78, size.height * 0.24),
          offsetPhase: 0.7,
        );
    }
  }

  void _drawRisingEmbers(Canvas canvas, Size size, Offset center) {
    for (var i = 0; i < 18; i++) {
      final frac = (loop + i / 18) % 1.0;
      final x = center.dx + math.sin(i * 2.1 + frac * 5) * (size.width * 0.36);
      final y = size.height * 0.85 - frac * size.height * 0.75;
      canvas.drawCircle(
        Offset(x, y),
        5.5 * (1 - frac * 0.5),
        Paint()..color = theme.accent.withValues(alpha: (1 - frac) * 0.55),
      );
    }
  }

  void _drawBurstParticles(
    Canvas canvas,
    Offset center, {
    double offsetPhase = 0.0,
  }) {
    final palette = [
      theme.accent,
      theme.flameMid,
      const Color(0xFFF59E0B),
      const Color(0xFF38BDF8),
      const Color(0xFF10B981),
    ];
    for (var i = 0; i < 16; i++) {
      final a = math.pi * 2 * i / 16;
      final p = (loop + offsetPhase + (i % 3) * 0.2) % 1.0;
      final r = 70 + p * 125;
      canvas.drawCircle(
        Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r),
        5.0 * (1 - p * 0.4),
        Paint()..color = palette[i % palette.length].withValues(alpha: (1 - p) * 0.75),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StreakBackdropPainter old) => true;
}
