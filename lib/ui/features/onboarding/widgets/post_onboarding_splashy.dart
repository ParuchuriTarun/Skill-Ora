import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../data/services/sound_fx.dart';
import '../../../core/app_theme.dart';

/// Pure code-converted `loading.mp4` full-screen loading & bloom transition.
///
/// Contains only the animated sequence from `loading.mp4` — pure `#FFFFFF`
/// canvas, center `#258BE6` dot, expanding thin dark outer ring, clockwise 360°
/// blue progress arc, inward contraction, and solid blue flood fill — with zero
/// Splashy mascot or text overlays.
class PostOnboardingSplashyScreen extends StatefulWidget {
  const PostOnboardingSplashyScreen({
    super.key,
    required this.profile,
    required this.onFinished,
    this.playOpenSound = false,
  });

  final UserProfile profile;
  final VoidCallback onFinished;
  final bool playOpenSound;

  @override
  State<PostOnboardingSplashyScreen> createState() =>
      _PostOnboardingSplashyScreenState();
}

class _PostOnboardingSplashyScreenState
    extends State<PostOnboardingSplashyScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _stage = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
  );

  Timer? _finishTimer;
  bool _completed = false;
  bool _scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scheduled) return;
    _scheduled = true;

    if (widget.playOpenSound) {
      SoundFx.open();
    }

    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _stage.value = 1.0;
      _finishTimer = Timer(const Duration(milliseconds: 300), _completeOnce);
      return;
    }

    _stage.forward();
    _finishTimer = Timer(const Duration(milliseconds: 1700), _completeOnce);
  }

  void _completeOnce() {
    if (_completed || !mounted) return;
    _completed = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _finishTimer?.cancel();
    _stage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _completeOnce,
        child: Semantics(
          label: 'Loading',
          child: SizedBox.expand(
            child: AnimatedBuilder(
              animation: _stage,
              builder: (context, _) => CustomPaint(
                painter: _FullScreenVideoLoaderPainter(
                  phase: reduce ? 0.42 : _stage.value,
                  color: SkillOraColors.primary,
                  ringColor: const Color(0xFF0E1117),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FullScreenVideoLoaderPainter extends CustomPainter {
  _FullScreenVideoLoaderPainter({
    required this.phase,
    required this.color,
    required this.ringColor,
  });

  final double phase;
  final Color color;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = math.min(size.width, size.height) * 0.14;
    final fullScreenR =
        math.sqrt(size.width * size.width + size.height * size.height) * 0.62;
    final dotR = math.max(8.0, baseR * 0.24);
    final minRingR = dotR * 1.45;
    final thinStroke = math.max(1.8, baseR * 0.065);
    final progressStroke = math.max(2.6, baseR * 0.105);

    double ringR = baseR;
    double ringAlpha = 1.0;
    double sweepFrac = 0.0;
    double discR = dotR;

    if (phase < 0.18) {
      final t = Curves.easeOutCubic.transform((phase / 0.18).clamp(0.0, 1.0));
      ringR = minRingR + (baseR - minRingR) * t;
      ringAlpha = 0.25 + 0.75 * t;
    } else if (phase < 0.58) {
      final t =
          Curves.easeInOutCubic.transform(((phase - 0.18) / 0.40).clamp(0.0, 1.0));
      ringR = baseR;
      sweepFrac = t;
    } else if (phase < 0.74) {
      final t =
          Curves.easeInCubic.transform(((phase - 0.58) / 0.16).clamp(0.0, 1.0));
      ringR = baseR - (baseR - minRingR) * t;
      ringAlpha = 1.0 - 0.3 * t;
      sweepFrac = 1.0;
      discR = dotR * (1.0 + 0.22 * t);
    } else {
      final t =
          Curves.easeInOutQuart.transform(((phase - 0.74) / 0.26).clamp(0.0, 1.0));
      ringAlpha = 0.0;
      sweepFrac = 0.0;
      discR = dotR + (fullScreenR - dotR) * t;
    }

    if (ringAlpha > 0.01) {
      final rect = Rect.fromCircle(center: center, radius: ringR);
      canvas.drawCircle(
        center,
        ringR,
        Paint()
          ..color = ringColor.withValues(alpha: 0.88 * ringAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = thinStroke,
      );

      if (sweepFrac > 0.005) {
        canvas.drawArc(
          rect,
          -math.pi / 2,
          math.pi * 2 * sweepFrac,
          false,
          Paint()
            ..color = color.withValues(alpha: ringAlpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = progressStroke
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    canvas.drawCircle(
      center,
      discR,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _FullScreenVideoLoaderPainter old) =>
      old.phase != phase || old.color != color || old.ringColor != ringColor;
}
