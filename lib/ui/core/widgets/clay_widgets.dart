import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/sound_fx.dart';
import '../app_theme.dart';

/// Builds a signature Skill Ora Claymorphism BoxDecoration:
/// puffy inflated surface, bright top-left highlight bevel, soft translucent
/// white rim, and layered bottom-right ocean-slate depth shadow.
BoxDecoration clayBoxDecoration({
  Color? color,
  double radius = 26,
  bool active = false,
  bool isCircle = false,
}) {
  final dark = SkillOraColors.isDark;
  final base = color ?? (active ? SkillOraColors.primary : SkillOraColors.claySurface);
  final shape = isCircle ? BoxShape.circle : BoxShape.rectangle;

  if (active) {
    return BoxDecoration(
      shape: shape,
      borderRadius: isCircle ? null : BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(base, Colors.white, dark ? 0.10 : 0.14)!,
          base,
          Color.lerp(base, SkillOraColors.secondary, 0.20)!,
        ],
      ),
      border: Border.all(
        color: Colors.white.withValues(alpha: dark ? 0.22 : 0.45),
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: base.withValues(alpha: dark ? 0.42 : 0.34),
          offset: const Offset(0, 8),
          blurRadius: 18,
        ),
        if (!dark)
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.75),
            offset: const Offset(-3, -3),
            blurRadius: 8,
          ),
      ],
    );
  }

  return BoxDecoration(
    shape: shape,
    borderRadius: isCircle ? null : BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        dark ? Color.lerp(base, Colors.white, 0.06)! : Colors.white,
        base,
      ],
    ),
    border: Border.all(
      color: dark
          ? const Color(0xFF2B4166).withValues(alpha: 0.85)
          : Colors.white.withValues(alpha: 0.92),
      width: 1.8,
    ),
    boxShadow: [
      BoxShadow(
        color: SkillOraColors.clayShadow.withValues(alpha: dark ? 0.55 : 0.28),
        offset: const Offset(6, 9),
        blurRadius: 20,
      ),
      BoxShadow(
        color: dark
            ? const Color(0xFF2B4166).withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.92),
        offset: const Offset(-5, -5),
        blurRadius: 12,
      ),
    ],
  );
}

/// Recessed matte clay track used as the bed for segmented navbars.
BoxDecoration clayRecessedDecoration({double radius = 24}) {
  final dark = SkillOraColors.isDark;
  return BoxDecoration(
    color: SkillOraColors.clayTrack,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: dark
          ? const Color(0xFF293E61).withValues(alpha: 0.85)
          : Colors.white.withValues(alpha: 0.75),
      width: 1.5,
    ),
    boxShadow: [
      BoxShadow(
        color: dark
            ? const Color(0xFF263A5B).withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.8),
        offset: const Offset(2, 3),
        blurRadius: 6,
      ),
      BoxShadow(
        color: SkillOraColors.clayShadow.withValues(alpha: dark ? 0.48 : 0.18),
        offset: const Offset(-2, -2),
        blurRadius: 6,
      ),
    ],
  );
}

/// Displays a centered Claymorphism pop-up dialog (replacing bottom-up sheets)
/// with keyboard-aware padding and smooth scale/fade animation.
Future<T?> showClayPopupDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double maxWidth = 460,
  double maxHeightFraction = 0.86,
  Color? backgroundColor,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, anim, secondaryAnim) {
      final size = MediaQuery.sizeOf(ctx);
      final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 20 + bottomInset),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxWidth,
                maxHeight: (size.height - bottomInset - 48)
                    .clamp(220.0, size.height * maxHeightFraction),
              ),
              child: Material(
                color: backgroundColor ?? SkillOraColors.claySurface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                  side: BorderSide(
                    color: SkillOraColors.isDark
                        ? SkillOraColors.border
                        : Colors.white.withValues(alpha: 0.92),
                    width: 1.6,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: builder(ctx),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, anim, secondaryAnim, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Tactile Claymorphism container with optional squishy press response.
class ClayCard extends StatefulWidget {
  const ClayCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.color,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final VoidCallback? onTap;

  @override
  State<ClayCard> createState() => _ClayCardState();
}

class _ClayCardState extends State<ClayCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      padding: widget.padding,
      decoration: clayBoxDecoration(color: widget.color, radius: widget.radius),
      child: widget.child,
    );

    if (widget.onTap == null) return content;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        SoundFx.cardTap();
        widget.onTap!();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: content,
      ),
    );
  }
}

