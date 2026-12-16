import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../domain/models/screen_time_impact.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/progress_ring.dart';
import '../widgets/onboarding_motion.dart';

/// Page 1: Minimal prompt asking daily wasted phone time and age.
class ScreenTimeInputPage extends StatefulWidget {
  const ScreenTimeInputPage({
    super.key,
    required this.dailyWasteMinutes,
    required this.ageCtrl,
    required this.shake,
    required this.onWasteMinutesChanged,
    required this.onAgeChanged,
    required this.onNext,
    required this.onBlocked,
  });

  final int dailyWasteMinutes;
  final TextEditingController ageCtrl;
  final ShakeController shake;
  final ValueChanged<int> onWasteMinutesChanged;
  final VoidCallback onAgeChanged;
  final VoidCallback onNext;
  final VoidCallback onBlocked;

  @override
  State<ScreenTimeInputPage> createState() => _ScreenTimeInputPageState();
}

class _ScreenTimeInputPageState extends State<ScreenTimeInputPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dragPulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  bool _isDragging = false;

  int? get _parsedAge => int.tryParse(widget.ageCtrl.text.trim());

  bool get _hasValidAge {
    final a = _parsedAge;
    return a != null &&
        a >= ScreenTimeImpact.minAge &&
        a <= ScreenTimeImpact.maxAge;
  }

  @override
  void dispose() {
    _dragPulse.dispose();
    super.dispose();
  }

  void _stepAge(int delta) {
    HapticFeedback.selectionClick();
    final current = _parsedAge;
    final next = current == null
        ? ScreenTimeImpact.minAge
        : (current + delta).clamp(
            ScreenTimeImpact.minAge,
            ScreenTimeImpact.maxAge,
          );
    final text = next.toString();
    widget.ageCtrl.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.onAgeChanged();
  }

  void _setDragging(bool dragging) {
    if (_isDragging == dragging) return;
    setState(() => _isDragging = dragging);
    if (dragging) {
      _dragPulse.forward();
    } else {
      _dragPulse.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid = _hasValidAge && widget.dailyWasteMinutes > 0;
    final selectedLabel =
        '${ScreenTimeImpact.formatDailyDuration(widget.dailyWasteMinutes)} / day';

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StaggeredFadeSlide(
                  delayMs: 30,
                  pop: true,
                  child: Center(
                    child: PulseRings(
                      size: 76,
                      child: Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: SkillOraColors.primarySoft,
                          border: Border.all(
                            color: SkillOraColors.primaryMuted,
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.phonelink_erase_rounded,
                          size: 24,
                          color: SkillOraColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                StaggeredFadeSlide(
                  delayMs: 90,
                  child: Text(
                    'How much time goes to your phone?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1.15,
                      color: SkillOraColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                StaggeredFadeSlide(
                  delayMs: 140,
                  child: AnimatedBuilder(
                    animation: _dragPulse,
                    builder: (context, child) {
                      final glow = _dragPulse.value;
                      return Container(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        decoration: BoxDecoration(
                          color: SkillOraColors.claySurface,
                          borderRadius:
                              BorderRadius.circular(SkillOraRadii.lg),
                          border: Border.all(
                            color: Color.lerp(
                              SkillOraColors.border,
                              SkillOraColors.primary,
                              0.2 + 0.65 * glow,
                            )!,
                            width: 1.2 + 0.6 * glow,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color.lerp(
                                SkillOraColors.clayShadow
                                    .withValues(alpha: 0.16),
                                SkillOraColors.primary
                                    .withValues(alpha: 0.22),
                                glow,
                              )!,
                              blurRadius: 16 + 8 * glow,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: child,
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            end: widget.dailyWasteMinutes
                                .clamp(
                                  30,
                                  ScreenTimeImpact.maxDailyWasteMinutes,
                                )
                                .toDouble(),
                          ),
                          duration: const Duration(milliseconds: 140),
                          curve: Curves.easeOutCubic,
                          builder: (context, animVal, _) {
                            return SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: SkillOraColors.primary,
                                inactiveTrackColor: SkillOraColors.clayTrack,
                                thumbColor: SkillOraColors.primary,
                                overlayColor: SkillOraColors.primary
                                    .withValues(alpha: 0.16),
                                trackHeight: _isDragging ? 9 : 7,
                                thumbShape: RoundSliderThumbShape(
                                  enabledThumbRadius: _isDragging ? 13 : 11,
                                  elevation: _isDragging ? 5 : 2,
                                ),
                                overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 22,
                                ),
                              ),
                              child: Slider(
                                key: const ValueKey('waste_minutes_slider'),
                                min: 30,
                                max: ScreenTimeImpact.maxDailyWasteMinutes
                                    .toDouble(),
                                divisions: 23,
                                value: animVal.clamp(
                                  30.0,
                                  ScreenTimeImpact.maxDailyWasteMinutes
                                      .toDouble(),
                                ),
                                onChangeStart: (_) => _setDragging(true),
                                onChangeEnd: (_) => _setDragging(false),
                                onChanged: (v) {
                                  final rounded = ((v / 30).round() * 30).clamp(
                                    30,
                                    ScreenTimeImpact.maxDailyWasteMinutes,
                                  );
                                  if (rounded != widget.dailyWasteMinutes) {
                                    HapticFeedback.selectionClick();
                                    widget.onWasteMinutesChanged(rounded);
                                  }
                                },
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                        Center(
                          child: AnimatedScale(
                            scale: _isDragging ? 1.08 : 1.0,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutBack,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: _isDragging
                                    ? SkillOraColors.primary
                                    : SkillOraColors.primarySoft,
                                borderRadius:
                                    BorderRadius.circular(SkillOraRadii.pill),
                                border: Border.all(
                                  color: _isDragging
                                      ? SkillOraColors.primary
                                      : SkillOraColors.primaryMuted,
                                ),
                              ),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 160),
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(
                                  scale: anim,
                                  child: FadeTransition(
                                    opacity: anim,
                                    child: child,
                                  ),
                                ),
                                child: Text(
                                  selectedLabel,
                                  key: ValueKey(
                                    '$selectedLabel-$_isDragging',
                                  ),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: _isDragging
                                        ? Colors.white
                                        : SkillOraColors.primary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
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
                const SizedBox(height: 12),
                StaggeredFadeSlide(
                  delayMs: 200,
                  child: Shake(
                    controller: widget.shake,
                    child: _ClayInputCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              _StepperSquareButton(
                                icon: Icons.remove_rounded,
                                tooltip: 'Decrease age',
                                onTap: () => _stepAge(-1),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  key: const ValueKey('onboarding_age_field'),
                                  controller: widget.ageCtrl,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.done,
                                  textAlign: TextAlign.center,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(3),
                                  ],
                                  onChanged: (_) => widget.onAgeChanged(),
                                  onSubmitted: (_) => valid
                                      ? widget.onNext()
                                      : widget.onBlocked(),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Age (years)',
                                    suffixIcon: AnimatedScale(
                                      scale: _hasValidAge ? 1.0 : 0.0,
                                      duration:
                                          const Duration(milliseconds: 220),
                                      curve: Curves.easeOutBack,
                                      child: Icon(
                                        Icons.check_circle_rounded,
                                        color: SkillOraColors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              _StepperSquareButton(
                                icon: Icons.add_rounded,
                                tooltip: 'Increase age',
                                onTap: () => _stepAge(1),
                              ),
                            ],
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            child: _hasValidAge
                                ? Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Text(
                                      'Age is okay',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: SkillOraColors.primary,
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: OnboardingCta(
            label: 'See My Life Impact',
            icon: Icons.insights_rounded,
            ready: valid,
            onPressed: widget.onNext,
            onBlocked: widget.onBlocked,
          ),
        ),
      ],
    );
  }
}

/// Page 2: Minimal highlighted cards showing time wasted vs life saved.
class ScreenTimeImpactPage extends StatefulWidget {
  const ScreenTimeImpactPage({
    super.key,
    required this.impact,
    required this.onAdjustInputs,
    required this.onNext,
    required this.onBlocked,
  });

  final ScreenTimeImpact impact;
  final VoidCallback onAdjustInputs;
  final VoidCallback onNext;
  final VoidCallback onBlocked;

  @override
  State<ScreenTimeImpactPage> createState() => _ScreenTimeImpactPageState();
}

class _ScreenTimeImpactPageState extends State<ScreenTimeImpactPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _glowCtrl.stop();
      _glowCtrl.value = 0.5;
    } else if (!_glowCtrl.isAnimating) {
      _glowCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final impact = widget.impact;
    final fmt = NumberFormat('#,###');
    final wastedHeadline =
        ScreenTimeImpact.formatHeadlineDuration(impact.alreadyWastedHours);
    final savedDailyHeadline =
        ScreenTimeImpact.formatDailyHoursSaved(impact.savedMinutesPerDay);

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 28).clamp(0.0, 1200.0),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StaggeredFadeSlide(
                      delayMs: 40,
                      pop: true,
                      child: AnimatedBuilder(
                        animation: _glowCtrl,
                        builder: (context, child) {
                          final pulse = _glowCtrl.value;
                          return Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFFFF6F3),
                                  Color(0xFFFFEBE5),
                                ],
                              ),
                              borderRadius:
                                  BorderRadius.circular(SkillOraRadii.xl),
                              border: Border.all(
                                color: const Color(0xFFEA9C87),
                                width: 1.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFD95338).withValues(
                                    alpha: 0.11 + 0.06 * pulse,
                                  ),
                                  blurRadius: 20 + 6 * pulse,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: child,
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD94F30),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: const Icon(
                                    Icons.hourglass_bottom_rounded,
                                    size: 21,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'TIME ALREADY WASTED',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: Color(0xFF9E331D),
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: widget.onAdjustInputs,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Edit',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              wastedHeadline,
                              key: const ValueKey('wasted_headline_text'),
                              style: const TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.1,
                                height: 1.05,
                                color: Color(0xFFB53D25),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 12),
                            _StatBadge(
                              text:
                                  '${fmt.format(impact.alreadyWastedHours.round())} hours lost',
                              bg: const Color(0xFFFFDDD4),
                              fg: const Color(0xFF8F2914),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    StaggeredFadeSlide(
                      delayMs: 140,
                      pop: true,
                      child: AnimatedBuilder(
                        animation: _glowCtrl,
                        builder: (context, child) {
                          final pulse = _glowCtrl.value;
                          return Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFDCF0FF),
                                  Color(0xFFF3F9FF),
                                ],
                              ),
                              borderRadius:
                                  BorderRadius.circular(SkillOraRadii.xl),
                              border: Border.all(
                                color: SkillOraColors.primary,
                                width: 2.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: SkillOraColors.primary.withValues(
                                    alpha: 0.18 + 0.12 * pulse,
                                  ),
                                  blurRadius: 24 + 8 * pulse,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: child,
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: SkillOraColors.primary,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: const Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 21,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'HOURS YOU CAN SAVE A DAY',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: SkillOraColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              savedDailyHeadline,
                              key: const ValueKey('saved_headline_text'),
                              style: TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.2,
                                height: 1.05,
                                color: SkillOraColors.primary,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _StatBadge(
                                  text:
                                      '${fmt.format(impact.savedHoursPerYear.round())} hours / year',
                                  bg: SkillOraColors.primarySoft,
                                  fg: SkillOraColors.secondary,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: OnboardingCta(
            label: 'Reclaim My Time',
            icon: Icons.arrow_forward_rounded,
            ready: true,
            onPressed: widget.onNext,
            onBlocked: widget.onBlocked,
          ),
        ),
      ],
    );
  }
}

class _ClayInputCard extends StatelessWidget {
  const _ClayInputCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SkillOraColors.claySurface,
        borderRadius: BorderRadius.circular(SkillOraRadii.lg),
        border: Border.all(color: SkillOraColors.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: SkillOraColors.clayShadow.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _StepperSquareButton extends StatelessWidget {
  const _StepperSquareButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PressableScale(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: SkillOraColors.surfaceAlt,
            borderRadius: BorderRadius.circular(SkillOraRadii.md),
            border: Border.all(color: SkillOraColors.border, width: 1.2),
          ),
          child: Icon(icon, color: SkillOraColors.primary, size: 22),
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.text,
    required this.bg,
    required this.fg,
  });

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SkillOraRadii.pill),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: fg,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
