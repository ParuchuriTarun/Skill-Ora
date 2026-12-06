import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/sound_fx.dart';
import '../app_theme.dart';
import 'clay_widgets.dart';

/// Open 240-degree rounded horseshoe/C-arc goal progress bar curving downward
/// past the horizontal midline at both ends (without speedometer needle/ticks).
class SemiCircularGoalGauge extends StatefulWidget {
  const SemiCircularGoalGauge({
    super.key,
    required this.label,
    required this.progressPercent,
    required this.onProgressPreview,
    required this.onProgressCommitted,
    this.onTapLabel,
    this.onTapCard,
    this.onTapSettings,
    this.interactive = true,
    this.isPrimaryHero = false,
    this.rank,
    this.height = 128,
  });

  final String label;
  final int progressPercent;
  final ValueChanged<int>? onProgressPreview;
  final ValueChanged<int> onProgressCommitted;
  final VoidCallback? onTapLabel;
  final VoidCallback? onTapCard;
  final VoidCallback? onTapSettings;
  final bool interactive;
  final bool isPrimaryHero;
  final int? rank;
  final double height;

  @override
  State<SemiCircularGoalGauge> createState() => _SemiCircularGoalGaugeState();
}

class _SemiCircularGoalGaugeState extends State<SemiCircularGoalGauge> {
  // 240° sweep centered symmetrically on top (-pi/2): starts at 5*pi/6 (150°),
  // curves over 12 o'clock, and wraps past 0° down to pi/6 (30°).
  static const double _startAngle = 5 * math.pi / 6;
  static const double _sweepTotal = 4 * math.pi / 3;

  late int _value = widget.progressPercent.clamp(0, 100);
  bool _dragging = false;

  @override
  void didUpdateWidget(covariant SemiCircularGoalGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && oldWidget.progressPercent != widget.progressPercent) {
      _value = widget.progressPercent.clamp(0, 100);
    }
  }

  int _computePercent(Offset localPos, Size size, {required bool isDrag}) {
    final center = Offset(size.width / 2, size.height * 0.54);
    final dx = localPos.dx - center.dx;
    final dy = localPos.dy - center.dy;

    // Angle in [0, 2*pi), where 0 is 3 o'clock increasing clockwise.
    final raw = (math.atan2(dy, dx) + 2 * math.pi) % (2 * math.pi);
    // Shift so _startAngle (5*pi/6) maps to 0.
    final shifted = (raw - _startAngle + 2 * math.pi) % (2 * math.pi);

    int candidate;
    if (shifted <= _sweepTotal) {
      candidate = ((shifted / _sweepTotal) * 100).round().clamp(0, 100);
    } else {
      // Bottom dead-zone (~120° between 30° and 150°): snap to nearest endpoint.
      final deadSpan = 2 * math.pi - _sweepTotal;
      candidate = (shifted - _sweepTotal) < (deadSpan / 2) ? 100 : 0;
    }

    if (isDrag) {
      if (_value >= 85 && candidate <= 15) return 100;
      if (_value <= 15 && candidate >= 85) return 0;
    }
    return candidate;
  }

  void _applyValue(int next, {required bool commit}) {
    final changed = next != _value;
    if (changed) {
      if (next % 5 == 0 || next == 0 || next == 100) {
        HapticFeedback.selectionClick();
      }
      setState(() => _value = next);
      widget.onProgressPreview?.call(next);
    }
    if (commit) {
      widget.onProgressCommitted(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final norm = _value / 100.0;
    final accent = Color.lerp(
      SkillOraColors.primary,
      SkillOraColors.secondary,
      norm,
    )!;
    final surfaceColor = _dragging
        ? SkillOraColors.primarySoft
        : (widget.isPrimaryHero
            ? const Color(0xFFE7F2FF)
            : SkillOraColors.claySurface);

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(
        widget.isPrimaryHero ? 18 : 12,
        widget.isPrimaryHero ? 14 : 12,
        widget.isPrimaryHero ? 18 : 12,
        widget.isPrimaryHero ? 16 : 14,
      ),
      decoration: clayBoxDecoration(
        color: surfaceColor,
        radius: 26,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.rank != null || widget.onTapSettings != null) ...[
            Row(
              children: [
                if (widget.rank != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: widget.isPrimaryHero
                          ? SkillOraColors.primary
                          : SkillOraColors.primarySoft,
                      borderRadius: BorderRadius.circular(SkillOraRadii.pill),
                    ),
                    child: Text(
                      widget.isPrimaryHero
                          ? '1 · Top Goal'
                          : '${widget.rank}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: widget.isPrimaryHero
                            ? Colors.white
                            : SkillOraColors.primary,
                      ),
                    ),
                  ),
                const Spacer(),
                if (widget.onTapSettings != null)
                  ClayIconButton(
                    icon: Icons.settings_rounded,
                    size: 34,
                    iconSize: 18,
                    tooltip: 'Goal settings',
                    onTap: widget.onTapSettings,
                  )
                else if (!widget.interactive)
                  const Icon(
                    Icons.tune_rounded,
                    size: 16,
                    color: SkillOraColors.textTertiary,
                  ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : 150.0;
              final dialSize = Size(w, widget.height);

              final paintedDial = Semantics(
                slider: widget.interactive,
                button: !widget.interactive,
                label: '${widget.label} progress $_value%',
                value: '$_value%',
                child: SizedBox(
                  width: w,
                  height: widget.height,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: norm),
                        duration: _dragging
                            ? Duration.zero
                            : const Duration(milliseconds: 360),
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedNorm, _) {
                          return CustomPaint(
                            size: dialSize,
                            painter: _SmoothArcPainter(
                              progress: animatedNorm,
                              accentColor: accent,
                              trackColor: widget.isPrimaryHero
                                  ? Colors.white.withValues(alpha: 0.78)
                                  : SkillOraColors.clayTrack,
                              strokeWidth: widget.isPrimaryHero ? 15.0 : 11.5,
                              showKnob: widget.interactive,
                              isDragging: _dragging,
                            ),
                          );
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '$_value%',
                          style: TextStyle(
                            fontSize: widget.isPrimaryHero ? 26 : 21,
                            fontWeight: FontWeight.w900,
                            color: accent,
                            letterSpacing: -0.6,
                            height: 1.0,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );

              if (!widget.interactive) return paintedDial;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) {
                  final next =
                      _computePercent(d.localPosition, dialSize, isDrag: false);
                  HapticFeedback.lightImpact();
                  SoundFx.tap();
                  _applyValue(next, commit: true);
                },
                onPanStart: (d) {
                  setState(() => _dragging = true);
                  final next =
                      _computePercent(d.localPosition, dialSize, isDrag: true);
                  _applyValue(next, commit: false);
                },
                onPanUpdate: (d) {
                  final next =
                      _computePercent(d.localPosition, dialSize, isDrag: true);
                  _applyValue(next, commit: false);
                },
                onPanEnd: (_) {
                  setState(() => _dragging = false);
                  widget.onProgressCommitted(_value);
                },
                onPanCancel: () {
                  setState(() => _dragging = false);
                  widget.onProgressCommitted(_value);
                },
                child: paintedDial,
              );
            },
          ),
          const SizedBox(height: 6),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(SkillOraRadii.sm),
              onTap: widget.interactive ? widget.onTapLabel : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  widget.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: widget.isPrimaryHero ? 15.5 : 13.5,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    color: SkillOraColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (!widget.interactive && widget.onTapCard != null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          SoundFx.cardTap();
          widget.onTapCard!();
        },
        child: card,
      );
    }
    return card;
  }
}

