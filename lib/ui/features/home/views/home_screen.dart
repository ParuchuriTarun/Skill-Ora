import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../data/services/sound_fx.dart';
import '../../../../domain/models/customization.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/badge_celebration_dialog.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/custom_avatar.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/semi_circular_gauge.dart';
import '../../focus/view_models/focus_view_model.dart';
import '../../learn/view_models/learn_view_model.dart';
import '../../life/view_models/life_view_model.dart';
import '../../onboarding/widgets/goal_tag_input.dart';
import '../../shield/view_models/shield_view_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.learnVm,
    required this.focusVm,
    required this.shieldVm,
    required this.lifeVm,
    required this.userProfile,
    required this.onProfileUpdated,
    required this.onNavigateTab,
    this.onNavigateDeep,
    this.repository,
    this.initialStreak,
  });

  final LearnViewModel learnVm;
  final FocusViewModel focusVm;
  final ShieldViewModel shieldVm;
  final LifeViewModel lifeVm;
  final UserProfile userProfile;
  final Future<void> Function(UserProfile updated) onProfileUpdated;
  final ValueChanged<int> onNavigateTab;
  final void Function(int tab, int subTab)? onNavigateDeep;
  final SkillOraRepository? repository;
  final StreakInfo? initialStreak;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Color get _canvasBg => SkillOraColors.clayCanvas;

  late final ScrollController _scrollCtrl = ScrollController()
    ..addListener(_onScrollChanged);
  late StreakInfo _streak = widget.initialStreak ?? StreakInfo.empty;
  bool _setupExpanded = false;
  bool _isScrolled = false;
  bool _prevAllDone = false;
  bool _setupClosing = false;
  bool _setupDismissed = false;
  bool _persistedSetupDone = false;
  Timer? _setupCelebrateTimer;
  Timer? _setupCollapseTimer;

  @override
  void initState() {
    super.initState();
    final initialSteps = _buildSetupSteps();
    final initiallyDone = widget.userProfile.setupPermanentlyDone ||
        initialSteps.every((s) => s.done);
    _prevAllDone = initiallyDone;
    _setupDismissed = initiallyDone;
    _persistedSetupDone = widget.userProfile.setupPermanentlyDone;
    widget.repository?.activityRevision.addListener(_refreshStreak);
    if (widget.initialStreak == null) {
      _refreshStreak();
    }
    if (initiallyDone && !widget.userProfile.setupPermanentlyDone) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _markSetupPermanentlyDone(showBadgeDialog: false);
      });
    }
  }

  void _onScrollChanged() {
    final scrolled = _scrollCtrl.hasClients && _scrollCtrl.offset > 4;
    if (scrolled != _isScrolled && mounted) {
      setState(() => _isScrolled = scrolled);
    }
  }

  Future<void> _markSetupPermanentlyDone({required bool showBadgeDialog}) async {
    if (_persistedSetupDone) return;
    _persistedSetupDone = true;
    final nextProfile = widget.userProfile
        .copyWith(setupPermanentlyDone: true)
        .withBadgeUnlocked('started');
    await widget.onProfileUpdated(nextProfile);
    if (showBadgeDialog && mounted) {
      final startedBadge = kSkillOraBadges.firstWhere(
        (b) => b.id == 'started',
        orElse: () => kSkillOraBadges.first,
      );
      await showBadgeCelebrationDialog(
        context,
        badge: startedBadge,
        splashyConfig: nextProfile.splashyConfig,
        isNewUnlock: true,
      );
    }
  }

  void _syncSetupCompletion(bool allDone) {
    if (widget.userProfile.setupPermanentlyDone) {
      if (!_setupDismissed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _setupDismissed = true);
        });
      }
      return;
    }
    if (allDone && !_prevAllDone) {
      _prevAllDone = true;
      SoundFx.success();
      _setupCelebrateTimer?.cancel();
      _setupCollapseTimer?.cancel();
      _setupCelebrateTimer = Timer(const Duration(milliseconds: 520), () {
        if (!mounted) return;
        setState(() {
          _setupExpanded = false;
          _setupClosing = true;
        });
        _setupCollapseTimer = Timer(const Duration(milliseconds: 360), () {
          if (!mounted) return;
          setState(() => _setupDismissed = true);
          _markSetupPermanentlyDone(showBadgeDialog: true);
        });
      });
    } else if (!allDone && _prevAllDone && !widget.userProfile.setupPermanentlyDone) {
      _prevAllDone = false;
      _setupCelebrateTimer?.cancel();
      _setupCollapseTimer?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _setupClosing = false;
          _setupDismissed = false;
        });
      });
    }
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      oldWidget.repository?.activityRevision.removeListener(_refreshStreak);
      widget.repository?.activityRevision.addListener(_refreshStreak);
      if (widget.initialStreak == null) _refreshStreak();
    }
    if (widget.initialStreak != null &&
        widget.initialStreak != oldWidget.initialStreak) {
      _streak = widget.initialStreak!;
    }
  }

  @override
  void dispose() {
    _setupCelebrateTimer?.cancel();
    _setupCollapseTimer?.cancel();
    _scrollCtrl
      ..removeListener(_onScrollChanged)
      ..dispose();
    widget.repository?.activityRevision.removeListener(_refreshStreak);
    super.dispose();
  }

  Future<void> _refreshStreak() async {
    final repo = widget.repository;
    if (repo == null) return;
    final loaded = await repo.loadStreakInfo();
    if (mounted) {
      setState(() => _streak = loaded);
    }
  }

  Future<void> _updateSingleGoalProgress(String goalTitle, int nextValue) async {
    final previous = widget.userProfile.progressForGoal(goalTitle);
    final updated = widget.userProfile.withGoalProgress(goalTitle, nextValue);
    await widget.onProfileUpdated(updated);
    if (!mounted) return;
    if (nextValue == 100 && previous < 100) {
      SoundFx.success();
    }
  }

  void _go(int tab, [int subTab = 0]) {
    if (widget.onNavigateDeep != null) {
      widget.onNavigateDeep!(tab, subTab);
    } else {
      widget.onNavigateTab(tab);
    }
  }

  List<_SetupStepItem> _buildSetupSteps() {
    final p = widget.userProfile;
    final perms = widget.shieldVm.permissions;
    return [
      _SetupStepItem(
        title: 'Goals',
        icon: Icons.flag_rounded,
        done: p.goals.isNotEmpty,
        onTap: () => _showManageGoalsSheet(context),
      ),
      _SetupStepItem(
        title: 'Courses & Books',
        icon: Icons.auto_stories_rounded,
        done: widget.learnVm.courses.isNotEmpty ||
            widget.learnVm.textbooks.isNotEmpty,
        onTap: () => _go(1),
      ),
      _SetupStepItem(
        title: 'Focus & Tasks',
        icon: Icons.bolt_rounded,
        done: widget.focusVm.tasks.isNotEmpty ||
            widget.focusVm.sessions.isNotEmpty,
        onTap: () => _go(2, 0),
      ),
      _SetupStepItem(
        title: 'App Shield',
        icon: Icons.shield_rounded,
        done: perms.usageStats && perms.accessibility,
        onTap: () => _go(2, 1),
      ),
      _SetupStepItem(
        title: 'Health & Alarms',
        icon: Icons.favorite_rounded,
        done: widget.lifeVm.alarms.isNotEmpty ||
            widget.lifeVm.waterGlasses > 0 ||
            widget.lifeVm.steps.todaySteps > 0,
        onTap: () => _go(3, 0),
      ),
    ];
  }

  BoxDecoration _cardDecoration({double radius = 24}) {
    return clayBoxDecoration(radius: radius);
  }

  @override
  Widget build(BuildContext context) {
    final listenables = <Listenable>[
      widget.learnVm,
      widget.focusVm,
      widget.shieldVm,
      widget.lifeVm,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final learnVm = widget.learnVm;
        final focusVm = widget.focusVm;
        final shieldVm = widget.shieldVm;
        final lifeVm = widget.lifeVm;

        final allGoals = widget.userProfile.goals;
        final visibleGoals = widget.userProfile.overviewGoals;
        final setupSteps = _buildSetupSteps();
        final setupDone = setupSteps.where((s) => s.done).length;
        final setupAllDone = setupDone >= setupSteps.length;
        _syncSetupCompletion(setupAllDone);

        final coursePct = (learnVm.overallCourseProgress * 100).round();
        final screenMin = shieldVm.screenTime.totalMinutes;
        final enabledAlarms = lifeVm.alarms.where((a) => a.enabled).toList();
        final nextAlarm = enabledAlarms.isNotEmpty ? enabledAlarms.first : null;

        return Scaffold(
          backgroundColor: _canvasBg,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Unified Top Panel pinned cleanly above the clipped scroll area.
              ClayPageHeader(
                title: 'Overview',
                icon: Icons.grid_view_rounded,
                scrolled: _isScrolled,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutBack,
                      child: _streak.isStarted
                          ? Padding(
                              key: ValueKey('streak-${_streak.currentDays}'),
                              padding: const EdgeInsets.only(right: 8),
                              child: PressableScale(
                                haptic: true,
                                onTap: () => _showStreakSheet(context),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      SkillOraRadii.pill,
                                    ),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: SkillOraColors.isDark
                                          ? const [
                                              Color(0xFF4A1D0B),
                                              Color(0xFF2E1106),
                                            ]
                                          : const [
                                              Color(0xFFFFF7ED),
                                              Color(0xFFFFEDD5),
                                            ],
                                    ),
                                    border: Border.all(
                                      color: SkillOraColors.isDark
                                          ? const Color(0xFFFB923C)
                                              .withValues(alpha: 0.7)
                                          : const Color(0xFFFB923C),
                                      width: 1.4,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFF97316)
                                            .withValues(alpha: 0.24),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ShaderMask(
                                        shaderCallback: (bounds) =>
                                            const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color(0xFFFACC15),
                                            Color(0xFFF97316),
                                            Color(0xFFDC2626),
                                          ],
                                        ).createShader(bounds),
                                        child: const Icon(
                                          Icons.local_fire_department_rounded,
                                          size: 18,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${_streak.currentDays}d streak',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900,
                                          color: SkillOraColors.isDark
                                              ? const Color(0xFFFDBA74)
                                              : const Color(0xFFEA580C),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    ClayIconButton(
                      icon: Icons.settings_rounded,
                      size: 38,
                      iconSize: 20,
                      tooltip: 'Settings',
                      onTap: () => _showOverviewSettingsSheet(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ClipRect(
                  child: ResponsiveBody(
                    child: ListView(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(
                        SkillOraSpacing.lg,
                        14,
                        SkillOraSpacing.lg,
                        118,
                      ),
                      children: [
                        // Segmented App Setup Progress Bar (permanently dismissed once done)
                        AnimatedSize(
                          duration: const Duration(milliseconds: 360),
                          curve: Curves.easeInOutCubic,
                          alignment: Alignment.topCenter,
                          child: (widget.userProfile.setupPermanentlyDone ||
                                  _setupDismissed)
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: SkillOraSpacing.lg,
                                  ),
                                  child: AnimatedOpacity(
                                    opacity: _setupClosing ? 0.0 : 1.0,
                                    duration:
                                        const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                    child: AnimatedScale(
                                      scale: _setupClosing ? 0.93 : 1.0,
                                      duration:
                                          const Duration(milliseconds: 320),
                                      curve: Curves.easeInOutCubic,
                                      child: _AppSetupProgressCard(
                                        steps: setupSteps,
                                        doneCount: setupDone,
                                        expanded: _setupExpanded,
                                        onToggleExpanded: () {
                                          HapticFeedback.selectionClick();
                                          setState(
                                            () => _setupExpanded =
                                                !_setupExpanded,
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                        ),

                  // Goals directly inside open-arc progress boxes (no standalone heading)
                  if (allGoals.isEmpty)
                    PressableScale(
                      haptic: true,
                      onTap: () => _showManageGoalsSheet(context),
                      child: Container(
                        padding: const EdgeInsets.all(SkillOraSpacing.lg),
                        decoration: _cardDecoration(radius: 20),
                        child: Row(
                          children: [
                            _IconSquircle(
                              icon: Icons.speed_rounded,
                              color: SkillOraColors.primary,
                              bgColor: SkillOraColors.primarySoft,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Add a goal',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: SkillOraColors.textPrimary,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.add_circle_outline_rounded,
                              color: SkillOraColors.primary,
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (visibleGoals.isEmpty)
                    PressableScale(
                      haptic: true,
                      onTap: () => _showManageGoalsSheet(context),
                      child: Container(
                        padding: const EdgeInsets.all(SkillOraSpacing.lg),
                        decoration: _cardDecoration(radius: 20),
                        child: Row(
                          children: [
                            _IconSquircle(
                              icon: Icons.visibility_outlined,
                              color: SkillOraColors.primary,
                              bgColor: SkillOraColors.primarySoft,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Choose goals to show on Home',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: SkillOraColors.textPrimary,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: SkillOraColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 12.0;
                        final maxW = constraints.maxWidth;
                        final halfW = (maxW - gap) / 2;
                        final heroTitle = visibleGoals.first;
                        final heroRank = allGoals.indexOf(heroTitle) + 1;
                        final rest = visibleGoals.sublist(1);
                        final restOdd = rest.length.isOdd;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SemiCircularGoalGauge(
                              key: ValueKey(
                                'goal_gauge_${heroTitle.toLowerCase()}',
                              ),
                              label: heroTitle,
                              progressPercent: widget.userProfile
                                  .progressForGoal(heroTitle),
                              height: 118,
                              interactive: false,
                              isPrimaryHero: true,
                              rank: heroRank,
                              onProgressPreview: null,
                              onProgressCommitted: (pct) =>
                                  _updateSingleGoalProgress(heroTitle, pct),
                              onTapCard: () =>
                                  _showGoalDetailDialog(context, heroTitle),
                              onTapSettings: () =>
                                  _showManageGoalsSheet(context),
                            ),
                            if (rest.isNotEmpty) ...[
                              const SizedBox(height: gap),
                              Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  for (var i = 0; i < rest.length; i++)
                                    Builder(
                                      builder: (_) {
                                        final goalTitle = rest[i];
                                        final rank =
                                            allGoals.indexOf(goalTitle) + 1;
                                        final isTrailingFull =
                                            restOdd && i == rest.length - 1;
                                        return SizedBox(
                                          width: isTrailingFull ? maxW : halfW,
                                          child: SemiCircularGoalGauge(
                                            key: ValueKey(
                                              'goal_gauge_${goalTitle.toLowerCase()}',
                                            ),
                                            label: goalTitle,
                                            progressPercent: widget.userProfile
                                                .progressForGoal(goalTitle),
                                            height: isTrailingFull ? 106 : 92,
                                            interactive: false,
                                            rank: rank,
                                            onProgressPreview: null,
                                            onProgressCommitted: (pct) =>
                                                _updateSingleGoalProgress(
                                                    goalTitle, pct),
                                            onTapCard: () =>
                                                _showGoalDetailDialog(
                                                    context, goalTitle),
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ],
                          ],
                        );
                      },
                    ),

                  const SizedBox(height: SkillOraSpacing.md),

                  // Two-column Bento Metrics (Screen Time + Steps) directly below Goals as in FigCraft
                  Row(
                    children: [
                      Expanded(
                        child: PressableScale(
                          onTap: () => _go(2, 1),
                          child: Container(
                            padding: const EdgeInsets.all(SkillOraSpacing.lg),
                            decoration: _cardDecoration(radius: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _IconSquircle(
                                      icon: Icons.timelapse_rounded,
                                      color: SkillOraColors.primary,
                                      bgColor: SkillOraColors.primarySoft,
                                      size: 28,
                                      iconSize: 15,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Screen Time',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: SkillOraColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: SkillOraSpacing.md),
                                Text(
                                  formatMinutesCompact(screenMin),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                LinearProgressBar(
                                  value: shieldVm.settings.dailyLimitMinutes <= 0
                                      ? 0.0
                                      : (screenMin /
                                              shieldVm
                                                  .settings.dailyLimitMinutes)
                                          .clamp(0.0, 1.0),
                                  color: SkillOraColors.primary,
                                  height: 5,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: SkillOraSpacing.md),
                      Expanded(
                        child: PressableScale(
                          onTap: () => _go(3, 0),
                          child: Container(
                            padding: const EdgeInsets.all(SkillOraSpacing.lg),
                            decoration: _cardDecoration(radius: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _IconSquircle(
                                      icon: Icons.directions_walk_rounded,
                                      color: SkillOraColors.primary,
                                      bgColor: SkillOraColors.primarySoft,
                                      size: 28,
                                      iconSize: 15,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Steps',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: SkillOraColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: SkillOraSpacing.md),
                                Text(
                                  NumberFormat('#,###')
                                      .format(lifeVm.steps.todaySteps),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                LinearProgressBar(
                                  value: lifeVm.stepProgress,
                                  color: SkillOraColors.primary,
                                  height: 5,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: SkillOraSpacing.md),

                  // Courses Hero Card (with Learn + Focus actions)
                  PressableScale(
                    onTap: () => _go(1),
                    child: Container(
                      padding: const EdgeInsets.all(SkillOraSpacing.xl),
                      decoration: _cardDecoration(radius: 26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Courses',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: SkillOraColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      learnVm.courses.isEmpty
                                          ? 'Start learning'
                                          : '${learnVm.completedVideos} / ${learnVm.totalVideos} lessons',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.4,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: SkillOraSpacing.md),
                              ProgressRing(
                                progress: learnVm.overallCourseProgress,
                                color: SkillOraColors.primary,
                                size: 68,
                                strokeWidth: 7,
                                child: Text(
                                  '$coursePct%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SkillOraSpacing.lg),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _go(1),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: SkillOraColors.surface,
                                    foregroundColor: SkillOraColors.primary,
                                    minimumSize: const Size(0, 42),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    side: BorderSide(
                                      color: SkillOraColors.border,
                                    ),
                                  ),
                                  icon: Icon(
                                    Icons.play_arrow_rounded,
                                    size: 18,
                                    color: SkillOraColors.primary,
                                  ),
                                  label: const Text('Learn'),
                                ),
                              ),
                              const SizedBox(width: SkillOraSpacing.sm),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    _go(2, 0);
                                  },
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 42),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(Icons.bolt_rounded, size: 18),
                                  label: Text(
                                    focusVm.isRunning
                                        ? focusVm.formattedTimer
                                        : 'Focus',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: SkillOraSpacing.md),

                  // Compact Status Strip: Focus Today + Alarm
                  GroupedListContainer(
                    radius: 24,
                    children: [
                      ListTile(
                        onTap: () => _go(2, 0),
                        leading: _IconSquircle(
                          icon: Icons.timer_outlined,
                          color: SkillOraColors.primary,
                          bgColor: SkillOraColors.primarySoft,
                        ),
                        title: const Text(
                          'Focus Today',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Text(
                          focusVm.isRunning
                              ? focusVm.formattedTimer
                              : formatMinutesCompact(
                                  focusVm.focusMinutesToday,
                                ),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: SkillOraColors.textPrimary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      ListTile(
                        onTap: () => _go(3, 1),
                        leading: _IconSquircle(
                            icon: Icons.alarm_rounded,
                            color: SkillOraColors.primary,
                            bgColor: SkillOraColors.primarySoft,
                          ),
                          title: Text(
                            nextAlarm?.label ?? 'Alarm',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: Text(
                            nextAlarm?.formattedTime ?? 'Off',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: nextAlarm != null
                                  ? SkillOraColors.primary
                                  : SkillOraColors.textTertiary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showStreakSheet(BuildContext context) async {
    const weekdayShort = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final now = DateTime.now();

    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.claySurface,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: SkillOraColors.isDark
                ? const [Color(0xFF281710), Color(0xFF152238)]
                : const [Color(0xFFFFF8F1), Colors.white],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFFDE047),
                        Color(0xFFF97316),
                        Color(0xFFDC2626),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF97316).withValues(alpha: 0.36),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.local_fire_department_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${_streak.currentDays} Day Streak',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: SkillOraColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF97316),
                    borderRadius: BorderRadius.circular(SkillOraRadii.pill),
                  ),
                  child: Text(
                    'Best ${_streak.bestDays}d',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (idx) {
                final day = now.subtract(Duration(days: 6 - idx));
                final active = _streak.last7Days[idx];
                return Column(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: active
                            ? const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFFFBBF24),
                                  Color(0xFFF97316),
                                  Color(0xFFEA580C),
                                ],
                              )
                            : null,
                        color: active ? null : SkillOraColors.surfaceAlt,
                        shape: BoxShape.circle,
                        border: active
                            ? null
                            : Border.all(color: SkillOraColors.border),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFF97316)
                                      .withValues(alpha: 0.34),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        active
                            ? Icons.local_fire_department_rounded
                            : Icons.circle_outlined,
                        size: active ? 20 : 10,
                        color: active ? Colors.white : SkillOraColors.border,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      weekdayShort[day.weekday - 1],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                        color: active
                            ? const Color(0xFFEA580C)
                            : SkillOraColors.textSecondary,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showGoalDetailDialog(
      BuildContext context, String goalTitle) async {
    final titleCtrl = TextEditingController(text: goalTitle);
    int pct = widget.userProfile.progressForGoal(goalTitle);

    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.clayCanvas,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: clayBoxDecoration(active: true, radius: 12),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.track_changes_rounded,
                      size: 19,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Edit Goal',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: SkillOraColors.textPrimary,
                      ),
                    ),
                  ),
                  ClayIconButton(
                    tooltip: 'Delete Goal',
                    size: 36,
                    iconSize: 18,
                    icon: Icons.delete_outline_rounded,
                    onTap: () async {
                      Navigator.pop(ctx);
                      final remaining = widget.userProfile.goals
                          .where(
                            (g) =>
                                g.toLowerCase() != goalTitle.toLowerCase(),
                          )
                          .toList();
                      await widget.onProfileUpdated(
                        widget.userProfile.withGoalsUpdated(remaining),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClayCard(
                padding: const EdgeInsets.all(14),
                radius: 20,
                child: TextField(
                  controller: titleCtrl,
                  onChanged: (_) => setDialogState(() {}),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Goal Title',
                    prefixIcon: Icon(Icons.flag_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ClayCard(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                radius: 22,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          'Progress',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: SkillOraColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        StatusPill(label: '$pct%', filled: true),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: SizedBox(
                        width: 220,
                        child: SemiCircularGoalGauge(
                          label: titleCtrl.text.trim().isEmpty
                              ? goalTitle
                              : titleCtrl.text.trim(),
                          progressPercent: pct,
                          height: 112,
                          onProgressPreview: (v) =>
                              setDialogState(() => pct = v),
                          onProgressCommitted: (v) =>
                              setDialogState(() => pct = v),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Slider(
                      value: pct.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 100,
                      label: '$pct%',
                      onChanged: (v) =>
                          setDialogState(() => pct = v.round()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final nextTitle =
                            titleCtrl.text.replaceAll(',', ' ').trim();
                        if (nextTitle.isEmpty) return;
                        HapticFeedback.lightImpact();
                        Navigator.pop(ctx);
                        final goals = widget.userProfile.goals;
                        final replaced = <String>[
                          for (final g in goals)
                            g.toLowerCase() == goalTitle.toLowerCase()
                                ? nextTitle
                                : g,
                        ];
                        final prevPct =
                            widget.userProfile.progressForGoal(goalTitle);
                        await widget.onProfileUpdated(
                          widget.userProfile.withGoalsUpdated(
                            replaced,
                            overrideProgresses: {nextTitle: pct},
                          ),
                        );
                        if (pct == 100 && prevPct < 100) {
                          SoundFx.success();
                        }
                      },
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    titleCtrl.dispose();
  }

  Future<void> _showManageGoalsSheet(BuildContext context) async {
    final goals = [...widget.userProfile.goals];
    final hiddenSet = widget.userProfile.hiddenOverviewGoals
        .map((e) => e.trim().toLowerCase())
        .toSet();
    final ctrl = TextEditingController();
    final focusNode = FocusNode();
    String? notice;

    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.clayCanvas,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          void commitInput() {
            final parts = ctrl.text.split(RegExp(r'[,\n]'));
            ctrl.clear();
            for (final raw in parts) {
              final g = raw.trim();
              if (g.isEmpty) continue;
              if (goals.any((e) => e.toLowerCase() == g.toLowerCase())) {
                notice = '"$g" is already added';
                continue;
              }
              if (goals.length >= 10) {
                notice = 'Max 10 goals';
                break;
              }
              goals.add(g);
              notice = null;
            }
            setModalState(() {});
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: clayBoxDecoration(active: true, radius: 12),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.flag_rounded,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Manage & Order Goals',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                          color: SkillOraColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClayCard(
                  padding: const EdgeInsets.all(10),
                  radius: 22,
                  child: GoalTagInput(
                    goals: goals,
                    controller: ctrl,
                    focusNode: focusNode,
                    maxGoals: 10,
                    notice: notice,
                    isGoalVisible: (g) => !hiddenSet.contains(g.toLowerCase()),
                    onToggleVisibility: (g) {
                      HapticFeedback.selectionClick();
                      SoundFx.toggle();
                      setModalState(() {
                        final key = g.toLowerCase();
                        if (hiddenSet.contains(key)) {
                          hiddenSet.remove(key);
                          notice = null;
                        } else {
                          final visibleCount = goals
                              .where(
                                (item) =>
                                    !hiddenSet.contains(item.toLowerCase()),
                              )
                              .length;
                          if (visibleCount > 1) {
                            hiddenSet.add(key);
                            notice = null;
                          } else {
                            notice = 'Keep at least 1 goal on Home';
                          }
                        }
                      });
                    },
                    onChanged: (v) {
                      if (v.contains(',') || v.contains('\n')) {
                        commitInput();
                      } else if (notice != null) {
                        setModalState(() => notice = null);
                      }
                    },
                    onCommit: commitInput,
                    onRemove: (g) => setModalState(() {
                      goals.remove(g);
                      hiddenSet.remove(g.toLowerCase());
                      notice = null;
                    }),
                    onRemoveLast: () => setModalState(() {
                      if (goals.isNotEmpty) {
                        final last = goals.removeLast();
                        hiddenSet.remove(last.toLowerCase());
                      }
                    }),
                    onReorder: (oldIndex, newIndex) => setModalState(() {
                      reorderGoalList(goals, oldIndex, newIndex);
                      notice = null;
                    }),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (ctrl.text.trim().isNotEmpty) {
                      commitInput();
                    }
                    HapticFeedback.lightImpact();
                    Navigator.pop(ctx);
                    final existing = widget.userProfile.goals
                        .map((e) => e.toLowerCase())
                        .toSet();
                    final newOverrides = <String, int>{
                      for (final g in goals)
                        if (!existing.contains(g.toLowerCase())) g: 0,
                    };
                    final nextHidden = goals
                        .where((g) => hiddenSet.contains(g.toLowerCase()))
                        .toList(growable: false);
                    await widget.onProfileUpdated(
                      widget.userProfile
                          .withGoalsUpdated(
                            goals,
                            overrideProgresses: newOverrides,
                          )
                          .copyWith(hiddenOverviewGoals: nextHidden),
                    );
                  },
                  child: const Text('Done'),
                ),
              ],
            ),
          );
        },
      ),
    );
    ctrl.dispose();
    focusNode.dispose();
  }

  Future<void> _showOverviewSettingsSheet(BuildContext context) async {
    final p = widget.userProfile;
    final nameCtrl = TextEditingController(text: p.name);
    final countryCtrl = TextEditingController(text: p.countryIso);
    final phoneCtrl = TextEditingController(text: p.phoneNumber);
    final stepGoalCtrl = TextEditingController(
      text: widget.lifeVm.stepGoal > 0
          ? widget.lifeVm.stepGoal.toString()
          : '8000',
    );

    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.clayCanvas,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
                children: [
                  Icon(
                    Icons.settings_rounded,
                    color: SkillOraColors.primary,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'App & Profile Settings',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showManageGoalsSheet(context);
                    },
                    icon: const Icon(Icons.flag_rounded, size: 17),
                    label: const Text('Manage Goals'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      showAvatarCustomizerSheet(
                        context,
                        initial: widget.userProfile.avatarConfig,
                        onChanged: (cfg) => widget.onProfileUpdated(
                          widget.userProfile.copyWith(avatarConfig: cfg),
                        ),
                      );
                    },
                    icon: const Icon(Icons.palette_rounded, size: 17),
                    label: const Text('Avatar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      showSplashyCustomizerSheet(
                        context,
                        initial: widget.userProfile.splashyConfig,
                        onChanged: (cfg) => widget.onProfileUpdated(
                          widget.userProfile.copyWith(splashyConfig: cfg),
                        ),
                      );
                    },
                    icon: const Icon(Icons.water_drop_rounded, size: 17),
                    label: const Text('Splashy'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Your Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: countryCtrl,
                decoration: const InputDecoration(labelText: 'Country'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: stepGoalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Daily Step Goal'),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  final parsedSteps = int.tryParse(stepGoalCtrl.text.trim()) ??
                      widget.lifeVm.stepGoal;
                  HapticFeedback.lightImpact();
                  SoundFx.success();
                  Navigator.pop(ctx);
                  final nextIso = countryCtrl.text.trim().toUpperCase();
                  await widget.lifeVm.updateStepGoal(
                    parsedSteps.clamp(1000, 50000),
                  );
                  await widget.onProfileUpdated(
                    widget.userProfile.copyWith(
                      name: nameCtrl.text.trim().isEmpty
                          ? p.name
                          : nameCtrl.text.trim(),
                      countryIso: nextIso.isEmpty ? p.countryIso : nextIso,
                      phoneNumber: phoneCtrl.text.trim(),
                    ),
                  );
                },
                child: const Text('Save Settings'),
              ),
            ],
          ),
      ),
    );
    nameCtrl.dispose();
    countryCtrl.dispose();
    phoneCtrl.dispose();
    stepGoalCtrl.dispose();
  }
}

class _IconSquircle extends StatelessWidget {
  const _IconSquircle({
    required this.icon,
    required this.color,
    required this.bgColor,
    this.size = 34,
    this.iconSize = 18,
  });

  final IconData icon;
  final Color color;
  final Color bgColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

class _SetupStepItem {
  const _SetupStepItem({
    required this.title,
    required this.icon,
    required this.done,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool done;
  final VoidCallback onTap;
}

class _AppSetupProgressCard extends StatelessWidget {
  const _AppSetupProgressCard({
    required this.steps,
    required this.doneCount,
    required this.expanded,
    required this.onToggleExpanded,
  });

  final List<_SetupStepItem> steps;
  final int doneCount;
  final bool expanded;
  final VoidCallback onToggleExpanded;

  @override
  Widget build(BuildContext context) {
    final total = steps.length;
    final allDone = doneCount >= total;

    return Container(
      decoration: clayBoxDecoration(radius: 24),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onToggleExpanded,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _IconSquircle(
                          icon: Icons.explore_rounded,
                          color: SkillOraColors.primary,
                          bgColor: SkillOraColors.primarySoft,
                          size: 30,
                          iconSize: 17,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'App Setup',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: SkillOraColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          allDone ? 'Complete' : '$doneCount/$total',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: SkillOraColors.primary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 4),
                        AnimatedRotation(
                          turns: expanded ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 220),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: SkillOraColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < steps.length; i++) ...[
                          if (i > 0) const SizedBox(width: 5),
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              height: 6,
                              decoration: BoxDecoration(
                                color: steps[i].done
                                    ? SkillOraColors.primary
                                    : SkillOraColors.surfaceAlt,
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: !expanded
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        const Divider(height: 1),
                        for (var i = 0; i < steps.length; i++) ...[
                          if (i > 0) const Divider(height: 1, indent: 56),
                          ListTile(
                            dense: true,
                            onTap: steps[i].onTap,
                            leading: _IconSquircle(
                              icon: steps[i].done
                                  ? Icons.check_rounded
                                  : steps[i].icon,
                              color: steps[i].done
                                  ? Colors.white
                                  : SkillOraColors.primary,
                              bgColor: steps[i].done
                                  ? SkillOraColors.primary
                                  : SkillOraColors.primarySoft,
                              size: 30,
                              iconSize: 16,
                            ),
                            title: Text(
                              steps[i].title,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: steps[i].done
                                    ? SkillOraColors.textSecondary
                                    : SkillOraColors.textPrimary,
                                decoration: steps[i].done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: SkillOraColors.textTertiary,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
