import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/repositories/skill_ora_repository.dart';
import 'data/services/database_service.dart';
import 'data/services/native_bridge_service.dart';
import 'data/services/turso_service.dart';
import 'data/services/update_service.dart';
import 'data/services/youtube_service.dart';
import 'domain/models/customization.dart';
import 'ui/core/app_theme.dart';
import 'ui/core/widgets/badge_celebration_dialog.dart';
import 'ui/core/widgets/clay_widgets.dart';
import 'ui/core/widgets/progress_ring.dart';
import 'ui/core/widgets/splashy_loading_screen.dart';
import 'ui/core/widgets/update_dialog.dart';
import 'ui/features/focus/view_models/focus_view_model.dart';
import 'ui/features/focus/views/focus_shield_screen.dart';
import 'ui/features/home/views/home_screen.dart';
import 'ui/features/learn/view_models/learn_view_model.dart';
import 'ui/features/learn/views/learn_screen.dart';
import 'ui/features/life/view_models/life_view_model.dart';
import 'ui/features/life/views/life_screen.dart';
import 'ui/features/life/views/profile_screen.dart';
import 'ui/features/onboarding/views/onboarding_screen.dart';
import 'ui/features/onboarding/widgets/post_onboarding_splashy.dart';
import 'ui/features/shield/view_models/shield_view_model.dart';
import 'ui/features/shield/views/shield_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  final nativeBridge = NativeBridgeService();
  final repository = SkillOraRepository(
    databaseService: DatabaseService(),
    nativeBridge: nativeBridge,
    youTubeService: YouTubeService(),
  );
  final updateService = UpdateService(nativeBridge: nativeBridge);
  final tursoService = TursoService();
  runApp(
    SkillOraApp(
      repository: repository,
      updateService: updateService,
      tursoService: tursoService,
    ),
  );
}

class SkillOraApp extends StatefulWidget {
  const SkillOraApp({
    super.key,
    required this.repository,
    required this.updateService,
    this.tursoService,
  });

  final SkillOraRepository repository;
  final UpdateService updateService;
  final TursoService? tursoService;

  @override
  State<SkillOraApp> createState() => _SkillOraAppState();
}

class _SkillOraAppState extends State<SkillOraApp> {
  bool _darkMode = false;

  void _applyDarkMode(bool next) {
    SkillOraColors.isDark = next;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: next ? Brightness.light : Brightness.dark,
        systemNavigationBarColor:
            next ? const Color(0xFF0B1322) : Colors.white,
        systemNavigationBarIconBrightness:
            next ? Brightness.light : Brightness.dark,
      ),
    );
    if (_darkMode != next && mounted) {
      setState(() => _darkMode = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkillOraColors.isDark = _darkMode;
    return MaterialApp(
      title: 'Skill Ora',
      debugShowCheckedModeBanner: false,
      theme: SkillOraTheme.lightTheme(),
      darkTheme: SkillOraTheme.darkTheme(),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: SkillOraRoot(
        repository: widget.repository,
        updateService: widget.updateService,
        tursoService: widget.tursoService,
        onDarkModeChanged: _applyDarkMode,
      ),
    );
  }
}

class SkillOraRoot extends StatefulWidget {
  const SkillOraRoot({
    super.key,
    required this.repository,
    required this.updateService,
    this.tursoService,
    this.onDarkModeChanged,
  });

  final SkillOraRepository repository;
  final UpdateService updateService;
  final TursoService? tursoService;
  final ValueChanged<bool>? onDarkModeChanged;

  @override
  State<SkillOraRoot> createState() => _SkillOraRootState();
}

class _SkillOraRootState extends State<SkillOraRoot> {
  UserProfile? _profile;
  bool _showOpeningLoader = true;
  bool _showPostOnboardingSplashy = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final p = await widget.repository.loadUserProfile();
    widget.onDarkModeChanged?.call(p.darkMode);
    if (mounted) setState(() => _profile = p);
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (profile == null) {
      return const SkillOraLoadingScreen();
    }
    SkillOraColors.isDark = profile.darkMode;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      child: _showOpeningLoader
          ? PostOnboardingSplashyScreen(
              key: const ValueKey('opening_loader'),
              profile: profile,
              playOpenSound: true,
              onFinished: () {
                if (mounted) {
                  setState(() => _showOpeningLoader = false);
                }
              },
            )
          : !profile.onboardingCompleted
              ? OnboardingScreen(
                  key: const ValueKey('onboarding'),
                  onCompleted: (newProfile) async {
                    await widget.repository.saveUserProfile(newProfile);
                    if (mounted) {
                      setState(() {
                        _profile = newProfile;
                        _showPostOnboardingSplashy = true;
                      });
                    }
                  },
                )
              : _showPostOnboardingSplashy
                  ? PostOnboardingSplashyScreen(
                      key: const ValueKey('post_onboarding_splashy'),
                      profile: profile,
                      onFinished: () {
                        if (mounted) {
                          setState(() => _showPostOnboardingSplashy = false);
                        }
                      },
                    )
                  : SkillOraShell(
                      key: const ValueKey('main_shell'),
                      repository: widget.repository,
                      updateService: widget.updateService,
                      tursoService: widget.tursoService,
                      profile: profile,
                      onProfileUpdated: (updated) async {
                        await widget.repository.saveUserProfile(updated);
                        widget.onDarkModeChanged?.call(updated.darkMode);
                        if (mounted) setState(() => _profile = updated);
                      },
                    ),
    );
  }
}