/// Puffy circular/squircle Claymorphism icon button (top header actions like "+").
class ClayIconButton extends StatefulWidget {
  const ClayIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 42,
    this.iconSize = 22,
    this.primary = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final bool primary;

  @override
  State<ClayIconButton> createState() => _ClayIconButtonState();
}

class _ClayIconButtonState extends State<ClayIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              HapticFeedback.selectionClick();
              SoundFx.tap();
              widget.onTap!();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: clayBoxDecoration(
            active: widget.primary,
            isCircle: true,
          ),
          alignment: Alignment.center,
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color: widget.primary ? Colors.white : SkillOraColors.primary,
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

/// True edge-to-edge Top Panel mirroring FloatingBottomPanel at the bottom:
/// extends cleanly behind the status bar, frames the header + optional
/// segmented switcher inside a single elevated rounded panel, and lets scrolled
/// sections glide cleanly beneath without leaking around or above it.
class ClayPageHeader extends StatelessWidget {
  const ClayPageHeader({
    super.key,
    required this.title,
    this.icon,
    this.leading,
    this.trailing,
    this.bottom,
    this.heroBottom,
    this.scrolled = false,
  });

  final String title;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final Widget? bottom;
  final Widget? heroBottom;
  final bool scrolled;

  @override
  Widget build(BuildContext context) {
    final dark = SkillOraColors.isDark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF1A2945), Color(0xFF111D32)]
              : const [Colors.white, Color(0xFFF3F8FF)],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        border: Border(
          bottom: BorderSide(
            color: scrolled
                ? SkillOraColors.primaryMuted.withValues(alpha: 0.7)
                : (dark
                    ? const Color(0xFF283E63)
                    : Colors.white.withValues(alpha: 0.95)),
            width: 1.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: SkillOraColors.clayShadow
                .withValues(alpha: dark ? 0.50 : (scrolled ? 0.24 : 0.16)),
            offset: const Offset(0, 8),
            blurRadius: 20,
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                12,
                18,
                (bottom != null || heroBottom != null) ? 16 : 14,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (leading != null) ...[
                        leading!,
                        const SizedBox(width: 10),
                      ] else if (icon != null) ...[
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(13),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                const Color(0xFF4CA3F6),
                                SkillOraColors.primary,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: SkillOraColors.primary
                                    .withValues(alpha: 0.28),
                                offset: const Offset(0, 4),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Icon(icon, size: 20, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.left,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.9,
                            height: 1.08,
                            color: SkillOraColors.textPrimary,
                          ),
                        ),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(width: 10),
                        trailing!,
                      ],
                    ],
                  ),
                  if (bottom != null) ...[
                    const SizedBox(height: 14),
                    bottom!,
                  ],
                  if (heroBottom != null) ...[
                    const SizedBox(height: 14),
                    heroBottom!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ClayNavItem {
  const ClayNavItem({
    this.icon,
    required this.label,
  });

  final IconData? icon;
  final String label;
}

/// Smooth zero-cut Claymorphism sliding navbar for switching views without box clutter.
class ClaySegmentedNavbar extends StatelessWidget {
  const ClaySegmentedNavbar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<ClayNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final safeIdx = selectedIndex.clamp(0, items.length - 1);
    final compact = items.length >= 4;

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: clayRecessedDecoration(radius: 24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / items.length;
          final pillWidth = slotWidth > 4 ? slotWidth - 4 : slotWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: safeIdx * slotWidth + 2,
                top: 0,
                width: pillWidth,
                height: 37,
                child: DecoratedBox(
                  decoration: clayBoxDecoration(active: true, radius: 19),
                ),
              ),
              Row(
                children: List.generate(items.length, (i) {
                  final selected = i == safeIdx;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        SoundFx.switchTab();
                        onSelected(i);
                      },
                      child: SizedBox(
                        height: 37,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (items[i].icon != null) ...[
                              Icon(
                                items[i].icon,
                                size: compact ? 15 : 17,
                                color: selected
                                    ? Colors.white
                                    : SkillOraColors.textPrimary,
                              ),
                              SizedBox(width: compact ? 4 : 6),
                            ],
                            Flexible(
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: TextStyle(
                                  fontSize: compact ? 12 : 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : SkillOraColors.textPrimary,
                                ),
                                child: Text(
                                  items[i].label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}
