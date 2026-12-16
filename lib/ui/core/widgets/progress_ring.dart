import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/sound_fx.dart';
import '../app_theme.dart';
import 'clay_widgets.dart';

/// Smoothly animated circular progress ring wrapped in a RepaintBoundary for 60fps performance.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    this.color,
    this.trackColor,
    this.size = 88,
    this.strokeWidth = 8,
    this.child,
  });

  final double progress;
  final Color? color;
  final Color? trackColor;
  final double size;
  final double strokeWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final target = progress.clamp(0.0, 1.0);
    final activeColor = color ?? SkillOraColors.primary;
    final bgTrack = trackColor ?? SkillOraColors.surfaceAlt;
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: target),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (context, animatedValue, _) {
            return Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size.square(size),
                  painter: _RingPainter(
                    progress: animatedValue,
                    color: activeColor,
                    trackColor: bgTrack,
                    strokeWidth: strokeWidth,
                  ),
                ),
                ?child,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.005) {
      final activePaint = Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final sweep = 2 * math.pi * progress;
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(rect, -math.pi / 2, sweep, false, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color;
}

/// Smoothly animated linear progress bar.
class LinearProgressBar extends StatelessWidget {
  const LinearProgressBar({
    super.key,
    required this.value,
    this.color,
    this.height = 8,
  });

  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0.0, 1.0);
    final fillColor = color ?? SkillOraColors.primary;
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: SkillOraColors.surfaceAlt,
        borderRadius: BorderRadius.circular(height),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: target),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder: (context, animated, _) {
            return FractionallySizedBox(
              widthFactor: animated,
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Smoothly fades in network thumbnails with a calm placeholder & fallback icon.
class SmoothNetworkImage extends StatelessWidget {
  const SmoothNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.fallbackIcon = Icons.play_circle_outline_rounded,
    this.fallbackIconSize = 36,
  });

  final String url;
  final BoxFit fit;
  final IconData fallbackIcon;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return Container(
        color: SkillOraColors.surfaceAlt,
        child: Icon(
          fallbackIcon,
          size: fallbackIconSize,
          color: SkillOraColors.textTertiary,
        ),
      );
    }

    return Image.network(
      url,
      fit: fit,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0.0 : 1.0,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          child: Container(
            color: SkillOraColors.surfaceAlt,
            child: child,
          ),
        );
      },
      errorBuilder: (_, _, _) => Container(
        color: SkillOraColors.surfaceAlt,
        child: Icon(
          fallbackIcon,
          size: fallbackIconSize,
          color: SkillOraColors.textTertiary,
        ),
      ),
    );
  }
}

/// Constrains page content width on large/tablet screens for balanced readability.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: child,
      ),
    );
  }
}

/// Tactile microinteraction wrapper with scale feedback on press.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.haptic = false,
    this.sound = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;
  final bool sound;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              if (widget.haptic) {
                HapticFeedback.selectionClick();
              }
              if (widget.sound) {
                SoundFx.tap();
              }
              widget.onTap?.call();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Claymorphism grouped list container with soft surface elevation.
class GroupedListContainer extends StatelessWidget {
  const GroupedListContainer({
    super.key,
    required this.children,
    this.radius = 24,
  });

  final List<Widget> children;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: clayBoxDecoration(radius: radius),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: SkillOraColors.border.withValues(alpha: 0.65),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.filled = false,
    this.icon,
  });

  final String label;
  final bool filled;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = filled ? SkillOraColors.primary : SkillOraColors.surfaceAlt;
    final fg = filled ? Colors.white : SkillOraColors.textPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SkillOraRadii.pill),
        border: Border.all(
          color: filled ? SkillOraColors.primary : SkillOraColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: SkillOraColors.textPrimary,
                    ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: SkillOraColors.textSecondary,
                      ),
                ),
              ],
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

class FloatingNavItem {
  const FloatingNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Detached Claymorphism floating bottom navigation bar kept separate from
/// page content with a crisp light border, non-clipping sliding capsule on
/// first/last tabs, Earshot sound feedback, and an unclipped animated side
/// action slot beside the panel for tabs like Learn.
class FloatingBottomPanel extends StatelessWidget {
  const FloatingBottomPanel({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
    this.sideAction,
  });

  final int currentIndex;
  final List<FloatingNavItem> items;
  final ValueChanged<int> onTap;
  final Widget? sideAction;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final safeIndex = currentIndex.clamp(0, items.length - 1);

    final capsuleDecoration = clayBoxDecoration(radius: 32).copyWith(
      border: Border.all(
        color: SkillOraColors.isDark
            ? const Color(0xFF2B4166)
            : const Color(0xFFB7D0EE),
        width: 1.6,
      ),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 7,
                    ),
                    decoration: capsuleDecoration,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final slotWidth = constraints.maxWidth / items.length;
                        final pillWidth = math.max(0.0, slotWidth - 4);
                        return SizedBox(
                          height: 48,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                left: safeIndex * slotWidth + 2,
                                top: 2,
                                width: pillWidth,
                                height: 44,
                                child: DecoratedBox(
                                  decoration: clayBoxDecoration(
                                    active: true,
                                    radius: 22,
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: List.generate(items.length, (i) {
                                  final item = items[i];
                                  final selected = i == safeIndex;
                                  return Expanded(
                                    child: Semantics(
                                      label: item.label,
                                      selected: selected,
                                      button: true,
                                      child: Tooltip(
                                        message: item.label,
                                        child: PressableScale(
                                          haptic: true,
                                          sound: false,
                                          onTap: () {
                                            SoundFx.switchTab();
                                            onTap(i);
                                          },
                                          child: SizedBox(
                                            height: 48,
                                            child: Center(
                                              child: AnimatedScale(
                                                scale: selected ? 1.12 : 1.0,
                                                duration: const Duration(
                                                  milliseconds: 240,
                                                ),
                                                curve: Curves.easeOutCubic,
                                                child: Icon(
                                                  selected
                                                      ? item.selectedIcon
                                                      : item.icon,
                                                  size: 24,
                                                  color: selected
                                                      ? Colors.white
                                                      : SkillOraColors
                                                          .textSecondary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  clipBehavior: Clip.none,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.72, end: 1.0)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: sideAction == null
                        ? const SizedBox.shrink(
                            key: ValueKey('no-side-action'),
                          )
                        : Container(
                            key: ValueKey(sideAction!.key ?? 'side-action-dock'),
                            margin: const EdgeInsets.only(left: 12),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: SkillOraColors.isDark
                                    ? const Color(0xFF2B4166)
                                    : const Color(0xFFB7D0EE),
                                width: 1.6,
                              ),
                            ),
                            padding: const EdgeInsets.all(2),
                            child: sideAction!,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