class _SmoothArcPainter extends CustomPainter {
  _SmoothArcPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.strokeWidth,
    required this.showKnob,
    required this.isDragging,
  });

  final double progress;
  final Color accentColor;
  final Color trackColor;
  final double strokeWidth;
  final bool showKnob;
  final bool isDragging;

  static const double _startAngle = 5 * math.pi / 6;
  static const double _sweepTotal = 4 * math.pi / 3;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.54);
    final maxR = math.min(size.width / 2, size.height * 0.50) - strokeWidth;
    final radius = math.max(26.0, maxR);
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (progress > 0.01) {
      canvas.drawCircle(
        center,
        radius - strokeWidth * 0.4,
        Paint()
          ..shader = RadialGradient(
            colors: [
              accentColor.withValues(alpha: 0.11 * progress),
              accentColor.withValues(alpha: 0.0),
            ],
          ).createShader(rect),
      );
    }

    canvas.drawArc(
      rect,
      _startAngle,
      _sweepTotal,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    if (progress > 0.005) {
      final sweep = _sweepTotal * progress;
      final shader = SweepGradient(
        center: Alignment.center,
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [
          SkillOraColors.primary,
          accentColor,
          const Color(0xFF8CC5FF),
          SkillOraColors.primary,
        ],
      ).createShader(rect);

      canvas.drawArc(
        rect,
        _startAngle,
        sweep,
        false,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }

    if (showKnob) {
      final endAngle = _startAngle + _sweepTotal * progress;
      final arcDot = Offset(
        center.dx + math.cos(endAngle) * radius,
        center.dy + math.sin(endAngle) * radius,
      );
      canvas.drawCircle(
        arcDot,
        isDragging ? 9.5 : 7.5,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        arcDot,
        isDragging ? 6.0 : 4.6,
        Paint()..color = accentColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothArcPainter old) =>
      old.progress != progress ||
      old.accentColor != accentColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth ||
      old.showKnob != showKnob ||
      old.isDragging != isDragging;
}
