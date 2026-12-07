import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/sound_fx.dart';
import '../../../domain/models/customization.dart';
import '../../features/onboarding/widgets/onboarding_motion.dart';
import '../app_theme.dart';
import 'clay_widgets.dart';

/// Shows an animated custom-Splashy victory pop-up upon finishing a course video
/// (with distinct per-video animations), followed by a daily-rotating streak
/// celebration if this is the user's first completed activity today.
Future<void> showLessonCelebrationDialog(
  BuildContext context, {
  required int videoIndex,
  required String videoTitle,
  SplashyConfig splashyConfig = const SplashyConfig(),
  int streakDays = 0,
  bool isFirstToday = false,
  DateTime? nowOverride,
}) async {
  SoundFx.success();
  HapticFeedback.mediumImpact();

  final today = nowOverride ?? DateTime.now();
  final dailyVariant =
      today.difference(DateTime(2025, 1, 1)).inDays.abs() % 7;

  await showClayPopupDialog<void>(
    context: context,
    backgroundColor: SkillOraColors.surface,
    builder: (ctx) => _LessonCelebrationDialog(
      videoIndex: videoIndex,
      videoTitle: videoTitle,
      splashyConfig: splashyConfig,
      streakDays: streakDays,
      showStreakAfter: isFirstToday && streakDays > 0,
      dailyStreakVariant: dailyVariant,
    ),
  );
}

class _VideoCelebrationPreset {
  const _VideoCelebrationPreset({
    required this.title,
    required this.mood,
    required this.accent,
  });

  final String title;
  final SplashyMood mood;
  final Color accent;
}

class _LessonCelebrationDialog extends StatefulWidget {
  const _LessonCelebrationDialog({
    required this.videoIndex,
    required this.videoTitle,
    required this.splashyConfig,
    required this.streakDays,
    required this.showStreakAfter,
    required this.dailyStreakVariant,
  });

  final int videoIndex;
  final String videoTitle;
  final SplashyConfig splashyConfig;
  final int streakDays;
  final bool showStreakAfter;
  final int dailyStreakVariant;

  @override
  State<_LessonCelebrationDialog> createState() =>
      _LessonCelebrationDialogState();
}