class SkillOraShell extends StatefulWidget {
  const SkillOraShell({
    super.key,
    required this.repository,
    required this.updateService,
    required this.profile,
    required this.onProfileUpdated,
    this.tursoService,
  });

  final SkillOraRepository repository;
  final UpdateService updateService;
  final TursoService? tursoService;
  final UserProfile profile;
  final Future<void> Function(UserProfile updated) onProfileUpdated;

  @override
  State<SkillOraShell> createState() => _SkillOraShellState();
}

class _SkillOraShellState extends State<SkillOraShell>
    with WidgetsBindingObserver {
  late final LearnViewModel _learnVm;
  late final FocusViewModel _focusVm;
  late final ShieldViewModel _shieldVm;
  late final LifeViewModel _lifeVm;

  late final PageController _pageCtrl = PageController(initialPage: 0);
  final GlobalKey<LearnScreenState> _learnKey = GlobalKey<LearnScreenState>();
  final GlobalKey<LifeScreenState> _lifeKey = GlobalKey<LifeScreenState>();
  final ValueNotifier<int> _learnSubTab = ValueNotifier<int>(0);
  final ValueNotifier<int> _focusShieldSubTab = ValueNotifier<int>(0);
  final ValueNotifier<int> _profileLifeSubTab = ValueNotifier<int>(0);

  int _currentIndex = 0;
  bool _badgesArmed = false;
  Set<String> _baselineSatisfiedBadges = {};
  final Set<String> _celebratedBadges = {};
  bool _showingBadgeDialog = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _learnVm = LearnViewModel(repository: widget.repository);
    _focusVm = FocusViewModel(repository: widget.repository);
    _shieldVm = ShieldViewModel(repository: widget.repository);
    _lifeVm = LifeViewModel(repository: widget.repository);
    _learnVm.addListener(_checkNewBadges);
    _focusVm.addListener(_checkNewBadges);
    _shieldVm.addListener(_checkNewBadges);
    _lifeVm.addListener(_checkNewBadges);
    widget.repository.activityRevision.addListener(_checkNewBadges);
    _initViewModels();
    _checkForUpdateOnLaunch();
  }

  late final TursoService _turso = widget.tursoService ?? TursoService();

  Future<void> _initViewModels() async {
    await Future.wait([
      _learnVm.load(),
      _focusVm.load(),
      _shieldVm.load(),
      _lifeVm.load(),
    ]);
    final satisfied = await _computeSatisfiedBadges();
    if (!mounted) return;
    _baselineSatisfiedBadges = satisfied;
    _badgesArmed = true;

    // Permanently persist any already-satisfied badges so they never disappear later.
    var synced = widget.profile;
    for (final badgeId in satisfied) {
      synced = synced.withBadgeUnlocked(badgeId);
    }
    if (synced.unlockedBadges.length > widget.profile.unlockedBadges.length) {
      await widget.onProfileUpdated(synced);
    }
    _syncCloudState();
  }

  Future<void> _syncCloudState() async {
    if (!_turso.isConfigured || widget.profile.userId.isEmpty) return;
    try {
      final backup = await widget.repository.buildCloudBackupPayload();
      await _turso.syncUserState(
        profile: widget.profile,
        streak: _lifeVm.streakInfo,
        coursesCount: _learnVm.courses.length,
        textbooksCount: _learnVm.textbooks.length,
        todaySteps: _lifeVm.steps.todaySteps,
        backupPayload: backup,
      );
    } catch (_) {
      // Offline / transient cloud errors never block local usage.
    }
  }

  Future<Set<String>> _computeSatisfiedBadges() async {
    final p = widget.profile;
    final streak = await widget.repository.loadStreakInfo();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return <String>{
      if (p.setupPermanentlyDone) 'started',
      if (p.goals.isNotEmpty) 'goals',
      if (_learnVm.courses.isNotEmpty || _learnVm.textbooks.isNotEmpty)
        'scholar',
      if (_focusVm.sessions.isNotEmpty ||
          _shieldVm.screenTime.blockedAttemptsToday > 0 ||
          _shieldVm.settings.focusLockUntilMs > nowMs)
        'focus',
      if (streak.bestDays > 0) 'streak',
      if (_lifeVm.stepProgress >= 1.0) 'walker',
    };
  }

  Future<void> _checkNewBadges() async {
    if (!_badgesArmed || _showingBadgeDialog || !mounted) return;
    final satisfied = await _computeSatisfiedBadges();
    if (!mounted) return;

    var p = widget.profile;
    SkillBadge? badgeToCelebrate;
    for (final badge in kSkillOraBadges) {
      if (badge.id == 'started') continue;
      if (satisfied.contains(badge.id) &&
          !p.hasBadge(badge.id)) {
        p = p.withBadgeUnlocked(badge.id);
        if (!_baselineSatisfiedBadges.contains(badge.id) &&
            !_celebratedBadges.contains(badge.id) &&
            badgeToCelebrate == null) {
          _celebratedBadges.add(badge.id);
          badgeToCelebrate = badge;
        }
      }
    }

    if (p.unlockedBadges.length > widget.profile.unlockedBadges.length) {
      await widget.onProfileUpdated(p);
    }
    if (badgeToCelebrate != null && mounted) {
      _showingBadgeDialog = true;
      try {
        await showBadgeCelebrationDialog(
          context,
          badge: badgeToCelebrate,
          splashyConfig: p.splashyConfig,
          isNewUnlock: true,
        );
      } finally {
        _showingBadgeDialog = false;
      }
    }
  }

  Future<void> _checkForUpdateOnLaunch() async {
    try {
      final update = await widget.updateService.checkForUpdate();
      if (!mounted || update == null) return;
      final shouldShow = await widget.updateService.shouldAutoShowPopup(update);
      if (!mounted || !shouldShow || _showingBadgeDialog) return;
      await widget.updateService.markPopupShown(update);
      final installed = await widget.updateService.getInstalledVersion();
      if (!mounted || _showingBadgeDialog) return;
      await showAppUpdateDialog(
        context,
        info: update,
        updateService: widget.updateService,
        currentVersionName: installed['versionName']?.toString() ?? '1.0.0',
      );
    } catch (_) {
      // Silent background update check
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _shieldVm.refreshScreenTime();
      _lifeVm.refreshSteps();
    }
  }

  @override
  void didUpdateWidget(covariant SkillOraShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkNewBadges());
      _syncCloudState();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _learnVm.removeListener(_checkNewBadges);
    _focusVm.removeListener(_checkNewBadges);
    _shieldVm.removeListener(_checkNewBadges);
    _lifeVm.removeListener(_checkNewBadges);
    widget.repository.activityRevision.removeListener(_checkNewBadges);
    _pageCtrl.dispose();
    _learnSubTab.dispose();
    _focusShieldSubTab.dispose();
    _profileLifeSubTab.dispose();
    _learnVm.dispose();
    _focusVm.dispose();
    _shieldVm.dispose();
    _lifeVm.dispose();
    super.dispose();
  }

  void _navigateTo(int tab, {int subTab = 0}) {
    final safeTab = tab.clamp(0, 3);
    if (safeTab == 2) {
      _focusShieldSubTab.value = subTab.clamp(0, 1);
      if (subTab == 1) _shieldVm.refreshScreenTime();
    } else if (safeTab == 3) {
      _profileLifeSubTab.value = subTab.clamp(0, 1);
      if (subTab == 0) _lifeVm.refreshSteps();
    }

    if (safeTab != _currentIndex) {
      setState(() => _currentIndex = safeTab);
      if (_pageCtrl.hasClients) {
        _pageCtrl.animateToPage(
          safeTab,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutQuart,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _learnVm,
      builder: (context, _) {
        final pages = [
          _ShellKeepAlive(
            child: HomeScreen(
              learnVm: _learnVm,
              focusVm: _focusVm,
              shieldVm: _shieldVm,
              lifeVm: _lifeVm,
              repository: widget.repository,
              userProfile: widget.profile,
              onProfileUpdated: widget.onProfileUpdated,
              onNavigateTab: (idx) => _navigateTo(idx),
              onNavigateDeep: (tab, subTab) => _navigateTo(tab, subTab: subTab),
            ),
          ),
          _ShellKeepAlive(
            child: LearnScreen(
              key: _learnKey,
              viewModel: _learnVm,
              userProfile: widget.profile,
              repository: widget.repository,
              onTabChanged: (t) => _learnSubTab.value = t,
            ),
          ),
          _ShellKeepAlive(
            child: FocusShieldScreen(
              focusVm: _focusVm,
              shieldVm: _shieldVm,
              courses: _learnVm.courses,
              subTabListenable: _focusShieldSubTab,
            ),
          ),
          _ShellKeepAlive(
            child: LifeScreen(
              key: _lifeKey,
              viewModel: _lifeVm,
              userProfile: widget.profile,
              shieldVm: _shieldVm,
              subTabListenable: _profileLifeSubTab,
              onTabChanged: (t) => _profileLifeSubTab.value = t,
            ),
          ),
        ];

        return Scaffold(
          extendBody: true,
          backgroundColor: SkillOraColors.clayCanvas,
          body: PageView(
            controller: _pageCtrl,
            physics: const NeverScrollableScrollPhysics(),
            children: pages,
          ),
          bottomNavigationBar: ListenableBuilder(
            listenable: _lifeVm,
            builder: (context, _) => ValueListenableBuilder<int>(
              valueListenable: _profileLifeSubTab,
              builder: (context, lifeSubTab, _) => FloatingBottomPanel(
                currentIndex: _currentIndex,
                onTap: (idx) => _navigateTo(idx),
                sideAction: _currentIndex == 0
                    ? ClayIconButton(
                        key: const ValueKey('side-profile'),
                        icon: Icons.person_rounded,
                        primary: true,
                        size: 56,
                        iconSize: 26,
                        tooltip: 'Open Profile',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ProfileScreen(
                                profile: widget.profile,
                                vm: _lifeVm,
                                coursesCount: _learnVm.courses.length,
                                textbooksCount: _learnVm.textbooks.length,
                                tursoService: _turso,
                                onProfileUpdated: widget.onProfileUpdated,
                              ),
                            ),
                          );
                        },
                      )
                    : (_currentIndex == 1
                        ? ValueListenableBuilder<int>(
                            key: const ValueKey('side-learn-add'),
                            valueListenable: _learnSubTab,
                            builder: (context, subTab, _) {
                              return ClayIconButton(
                                icon: Icons.add_rounded,
                                primary: true,
                                size: 56,
                                iconSize: 28,
                                tooltip: subTab == 0
                                    ? 'Add Textbook'
                                    : 'Add Course or Playlist',
                                onTap: () => _learnKey.currentState
                                    ?.openAddForActiveTab(context),
                              );
                            },
                          )
                        : (_currentIndex == 2
                            ? ClayIconButton(
                                key: const ValueKey('side-all-apps'),
                                icon: Icons.apps_rounded,
                                primary: true,
                                size: 56,
                                iconSize: 26,
                                tooltip: 'All Apps',
                                onTap: () => showAllAppsPopup(context, _shieldVm),
                              )
                            : (_currentIndex == 3
                                ? (lifeSubTab == 1
                                    ? ClayIconButton(
                                        key: const ValueKey('side-alarm-add'),
                                        icon: Icons.add_rounded,
                                        primary: true,
                                        size: 56,
                                        iconSize: 28,
                                        tooltip: 'Set New Alarm',
                                        onTap: () => _lifeKey.currentState
                                            ?.openAddAlarm(context),
                                      )
                                    : ClayIconButton(
                                        key: const ValueKey(
                                            'side-activity-tracker'),
                                        icon: Icons.insights_rounded,
                                        primary: true,
                                        size: 56,
                                        iconSize: 26,
                                        tooltip: 'Activity & Saved Hours',
                                        onTap: () => _lifeKey.currentState
                                            ?.openActivityTracker(context),
                                      ))
                                : null))),
                items: const [
              FloatingNavItem(
                icon: Icons.grid_view_outlined,
                selectedIcon: Icons.grid_view_rounded,
                label: 'Home',
              ),
              FloatingNavItem(
                icon: Icons.auto_stories_outlined,
                selectedIcon: Icons.auto_stories_rounded,
                label: 'Learn',
              ),
              FloatingNavItem(
                icon: Icons.bolt_outlined,
                selectedIcon: Icons.bolt_rounded,
                label: 'Focus & Shield',
              ),
              FloatingNavItem(
                icon: Icons.favorite_outline_rounded,
                selectedIcon: Icons.favorite_rounded,
                label: 'Health',
              ),
              ],
            ),
          ),
        ),
        );
      },
    );
  }
}

class _ShellKeepAlive extends StatefulWidget {
  const _ShellKeepAlive({required this.child});

  final Widget child;

  @override
  State<_ShellKeepAlive> createState() => _ShellKeepAliveState();
}

class _ShellKeepAliveState extends State<_ShellKeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
