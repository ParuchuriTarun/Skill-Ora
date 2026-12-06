import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../domain/models/country.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/progress_ring.dart';
import '../widgets/goal_tag_input.dart';
import '../widgets/onboarding_motion.dart';
import 'country_step_page.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onCompleted,
  });

  final Future<void> Function(UserProfile profile) onCompleted;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // Page order: 0 country, 1 phone, 2 name, 3 Splashy intro, 4 goals & order.
  static const _totalPages = 5;

  final PageController _pageCtrl = PageController();
  int _pageIndex = 0;

  late final Country? _suggestedCountry;
  Country? _country;

  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final SplashyController _nameSplashy = SplashyController();
  final TextEditingController _goalInputCtrl = TextEditingController();
  final FocusNode _goalFocus = FocusNode();
  final SplashyController _introSplashy = SplashyController();
  final SplashyController _goalSplashy = SplashyController();
  final List<String> _goals = [];
  String? _goalNotice;
  static const _maxGoals = 10;
  static const _maxGoalLength = 40;

  final ShakeController _countryShake = ShakeController();
  final ShakeController _phoneShake = ShakeController();
  final ShakeController _nameShake = ShakeController();
  final ShakeController _introShake = ShakeController();
  final ShakeController _goalShake = ShakeController();

  int _selectedIntroCard = -1;
  final Set<int> _exploredCards = {};
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // Only a suggestion: the user still has to tap it on the country page.
    final localeCountry =
        WidgetsBinding.instance.platformDispatcher.locale.countryCode;
    _suggestedCountry = countryByIso(localeCountry) ?? countryByIso('IN');
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _goalInputCtrl.dispose();
    _goalFocus.dispose();
    super.dispose();
  }

  void _goToPage(int next) {
    if (next < 0 || next >= _totalPages) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    setState(() => _pageIndex = next);
    _pageCtrl.animateToPage(
      next,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finishOnboarding() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    HapticFeedback.mediumImpact();

    _commitPendingGoal();
    final cleanDigits = _phoneCtrl.text.trim();
    final dial = _country?.dialCode ?? '';
    final fullPhone =
        cleanDigits.isEmpty ? '' : '$dial $cleanDigits'.trim();
    final profile = UserProfile(
      onboardingCompleted: true,
      countryIso: _country?.iso ?? '',
      phoneNumber: fullPhone,
      name: _nameCtrl.text.trim(),
      // Goals never contain commas (comma splits tags), so this round-trips.
      goal: _goals.join(', '),
      goalCloseness: 0,
      goalProgresses: {
        for (final g in _goals) g: 0,
      },
    );
    await widget.onCompleted(profile);
  }

  bool get _canProceedFromCurrent {
    switch (_pageIndex) {
      case 0:
        return _country != null;
      case 1:
        final digits = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
        return digits.length >= 7;
      case 2:
        return _nameCtrl.text.trim().isNotEmpty;
      case 3:
        return _exploredCards.length >= 3;
      case 4:
        return _goals.isNotEmpty || _goalInputCtrl.text.trim().isNotEmpty;
      default:
        return true;
    }
  }

  /// Moves forward if the current page is complete, otherwise nudges the user
  /// by shaking the field that needs attention.
  void _tryNext() {
    if (_canProceedFromCurrent) {
      if (_pageIndex == _totalPages - 1) {
        _finishOnboarding();
        return;
      }
      _goToPage(_pageIndex + 1);
      return;
    }
    _blocked();
  }

  void _blocked() {
    HapticFeedback.heavyImpact();
    switch (_pageIndex) {
      case 0:
        _countryShake.shake();
      case 1:
        _phoneShake.shake();
      case 2:
        _nameShake.shake();
      case 3:
        _introShake.shake();
        _introSplashy.nudge();
      case 4:
        _goalShake.shake();
    }
  }

  // ── Goal tags ──────────────────────────────────────────────────────────

  bool _hasGoal(String g) =>
      _goals.any((e) => e.toLowerCase() == g.toLowerCase());

  /// Adds each non-empty, non-duplicate goal (up to the limit) and gives
  /// feedback: Splashy cheers on success, the field shakes otherwise.
  void _addGoals(Iterable<String> parts) {
    var added = 0;
    String? notice;
    for (final raw in parts) {
      var g = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (g.isEmpty) continue;
      if (g.length > _maxGoalLength) g = g.substring(0, _maxGoalLength).trim();
      if (_hasGoal(g)) {
        notice = '"$g" is already added';
        continue;
      }
      if (_goals.length >= _maxGoals) {
        notice = 'You can keep up to $_maxGoals goals';
        break;
      }
      _goals.add(g);
      added++;
    }
    setState(() => _goalNotice = notice);
    if (added > 0) {
      HapticFeedback.selectionClick();
      _goalSplashy.cheer(
        added == 1 ? 'Goal #${_goals.length}!' : '$added goals added!',
      );
    } else if (notice != null) {
      HapticFeedback.heavyImpact();
      _goalShake.shake();
    }
  }

  /// Turns whatever is typed (and not yet a tag) into a goal.
  void _commitPendingGoal() {
    final pending = _goalInputCtrl.text;
    if (pending.trim().isEmpty) return;
    _goalInputCtrl.clear();
    _addGoals(pending.split(RegExp(r'[,\n]')));
  }

  void _onGoalInputChanged(String text) {
    _goalSplashy.nudge();
    if (text.contains(',') || text.contains('\n')) {
      // A comma or Enter finishes a tag; the rest stays as the next one.
      final parts = text.split(RegExp(r'[,\n]'));
      final remainder = parts.removeLast().trimLeft();
      _goalInputCtrl.value = TextEditingValue(
        text: remainder,
        selection: TextSelection.collapsed(offset: remainder.length),
      );
      _addGoals(parts);
    } else {
      setState(() => _goalNotice = null);
    }
  }

  void _removeGoal(String g) {
    HapticFeedback.selectionClick();
    _goalSplashy.nudge();
    setState(() {
      _goals.remove(g);
      _goalNotice = null;
    });
  }

  void _removeLastGoal() {
    if (_goals.isEmpty) return;
    _removeGoal(_goals.last);
  }

  void _toggleSuggestion(String g) {
    if (_hasGoal(g)) {
      _removeGoal(_goals.firstWhere((e) => e.toLowerCase() == g.toLowerCase()));
    } else {
      _addGoals([g]);
    }
  }

  void _reorderGoals(int oldIndex, int newIndex) {
    HapticFeedback.selectionClick();
    setState(() {
      reorderGoalList(_goals, oldIndex, newIndex);
      _goalNotice = null;
    });
  }

  void _onSelectIntroCard(int idx) {
    HapticFeedback.selectionClick();
    final newlyRead = !_exploredCards.contains(idx);
    setState(() {
      _selectedIntroCard = _selectedIntroCard == idx ? -1 : idx;
      _exploredCards.add(idx);
    });
    if (newlyRead) {
      if (_exploredCards.length >= 3) {
        _introSplashy.cheer('All 3 read!');
      } else {
        _introSplashy.cheer('${_exploredCards.length}/3 read!');
      }
    } else {
      _introSplashy.nudge();
    }
  }

  @override
  Widget build(BuildContext context) {
    final country = _country;

    return PopScope(
      canPop: _pageIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goToPage(_pageIndex - 1);
      },
      child: Scaffold(
        backgroundColor: SkillOraColors.bg,
        body: SafeArea(
          child: ResponsiveBody(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: PageView(
                    controller: _pageCtrl,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      ParallaxPage(
                        controller: _pageCtrl,
                        index: 0,
                        child: CountryStepPage(
                          selected: country,
                          shake: _countryShake,
                          onSelected: (c) => setState(() => _country = c),
                          onNext: _tryNext,
                          onBlocked: _blocked,
                        ),
                      ),
                      ParallaxPage(
                        controller: _pageCtrl,
                        index: 1,
                        child: _PhoneStepPage(
                          // Page 1 is unreachable without a country, but
                          // fall back to the suggestion defensively.
                          country: country ??
                              _suggestedCountry ??
                              kCountries.first,
                          phoneCtrl: _phoneCtrl,
                          shake: _phoneShake,
                          onChangeCountry: () => _goToPage(0),
                          onChanged: () => setState(() {}),
                          onNext: _tryNext,
                          onBlocked: _blocked,
                        ),
                      ),
                      ParallaxPage(
                        controller: _pageCtrl,
                        index: 2,
                        child: _NameStepPage(
                          nameCtrl: _nameCtrl,
                          splashy: _nameSplashy,
                          shake: _nameShake,
                          onChanged: () {
                            final wasEmpty = _nameCtrl.text.trim().length == 1;
                            if (wasEmpty) {
                              _nameSplashy.wave();
                            } else {
                              _nameSplashy.nudge();
                            }
                            setState(() {});
                          },
                          onNext: _tryNext,
                          onBlocked: _blocked,
                        ),
                      ),
                      ParallaxPage(
                        controller: _pageCtrl,
                        index: 3,
                        child: _SplashyIntroPage(
                          userName: _nameCtrl.text.trim(),
                          selectedCard: _selectedIntroCard,
                          explored: _exploredCards,
                          splashy: _introSplashy,
                          shake: _introShake,
                          onSelectCard: _onSelectIntroCard,
                          onNext: _tryNext,
                          onBlocked: _blocked,
                        ),
                      ),
                      ParallaxPage(
                        controller: _pageCtrl,
                        index: 4,
                        child: _GoalsStepPage(
                          userName: _nameCtrl.text.trim(),
                          goals: List.unmodifiable(_goals),
                          inputCtrl: _goalInputCtrl,
                          focusNode: _goalFocus,
                          splashy: _goalSplashy,
                          shake: _goalShake,
                          notice: _goalNotice,
                          maxGoals: _maxGoals,
                          ready: _canProceedFromCurrent,
                          submitting: _submitting,
                          onInputChanged: _onGoalInputChanged,
                          onCommit: _commitPendingGoal,
                          onRemove: _removeGoal,
                          onRemoveLast: _removeLastGoal,
                          onReorder: _reorderGoals,
                          onToggleSuggestion: _toggleSuggestion,
                          onNext: _tryNext,
                          onBlocked: _blocked,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(scale: anim, child: child),
              ),
              child: _pageIndex > 0
                  ? IconButton(
                      key: const ValueKey('back'),
                      tooltip: 'Back',
                      onPressed: () => _goToPage(_pageIndex - 1),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: SkillOraColors.textPrimary,
                      ),
                    )
                  : const SizedBox.shrink(key: ValueKey('no-back')),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_totalPages, (i) {
                final active = i == _pageIndex;
                final passed = i < _pageIndex;
                return Semantics(
                  button: passed,
                  label: passed
                      ? 'Go back to step ${i + 1}'
                      : 'Step ${i + 1} of $_totalPages',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: passed ? () => _goToPage(i) : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 16,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutBack,
                        width: active ? 28 : 10,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? SkillOraColors.primary
                              : (passed
                                  ? SkillOraColors.primaryMuted
                                  : SkillOraColors.surfaceAlt),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: active || passed
                                ? SkillOraColors.primary
                                : SkillOraColors.border,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          SizedBox(
            width: 44,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.5),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                '${_pageIndex + 1}/$_totalPages',
                key: ValueKey(_pageIndex),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: SkillOraColors.textSecondary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Page 2: Phone Number ───────────────────────────────────────────────────

class _PhoneStepPage extends StatelessWidget {
  const _PhoneStepPage({
    required this.country,
    required this.phoneCtrl,
    required this.shake,
    required this.onChangeCountry,
    required this.onChanged,
    required this.onNext,
    required this.onBlocked,
  });

  final Country country;
  final TextEditingController phoneCtrl;
  final ShakeController shake;
  final VoidCallback onChangeCountry;
  final VoidCallback onChanged;
  final VoidCallback onNext;
  final VoidCallback onBlocked;

  static const _minDigits = 7;

  @override
  Widget build(BuildContext context) {
    final digits = phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final valid = digits.length >= _minDigits;

    return _StepScrollShell(
      bottomAction: OnboardingCta(
        label: 'Continue',
        icon: Icons.arrow_forward_rounded,
        ready: valid,
        onPressed: onNext,
        onBlocked: onBlocked,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StaggeredFadeSlide(
            delayMs: 40,
            pop: true,
            child: Center(
              child: PulseRings(
                size: 124,
                child: Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: SkillOraColors.surfaceAlt,
                    border: Border.all(color: SkillOraColors.border, width: 1.4),
                  ),
                  child: Text(country.flag, style: const TextStyle(fontSize: 38)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const StaggeredFadeSlide(
            delayMs: 120,
            child: Text(
              'Enter your phone number',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                color: SkillOraColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 22),
          StaggeredFadeSlide(
            delayMs: 200,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CountryPill(country: country, onTap: onChangeCountry),
                const SizedBox(height: 12),
                Shake(
                  controller: shake,
                  child: TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9\s-]')),
                    ],
                    onChanged: (_) => onChanged(),
                    onSubmitted: (_) => valid ? onNext() : onBlocked(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 14, right: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(country.flag,
                                style: const TextStyle(fontSize: 20)),
                            const SizedBox(width: 6),
                            Text(
                              country.dialCode,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: SkillOraColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      suffixIcon: AnimatedScale(
                        scale: valid ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutBack,
                        child: const Icon(
                          Icons.check_circle_rounded,
                          color: SkillOraColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: valid
                        ? SkillOraColors.primary
                        : SkillOraColors.textTertiary,
                    fontWeight: valid ? FontWeight.w600 : FontWeight.w400,
                  ),
                  child: Text(
                    valid
                        ? 'Looks good! Stored locally on your device.'
                        : 'Enter at least $_minDigits digits to continue (${digits.length}/$_minDigits).',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows the chosen country and lets the user jump back to change it.
class _CountryPill extends StatelessWidget {
  const _CountryPill({required this.country, required this.onTap});

  final Country country;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Country: ${country.name}. Tap to change.',
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: SkillOraColors.primarySoft,
            borderRadius: BorderRadius.circular(SkillOraRadii.md),
            border: Border.all(color: SkillOraColors.primaryMuted),
          ),
          child: Row(
            children: [
              Text(country.flag, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  country.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: SkillOraColors.textPrimary,
                  ),
                ),
              ),
              const Text(
                'Change',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: SkillOraColors.primary,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.swap_horiz_rounded,
                size: 18,
                color: SkillOraColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Page 3: Splashy Asks User's Name ───────────────────────────────────────

class _NameStepPage extends StatelessWidget {
  const _NameStepPage({
    required this.nameCtrl,
    required this.splashy,
    required this.shake,
    required this.onChanged,
    required this.onNext,
    required this.onBlocked,
  });

  final TextEditingController nameCtrl;
  final SplashyController splashy;
  final ShakeController shake;
  final VoidCallback onChanged;
  final VoidCallback onNext;
  final VoidCallback onBlocked;

  @override
  Widget build(BuildContext context) {
    final name = nameCtrl.text.trim();
    final hasName = name.isNotEmpty;
    final initial =
        hasName ? String.fromCharCode(name.runes.first).toUpperCase() : '';

    return _StepScrollShell(
      bottomAction: OnboardingCta(
        label: 'Next',
        icon: Icons.arrow_forward_rounded,
        ready: hasName,
        onPressed: onNext,
        onBlocked: onBlocked,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StaggeredFadeSlide(
            delayMs: 40,
            pop: true,
            child: Center(
              child: FloatingSplashy(
                height: 175,
                autoWave: true,
                controller: splashy,
              ),
            ),
          ),
          const SizedBox(height: 8),
          StaggeredFadeSlide(
            delayMs: 140,
            child: SplashySpeechBubble(
              text: hasName
                  ? 'Awesome to meet you, $name!'
                  : "Hey! I'm Splashy. What should I call you?",
              // Retype only when switching between asking and greeting, not on
              // every keystroke of the name.
              retypeKey: hasName ? 'greet' : 'ask',
            ),
          ),
          const SizedBox(height: 22),
          StaggeredFadeSlide(
            delayMs: 220,
            child: Shake(
              controller: shake,
              child: TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.name],
                onChanged: (_) => onChanged(),
                onSubmitted: (_) => hasName ? onNext() : onBlocked(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: 'Your Name',
                  prefixIcon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: CurvedAnimation(
                        parent: anim,
                        curve: Curves.easeOutBack,
                      ),
                      child: child,
                    ),
                    child: hasName
                        ? Container(
                            key: ValueKey(initial),
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: SkillOraColors.primary,
                            ),
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.person_outline_rounded,
                            key: ValueKey('person'),
                            color: SkillOraColors.primary,
                          ),
                  ),
                  suffixIcon: AnimatedScale(
                    scale: hasName ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: SkillOraColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Page 4: Splashy Introduces Itself ──────────────────────────────────────

class _SplashyIntroPage extends StatelessWidget {
  const _SplashyIntroPage({
    required this.userName,
    required this.selectedCard,
    required this.explored,
    required this.splashy,
    required this.shake,
    required this.onSelectCard,
    required this.onNext,
    required this.onBlocked,
  });

  final String userName;
  final int selectedCard;
  final Set<int> explored;
  final SplashyController splashy;
  final ShakeController shake;
  final ValueChanged<int> onSelectCard;
  final VoidCallback onNext;
  final VoidCallback onBlocked;

  static const _features = [
    (
      icon: Icons.ondemand_video_rounded,
      title: 'Education & Knowledge',
      detail: 'Queue YouTube playlists, take notes, and track PDFs.',
      tags: ['Playlists', 'Notes', 'Textbooks'],
    ),
    (
      icon: Icons.shield_rounded,
      title: 'Smart Focus Shield',
      detail: 'Auto-block addictive apps and set focus schedules.',
      tags: ['Auto-block', 'Timed blocks', 'Schedules'],
    ),
    (
      icon: Icons.favorite_rounded,
      title: 'Health, Alarms & Contacts',
      detail: 'Track daily steps, set study alarms, and call contacts.',
      tags: ['Steps', 'Alarms', 'Contacts'],
    ),
  ];

  int? get _nextTarget {
    for (var i = 0; i < _features.length; i++) {
      if (!explored.contains(i)) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final displayName = userName.isEmpty ? 'friend' : userName;
    final allRead = explored.length >= _features.length;
    final nextTarget = _nextTarget;

    return _StepScrollShell(
      bottomAction: OnboardingCta(
        label: "Let's Set Your Goals",
        icon: Icons.arrow_forward_rounded,
        ready: allRead,
        onPressed: onNext,
        onBlocked: onBlocked,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StaggeredFadeSlide(
            delayMs: 40,
            pop: true,
            child: Center(
              child: FloatingSplashy(
                height: 132,
                mood: allRead ? SplashyMood.celebrate : SplashyMood.explore,
                controller: splashy,
              ),
            ),
          ),
          const SizedBox(height: 8),
          StaggeredFadeSlide(
            delayMs: 130,
            child: SplashySpeechBubble(
              text:
                  "Hi $displayName! I'm Splashy, your Skill Ora companion. Tap all 3 cards:",
              retypeKey: 'intro-prompt',
            ),
          ),
          const SizedBox(height: 14),
          StaggeredFadeSlide(
            delayMs: 190,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10, left: 2, right: 2),
              child: Row(
                children: [
                  const Text(
                    'TAP TO EXPLORE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                      color: SkillOraColors.textTertiary,
                    ),
                  ),
                  const Spacer(),
                  for (var i = 0; i < _features.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutBack,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: explored.contains(i) ? 18 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: explored.contains(i)
                            ? SkillOraColors.primary
                            : SkillOraColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Text(
                    '${explored.length}/${_features.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: SkillOraColors.primary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Shake(
            controller: shake,
            child: Column(
              children: List.generate(_features.length, (i) {
                final item = _features[i];
                final expanded = selectedCard == i;
                final isRead = explored.contains(i);
                final isTarget = nextTarget == i;
                return StaggeredFadeSlide(
                  delayMs: 240 + (i * 70),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _IntroFeatureCard(
                      icon: item.icon,
                      title: item.title,
                      detail: item.detail,
                      tags: item.tags,
                      expanded: expanded,
                      isRead: isRead,
                      isTarget: isTarget,
                      onTap: () => onSelectCard(i),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntroFeatureCard extends StatefulWidget {
  const _IntroFeatureCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.tags,
    required this.expanded,
    required this.isRead,
    required this.isTarget,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final List<String> tags;
  final bool expanded;
  final bool isRead;
  final bool isTarget;
  final VoidCallback onTap;

  @override
  State<_IntroFeatureCard> createState() => _IntroFeatureCardState();
}

class _IntroFeatureCardState extends State<_IntroFeatureCard>
    with TickerProviderStateMixin {
  late final AnimationController _targetCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );
  late final AnimationController _readCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTarget();
    if (widget.isRead && MediaQuery.disableAnimationsOf(context)) {
      _readCtrl.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant _IntroFeatureCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isTarget != widget.isTarget) {
      _syncTarget();
    }
    if (!oldWidget.isRead && widget.isRead) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _readCtrl.value = 1;
      } else {
        _readCtrl.forward(from: 0);
      }
    }
  }

  void _syncTarget() {
    final shouldRun =
        widget.isTarget && !MediaQuery.disableAnimationsOf(context);
    if (shouldRun && !_targetCtrl.isAnimating) {
      _targetCtrl.repeat(reverse: true);
    } else if (!shouldRun && _targetCtrl.isAnimating) {
      _targetCtrl.stop();
      _targetCtrl.value = 0;
    }
  }

  @override
  void dispose() {
    _targetCtrl.dispose();
    _readCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expanded = widget.expanded;
    final isRead = widget.isRead;
    final isTarget = widget.isTarget;

    return Semantics(
      button: true,
      expanded: expanded,
      label: widget.title,
      excludeSemantics: true,
      onTapHint: expanded ? null : 'Show details',
      child: PressableScale(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: Listenable.merge([_targetCtrl, _readCtrl]),
          builder: (context, child) {
            final pulse = Curves.easeInOutSine.transform(_targetCtrl.value);
            final readT = _readCtrl.value;
            final targetScale = isTarget ? 1.0 + 0.014 * pulse : 1.0;

            return Transform.scale(
              scale: targetScale,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(SkillOraRadii.lg),
                child: CustomPaint(
                  foregroundPainter:
                      isRead ? _ReadSweepPainter(readT) : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: expanded
                          ? SkillOraColors.primarySoft
                          : (isRead
                              ? SkillOraColors.surfaceAlt
                              : SkillOraColors.surface),
                      borderRadius: BorderRadius.circular(SkillOraRadii.lg),
                      border: Border.all(
                        color: isTarget
                            ? SkillOraColors.primary
                            : (expanded || isRead
                                ? SkillOraColors.primaryMuted
                                : SkillOraColors.border),
                        width: isTarget ? 1.8 : (expanded ? 1.5 : 1),
                      ),
                      boxShadow: isTarget
                          ? [
                              BoxShadow(
                                color: SkillOraColors.primary.withValues(
                                  alpha: 0.14 + 0.14 * pulse,
                                ),
                                blurRadius: 14 + 6 * pulse,
                                offset: const Offset(0, 5),
                              ),
                            ]
                          : (expanded
                              ? [
                                  BoxShadow(
                                    color: SkillOraColors.primary
                                        .withValues(alpha: 0.12),
                                    blurRadius: 14,
                                    offset: const Offset(0, 5),
                                  ),
                                ]
                              : const []),
                    ),
                    child: child,
                  ),
                ),
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedScale(
                    scale: expanded ? 1.1 : 1.0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: expanded || isTarget
                            ? SkillOraColors.primary
                            : (isRead
                                ? SkillOraColors.primarySoft
                                : SkillOraColors.surfaceAlt),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        widget.icon,
                        size: 20,
                        color: expanded || isTarget
                            ? Colors.white
                            : SkillOraColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: SkillOraColors.textPrimary,
                      ),
                    ),
                  ),
                  if (isTarget) ...[
                    AnimatedBuilder(
                      animation: _targetCtrl,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(
                          -3 * math.sin(_targetCtrl.value * math.pi),
                          0,
                        ),
                        child: child,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: SkillOraColors.primary,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'TAP',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(
                              Icons.touch_app_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else if (isRead) ...[
                    AnimatedBuilder(
                      animation: _readCtrl,
                      builder: (context, child) {
                        final pop = Curves.elasticOut.transform(
                          _readCtrl.value.clamp(0.0, 1.0),
                        );
                        return Transform.scale(scale: pop, child: child);
                      },
                      child: const Icon(
                        Icons.check_circle_rounded,
                        size: 22,
                        color: SkillOraColors.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: SkillOraColors.primary,
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: double.infinity,
                  child: expanded
                      ? _FeatureDetail(
                          detail: widget.detail,
                          tags: widget.tags,
                        )
                      : const SizedBox(height: 0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadSweepPainter extends CustomPainter {
  _ReadSweepPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0.0 || t >= 1.0) return;
    final x = -size.width * 0.25 + t * size.width * 1.5;
    final band = size.width * 0.22;
    final rect = Rect.fromLTWH(x - band, 0, band * 2, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            SkillOraColors.primary.withValues(alpha: 0.14),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _ReadSweepPainter old) => old.t != t;
}

class _FeatureDetail extends StatelessWidget {
  const _FeatureDetail({required this.detail, required this.tags});

  final String detail;
  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 8 * (1 - v)), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 8, left: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              detail,
              style: const TextStyle(
                fontSize: 12.5,
                color: SkillOraColors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in tags)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: SkillOraColors.surface,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: SkillOraColors.primaryMuted),
                    ),
                    child: Text(
                      t,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: SkillOraColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Page 5: Asking "What are your Goals?" ──────────────────────────────────

class _GoalsStepPage extends StatelessWidget {
  const _GoalsStepPage({
    required this.userName,
    required this.goals,
    required this.inputCtrl,
    required this.focusNode,
    required this.splashy,
    required this.shake,
    required this.notice,
    required this.maxGoals,
    required this.ready,
    required this.submitting,
    required this.onInputChanged,
    required this.onCommit,
    required this.onRemove,
    required this.onRemoveLast,
    required this.onReorder,
    required this.onToggleSuggestion,
    required this.onNext,
    required this.onBlocked,
  });

  final String userName;
  final List<String> goals;
  final TextEditingController inputCtrl;
  final FocusNode focusNode;
  final SplashyController splashy;
  final ShakeController shake;
  final String? notice;
  final int maxGoals;
  final bool ready;
  final bool submitting;
  final ValueChanged<String> onInputChanged;
  final VoidCallback onCommit;
  final ValueChanged<String> onRemove;
  final VoidCallback onRemoveLast;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ValueChanged<String> onToggleSuggestion;
  final VoidCallback onNext;
  final VoidCallback onBlocked;

  // No commas here: a comma ends a tag, so goals are stored comma-separated.
  static const _suggestions = [
    'Master Coding & DSA',
    'Crack Exams / Placements',
    'Finish All Course Playlists',
    'Cut Social Media Addiction',
    'Walk 8K+ Steps Daily',
  ];

  bool _has(String g) => goals.any((e) => e.toLowerCase() == g.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final displayName = userName.isEmpty ? 'friend' : userName;
    final count = goals.length;

    final String bubble;
    if (count == 0) {
      bubble = '$displayName, what are your Goals? Add as many as you like!';
    } else if (count == 1) {
      bubble =
          'Great start, $displayName! Add more or enter Skill Ora.';
    } else {
      bubble =
          '$count goals locked in, $displayName! Set their order below or tap Enter Skill Ora.';
    }

    return _StepScrollShell(
      bottomAction: OnboardingCta(
        label: submitting ? 'Opening Skill Ora...' : 'Enter Skill Ora',
        icon: Icons.rocket_launch_rounded,
        ready: ready,
        loading: submitting,
        onPressed: onNext,
        onBlocked: onBlocked,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StaggeredFadeSlide(
            delayMs: 40,
            pop: true,
            child: Center(
              child: FloatingSplashy(
                height: 140,
                mood: SplashyMood.goals,
                controller: splashy,
              ),
            ),
          ),
          const SizedBox(height: 8),
          StaggeredFadeSlide(
            delayMs: 130,
            child: SplashySpeechBubble(
              text: bubble,
              retypeKey: 'goals-$count',
            ),
          ),
          const SizedBox(height: 18),
          StaggeredFadeSlide(
            delayMs: 200,
            child: Shake(
              controller: shake,
              child: GoalTagInput(
                goals: goals,
                controller: inputCtrl,
                focusNode: focusNode,
                maxGoals: maxGoals,
                notice: notice,
                onChanged: onInputChanged,
                onCommit: onCommit,
                onRemove: onRemove,
                onRemoveLast: onRemoveLast,
                onReorder: onReorder,
              ),
            ),
          ),
          const SizedBox(height: 14),
          StaggeredFadeSlide(
            delayMs: 260,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SUGGESTIONS \u00B7 TAP TO ADD OR REMOVE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: SkillOraColors.textTertiary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _suggestions.length; i++)
                      StaggeredFadeSlide(
                        delayMs: 300 + i * 60,
                        child: _GoalChip(
                          label: _suggestions[i],
                          selected: _has(_suggestions[i]),
                          onTap: () => onToggleSuggestion(_suggestions[i]),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalChip extends StatelessWidget {
  const _GoalChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            color: selected ? SkillOraColors.primary : SkillOraColors.surfaceAlt,
            borderRadius: BorderRadius.circular(SkillOraRadii.pill),
            border: Border.all(
              color: selected ? SkillOraColors.primary : SkillOraColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: anim,
                  child: RotationTransition(
                    turns: Tween<double>(begin: 0.25, end: 0.0).animate(anim),
                    child: child,
                  ),
                ),
                child: Icon(
                  selected ? Icons.check_rounded : Icons.add_rounded,
                  key: ValueKey(selected),
                  size: 16,
                  color: selected ? Colors.white : SkillOraColors.primary,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : SkillOraColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shared scroll shell ────────────────────────────────────────────────────

class _StepScrollShell extends StatelessWidget {
  const _StepScrollShell({
    required this.child,
    required this.bottomAction,
  });

  final Widget child;
  final Widget bottomAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: child,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: bottomAction,
        ),
      ],
    );
  }
}