class _LessonCelebrationDialogState extends State<_LessonCelebrationDialog>
    with TickerProviderStateMixin {
  static const _videoPresets = <_VideoCelebrationPreset>[
    _VideoCelebrationPreset(
      title: 'Victory Flip!',
      mood: SplashyMood.celebrate,
      accent: SkillOraColors.primary,
    ),
    _VideoCelebrationPreset(
      title: 'Starburst Win!',
      mood: SplashyMood.celebrate,
      accent: Color(0xFFF59E0B),
    ),
    _VideoCelebrationPreset(
      title: 'Hydro Rocket!',
      mood: SplashyMood.sprint,
      accent: Color(0xFF0EA5E9),
    ),
    _VideoCelebrationPreset(
      title: 'Goal Champion!',
      mood: SplashyMood.goals,
      accent: Color(0xFF10B981),
    ),
    _VideoCelebrationPreset(
      title: 'Aqua Fireworks!',
      mood: SplashyMood.celebrate,
      accent: Color(0xFF6366F1),
    ),
    _VideoCelebrationPreset(
      title: 'Speed Dash!',
      mood: SplashyMood.sprint,
      accent: Color(0xFF258BE6),
    ),
    _VideoCelebrationPreset(
      title: 'Trophy Cheer!',
      mood: SplashyMood.wave,
      accent: Color(0xFFEC4899),
    ),
    _VideoCelebrationPreset(
      title: 'Grand Finale!',
      mood: SplashyMood.celebrate,
      accent: Color(0xFF14B8A6),
    ),
  ];

  static const _streakNames = <String>[
    'Solar Ember Flame',
    'Aqua Lightning Blaze',
    'Aurora Comet Ring',
    'Phoenix Wing Rise',
    'Meteor Shower Streak',
    'Prism Shockwave',
    'Crown Firework Burst',
  ];

  static const _streakColors = <Color>[
    Color(0xFFF59E0B),
    Color(0xFF258BE6),
    Color(0xFF10B981),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
  ];

  late final AnimationController _loopCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  )..repeat();

  bool _showingStreakStage = false;

  @override
  void dispose() {
    _loopCtrl.dispose();
    super.dispose();
  }

  void _advance() {
    HapticFeedback.lightImpact();
    if (!_showingStreakStage && widget.showStreakAfter) {
      SoundFx.success();
      SoundFx.vibrateLong();
      setState(() => _showingStreakStage = true);
      _loopCtrl.forward(from: 0);
      _loopCtrl.repeat();
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final vidAnimIdx = widget.videoIndex.abs() % _videoPresets.length;
    final preset = _videoPresets[vidAnimIdx];
    final streakColor = _streakColors[widget.dailyStreakVariant % 7];

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutBack,
        child: _showingStreakStage
            ? _buildStreakBody(streakColor)
            : _buildVideoVictoryBody(preset, vidAnimIdx),
      ),
    );
  }

  Widget _buildVideoVictoryBody(
    _VideoCelebrationPreset preset,
    int animVariant,
  ) {
    return Column(
      key: ValueKey('victory_$animVariant'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: preset.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            'LESSON #${widget.videoIndex + 1} COMPLETE  •  ${preset.title.toUpperCase()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: preset.accent,
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 196,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _loopCtrl,
            builder: (context, child) {
              final t = _loopCtrl.value;
              var dx = 0.0;
              var dy = 0.0;
              var scale = 1.0;
              var rotZ = 0.0;

              switch (animVariant) {
                case 0:
                  // Victory Flip
                  rotZ = math.sin(t * math.pi * 2) * 0.25;
                  dy = -math.sin(t * math.pi).abs() * 20;
                  scale = 1.0 + 0.08 * math.sin(t * math.pi * 2);
                  break;
                case 1:
                  // Starburst Win
                  dy = math.sin(t * math.pi * 2) * 10;
                  scale = 0.96 + 0.12 * math.sin(t * math.pi);
                  break;
                case 2:
                  // Hydro Rocket
                  dy = -14 * math.sin(t * math.pi * 2).abs();
                  rotZ = math.sin(t * math.pi * 4) * 0.07;
                  break;
                case 3:
                  // Goal Champion
                  rotZ = math.sin(t * math.pi * 2) * 0.14;
                  scale = 1.0 + 0.06 * math.cos(t * math.pi * 2);
                  break;
                case 4:
                  // Aqua Fireworks
                  dy = -12 * math.sin(t * math.pi * 2).abs();
                  scale = 0.98 + 0.1 * math.sin(t * math.pi * 2);
                  break;
                case 5:
                  // Speed Dash
                  dx = math.sin(t * math.pi * 2) * 18;
                  rotZ = math.cos(t * math.pi * 2) * 0.12;
                  break;
                case 6:
                  // Trophy Cheer
                  dy = math.cos(t * math.pi * 2) * 8;
                  dx = math.sin(t * math.pi * 2) * 8;
                  break;
                default:
                  // Grand Finale
                  rotZ = math.sin(t * math.pi * 2) * 0.18;
                  dy = -16 * math.sin(t * math.pi).abs();
                  scale = 1.0 + 0.1 * math.sin(t * math.pi * 2);
              }

              return Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _CelebrationFxPainter(
                        progress: t,
                        variant: animVariant,
                        accent: preset.accent,
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(dx, dy),
                    child: Transform.rotate(
                      angle: rotZ,
                      child: Transform.scale(
                        scale: scale,
                        child: child,
                      ),
                    ),
                  ),
                ],
              );
            },
            child: FloatingSplashy(
              height: 152,
              autoWave: true,
              mood: preset.mood,
              intensity: 0.95,
              config: widget.splashyConfig,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'You Won This Lesson!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w900,
            color: SkillOraColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.videoTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: SkillOraColors.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _advance,
            child: Text(
              widget.showStreakAfter ? 'Claim Daily Streak' : 'Keep Going',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStreakBody(Color accent) {
    final dayVariant = widget.dailyStreakVariant % 7;
    final themeTitle = _streakNames[dayVariant];

    return Column(
      key: ValueKey('streak_$dayVariant'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            themeTitle.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: accent,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 196,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _loopCtrl,
            builder: (context, child) {
              final t = _loopCtrl.value;
              final bounce = 1.0 + 0.1 * math.sin(t * math.pi * 2);
              return Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _DailyStreakFxPainter(
                        progress: t,
                        dayVariant: dayVariant,
                        accent: accent,
                      ),
                    ),
                  ),
                  Transform.scale(
                    scale: bounce,
                    child: child,
                  ),
                ],
              );
            },
            child: Container(
              width: 102,
              height: 102,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.withValues(alpha: 0.9),
                    accent,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.36),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.local_fire_department_rounded,
                size: 56,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${widget.streakDays} Day Streak!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
            color: SkillOraColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'First lesson of today locked in — keep the flame alive.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SkillOraColors.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _advance,
            child: const Text('Awesome!'),
          ),
        ),
      ],
    );
  }
}

class _CelebrationFxPainter extends CustomPainter {
  _CelebrationFxPainter({
    required this.progress,
    required this.variant,
    required this.accent,
  });

  final double progress;
  final int variant;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final colors = [
      accent,
      const Color(0xFFF59E0B),
      const Color(0xFF10B981),
      const Color(0xFF6366F1),
      const Color(0xFFEC4899),
    ];

