import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Code-built loading animation matching `loading.mp4`:
/// 1. Center ocean-blue dot while a crisp thin outer ring expands outward.
/// 2. Ocean-blue stroke sweeps clockwise 360 degrees around the ring.
/// 3. Completed ring contracts smoothly inward back to the center dot.
/// 4. Center blue circle expands outward cleanly and resets for the next loop.
///
/// Respects reduced-motion accessibility settings.
class SkillOraLoader extends StatefulWidget {
  const SkillOraLoader({
    super.key,
    this.size = 24,
    this.color,
    this.ringColor,
  });

  final double size;
  final Color? color;
  final Color? ringColor;

  @override
  State<SkillOraLoader> createState() => _SkillOraLoaderState();
}

class _SkillOraLoaderState extends State<SkillOraLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final activeColor = widget.color ?? SkillOraColors.primary;
    final resolvedRingColor = widget.ringColor ??
        (activeColor.computeLuminance() > 0.7
            ? activeColor.withValues(alpha: 0.45)
            : SkillOraColors.textPrimary);

    return Semantics(
      label: 'Loading',
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) => CustomPaint(
              painter: _VideoMatchedLoaderPainter(
                phase: reduce ? 0.36 : _ctrl.value,
                color: activeColor,
                ringColor: resolvedRingColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VideoMatchedLoaderPainter extends CustomPainter {
  _VideoMatchedLoaderPainter({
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
    final maxR = (size.width / 2) - math.max(1.5, size.width * 0.06);
    final dotR = math.max(2.0, size.width * 0.125);
    final minRingR = dotR * 1.45;
    final thinStroke = math.max(1.2, size.width * 0.048);
    final progressStroke = math.max(1.6, size.width * 0.072);

    // Phase windows matched to loading.mp4:
    // [0.00, 0.16): Outer thin ring expands from dot.
    // [0.16, 0.56): Blue progress arc sweeps clockwise 0 -> 2*pi.
    // [0.56, 0.72): Completed ring contracts smoothly inward toward dot.
    // [0.72, 0.90): Solid blue center disc expands outward cleanly.
    // [0.90, 1.00): Cross-fade / settle back into dot + inner ring.

    double ringR = maxR;
    double ringAlpha = 1.0;
    double sweepFrac = 0.0;
    double discR = dotR;
    double discAlpha = 1.0;

    if (phase < 0.16) {
      final t = Curves.easeOutCubic.transform((phase / 0.16).clamp(0.0, 1.0));
      ringR = minRingR + (maxR - minRingR) * t;
      ringAlpha = 0.35 + 0.65 * t;
      sweepFrac = 0.0;
      discR = dotR;
    } else if (phase < 0.56) {
      final t =
          Curves.easeInOutCubic.transform(((phase - 0.16) / 0.40).clamp(0.0, 1.0));
      ringR = maxR;
      ringAlpha = 1.0;
      sweepFrac = t;
      discR = dotR;
    } else if (phase < 0.72) {
      final t =
          Curves.easeInCubic.transform(((phase - 0.56) / 0.16).clamp(0.0, 1.0));
      ringR = maxR - (maxR - minRingR) * t;
      ringAlpha = 1.0 - 0.35 * t;
      sweepFrac = 1.0;
      discR = dotR * (1.0 + 0.18 * t);
    } else if (phase < 0.90) {
      final t =
          Curves.easeOutCubic.transform(((phase - 0.72) / 0.18).clamp(0.0, 1.0));
      ringAlpha = 0.0;
      sweepFrac = 0.0;
      discR = dotR + (maxR - dotR) * t;
      discAlpha = 1.0;
    } else {
      final t =
          Curves.easeInOut.transform(((phase - 0.90) / 0.10).clamp(0.0, 1.0));
      // Fade down the bloomed portal while revealing the crisp inner ring & dot.
      canvas.drawCircle(
        center,
        maxR,
        Paint()..color = color.withValues(alpha: (1.0 - t) * 0.85),
      );
      ringR = minRingR;
      ringAlpha = t;
      sweepFrac = 0.0;
      discR = dotR;
      discAlpha = 1.0;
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
      Paint()..color = color.withValues(alpha: discAlpha),
    );
  }

  @override
  bool shouldRepaint(covariant _VideoMatchedLoaderPainter old) =>
      old.phase != phase || old.color != color || old.ringColor != ringColor;
}
