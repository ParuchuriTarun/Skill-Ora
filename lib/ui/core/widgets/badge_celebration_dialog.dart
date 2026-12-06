import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/sound_fx.dart';
import '../../../domain/models/customization.dart';
import '../app_theme.dart';
import 'clay_widgets.dart';
import 'skill_badge_emblem.dart';

/// Displays an animated celebratory modal when the user earns or inspects a
/// badge, showcasing the badge's own custom shape and design alongside a long
/// native phone vibration and celebratory sound effect.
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

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _BadgeCelebrationDialog(
      badge: badge,
      isNewUnlock: isNewUnlock,
    ),
  );
}

class _BadgeCelebrationDialog extends StatelessWidget {
  const _BadgeCelebrationDialog({
    required this.badge,
    required this.isNewUnlock,
  });

  final SkillBadge badge;
  final bool isNewUnlock;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.86, end: 1.0),
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) => Transform.scale(
          scale: scale,
          child: child,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          decoration: clayBoxDecoration(radius: 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: badge.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badge.icon, size: 15, color: badge.color),
                    const SizedBox(width: 6),
                    Text(
                      isNewUnlock ? 'BADGE UNLOCKED!' : 'EARNED BADGE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: badge.color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 164,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            badge.color.withValues(alpha: 0.24),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.72, end: 1.0),
                      duration: const Duration(milliseconds: 480),
                      curve: Curves.elasticOut,
                      builder: (context, popScale, child) => Transform.scale(
                        scale: popScale,
                        child: child,
                      ),
                      child: SkillBadgeEmblem(
                        badge: badge,
                        size: 132,
                        unlocked: true,
                        showShine: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${badge.title} Badge',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: SkillOraColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                badge.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SkillOraColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    SoundFx.tap();
                    Navigator.of(context).pop();
                  },
                  child: Text(isNewUnlock ? 'Awesome!' : 'Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