    // Soft radiant rings
    final ringCount = variant.isEven ? 2 : 3;
    for (var i = 0; i < ringCount; i++) {
      final p = (progress + i / ringCount) % 1.0;
      final r = 32.0 + p * (size.shortestSide * 0.45);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = accent.withValues(alpha: (1.0 - p) * 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
    }

    // Distinct orbital/confetti bursts per variant
    final particleCount = 10 + (variant % 4) * 2;
    for (var i = 0; i < particleCount; i++) {
      final baseAngle = (math.pi * 2 * i / particleCount) + progress * math.pi;
      final spread = variant % 3 == 0
          ? 64.0 + math.sin(progress * math.pi * 2 + i) * 18
          : 54.0 + ((progress + i * 0.13) % 1.0) * 42;
      final pt = Offset(
        center.dx + math.cos(baseAngle) * spread,
        center.dy + math.sin(baseAngle) * spread * 0.8,
      );
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: 0.85);
      if (variant % 2 == 0) {
        canvas.drawCircle(pt, 4.2, paint);
      } else {
        canvas.drawRect(Rect.fromCenter(center: pt, width: 7, height: 7), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationFxPainter old) =>
      old.progress != progress || old.variant != variant;
}

class _DailyStreakFxPainter extends CustomPainter {
  _DailyStreakFxPainter({
    required this.progress,
    required this.dayVariant,
    required this.accent,
  });

  final double progress;
  final int dayVariant;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Every day uses a distinct animated visual motif
    switch (dayVariant % 7) {
      case 0:
        // Solar Ember Flame: rising warm ember bubbles
        for (var i = 0; i < 12; i++) {
          final frac = (progress + i / 12) % 1.0;
          final x = center.dx + math.sin(i * 1.9 + frac * 4) * 46;
          final y = center.dy + 54 - frac * 124;
          canvas.drawCircle(
            Offset(x, y),
            4.5 * (1.0 - frac * 0.6),
            Paint()..color = accent.withValues(alpha: (1.0 - frac) * 0.78),
          );
        }
        break;
      case 1:
        // Aqua Lightning Blaze: rotating electric bolts
        for (var i = 0; i < 8; i++) {
          final a = (i * math.pi / 4) + progress * math.pi * 2;
          final p1 = Offset(center.dx + math.cos(a) * 58, center.dy + math.sin(a) * 58);
          final p2 = Offset(center.dx + math.cos(a) * 86, center.dy + math.sin(a) * 86);
          canvas.drawLine(
            p1,
            p2,
            Paint()
              ..color = accent.withValues(alpha: 0.75)
              ..strokeWidth = 3.2
              ..strokeCap = StrokeCap.round,
          );
        }
        break;
      case 2:
        // Aurora Comet Ring: sweeping glowing arcs
        for (var i = 0; i < 3; i++) {
          final r = 56.0 + i * 16.0;
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r),
            progress * math.pi * 2 + i * 1.1,
            math.pi * 0.85,
            false,
            Paint()
              ..color = accent.withValues(alpha: 0.45 - i * 0.1)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.5
              ..strokeCap = StrokeCap.round,
          );
        }
        break;
      case 3:
        // Phoenix Wing Rise: sweeping symmetric side arcs
        final spread = 42.0 + math.sin(progress * math.pi * 2).abs() * 44.0;
        for (final sign in [-1.0, 1.0]) {
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(center.dx + sign * spread * 0.45, center.dy),
              width: spread * 1.4,
              height: 112,
            ),
            sign > 0 ? -math.pi * 0.4 : math.pi * 0.6,
            math.pi * 0.8,
            false,
            Paint()
              ..color = accent.withValues(alpha: 0.55)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4,
          );
        }
        break;
      case 4:
        // Meteor Shower Streak: diagonal streaks across background
        for (var i = 0; i < 6; i++) {
          final p = (progress + i / 6) % 1.0;
          final start = Offset(
            size.width * (0.1 + i * 0.15) + p * 36,
            24 + p * 110,
          );
          canvas.drawLine(
            start,
            start + const Offset(16, 16),
            Paint()
              ..color = accent.withValues(alpha: (1 - p) * 0.7)
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round,
          );
        }
        break;
      case 5:
        // Prism Shockwave: pulsing rotated squares
        for (var i = 0; i < 3; i++) {
          final p = (progress + i / 3) % 1.0;
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(p * math.pi / 2);
          final side = 70 + p * 85;
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: side, height: side),
            Paint()
              ..color = accent.withValues(alpha: (1 - p) * 0.4)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
          canvas.restore();
        }
        break;
      default:
        // Crown Firework Burst: starburst sparkles
        for (var i = 0; i < 14; i++) {
          final a = math.pi * 2 * i / 14;
          final p = (progress + (i % 3) * 0.25) % 1.0;
          final r = 52 + p * 44;
          canvas.drawCircle(
            Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r),
            4.0,
            Paint()..color = accent.withValues(alpha: (1 - p) * 0.8),
          );
        }
    }
  }

  @override
  bool shouldRepaint(covariant _DailyStreakFxPainter old) =>
      old.progress != progress || old.dayVariant != dayVariant;
}
