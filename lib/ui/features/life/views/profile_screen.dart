import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../data/services/sound_fx.dart';
import '../../../../data/services/turso_service.dart';
import '../../../../domain/models/country.dart';
import '../../../../domain/models/customization.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/badge_celebration_dialog.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/custom_avatar.dart';
import '../../../core/widgets/friends_dialog.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/skill_badge_emblem.dart';
import '../../onboarding/widgets/goal_tag_input.dart';
import '../../onboarding/widgets/onboarding_motion.dart';
import '../view_models/life_view_model.dart';

/// Standalone Duolingo-inspired Profile screen (can also be embedded via
/// [ProfileTabContent] inside the bottom navbar Profile tab).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.profile,
    required this.vm,
    this.coursesCount = 0,
    this.textbooksCount = 0,
    this.tursoService,
    this.onProfileUpdated,
  });

  final UserProfile profile;
  final LifeViewModel vm;
  final int coursesCount;
  final int textbooksCount;
  final TursoService? tursoService;
  final Future<void> Function(UserProfile updated)? onProfileUpdated;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final GlobalKey<ProfileTabContentState> _contentKey =
      GlobalKey<ProfileTabContentState>();
  late UserProfile _profile = widget.profile;

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) {
      _profile = widget.profile;
    }
  }

  Future<void> _handleProfileUpdated(UserProfile updated) async {
    SkillOraColors.isDark = updated.darkMode;
    if (mounted) {
      setState(() => _profile = updated);
    }
    await widget.onProfileUpdated?.call(updated);
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    return Scaffold(
      backgroundColor: SkillOraColors.clayCanvas,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClayPageHeader(
            title: 'Profile',
            icon: Icons.person_rounded,
            leading: canPop
                ? ClayIconButton(
                    icon: Icons.arrow_back_rounded,
                    size: 38,
                    iconSize: 20,
                    tooltip: 'Back to Overview',
                    onTap: () => Navigator.pop(context),
                  )
                : null,
            heroBottom: AvatarBannerCanvas(
              config: _profile.avatarConfig,
              height: 138,
              badgeText: _profile.name.isEmpty ? 'Learner' : _profile.name,
              onTapEdit: () => showAvatarCustomizerSheet(
                context,
                initial: _profile.avatarConfig,
                onChanged: (cfg) => _handleProfileUpdated(
                  _profile.copyWith(avatarConfig: cfg),
                ),
              ),
            ),
          ),
          Expanded(
            child: ClipRect(
              child: ResponsiveBody(
                child: ProfileTabContent(
                  key: _contentKey,
                  profile: _profile,
                  vm: widget.vm,
                  coursesCount: widget.coursesCount,
                  textbooksCount: widget.textbooksCount,
                  tursoService: widget.tursoService,
                  onProfileUpdated: _handleProfileUpdated,
                  bottomPadding: 36,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable Duolingo-inspired Profile body embedded inside Tab 3 (`Profile`).
class ProfileTabContent extends StatefulWidget {
  const ProfileTabContent({
    super.key,
    required this.profile,
    required this.vm,
    this.coursesCount = 0,
    this.textbooksCount = 0,
    this.bottomPadding = 112,
    this.tursoService,
    this.onSelectSubTab,
    this.onProfileUpdated,
  });

  final UserProfile profile;
  final LifeViewModel vm;
  final int coursesCount;
  final int textbooksCount;
  final double bottomPadding;
  final TursoService? tursoService;
  final ValueChanged<int>? onSelectSubTab;
  final Future<void> Function(UserProfile updated)? onProfileUpdated;

  @override
  State<ProfileTabContent> createState() => ProfileTabContentState();
}

class ProfileTabContentState extends State<ProfileTabContent> {
  late UserProfile _currentProfile = widget.profile;
  late final TextEditingController _nameCtrl =
      TextEditingController(text: _currentProfile.name);
  late final TextEditingController _phoneCtrl =
      TextEditingController(text: _currentProfile.phoneNumber);
  late final TextEditingController _goalCtrl = TextEditingController();
  final FocusNode _goalFocus = FocusNode();

  late String _countryIso = _currentProfile.countryIso;
  late List<String> _goals = [..._currentProfile.goals];
  String? _goalNotice;
  bool _saving = false;

  @override
  void didUpdateWidget(covariant ProfileTabContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) {
      _syncFromProfile(widget.profile);
    }
  }

  void _syncFromProfile(UserProfile p) {
    final merged = {..._currentProfile.unlockedBadges, ...p.unlockedBadges};
    _currentProfile = p.copyWith(unlockedBadges: merged.toList());
    if (_nameCtrl.text != p.name) _nameCtrl.text = p.name;
    if (_phoneCtrl.text != p.phoneNumber) _phoneCtrl.text = p.phoneNumber;
    _countryIso = p.countryIso;
    _goals = [...p.goals];
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _goalCtrl.dispose();
    _goalFocus.dispose();
    super.dispose();
  }

  void _commitGoalInput() {
    final parts = _goalCtrl.text.split(RegExp(r'[,\n]'));
    _goalCtrl.clear();
    for (final raw in parts) {
      final g = raw.trim();
      if (g.isEmpty) continue;
      if (_goals.any((e) => e.toLowerCase() == g.toLowerCase())) {
        _goalNotice = '"$g" is already added';
        continue;
      }
      if (_goals.length >= 10) {
        _goalNotice = 'Max 10 goals';
        break;
      }
      _goals.add(g);
      _goalNotice = null;
    }
    setState(() {});
  }

  Future<void> _saveProfile() async {
    if (_goalCtrl.text.trim().isNotEmpty) {
      _commitGoalInput();
    }
    setState(() => _saving = true);
    try {
      final next = _currentProfile
          .copyWith(
            name: _nameCtrl.text.trim(),
            phoneNumber: _phoneCtrl.text.trim(),
            countryIso: _countryIso,
          )
          .withGoalsUpdated(_goals);
      setState(() => _currentProfile = next);
      await widget.onProfileUpdated?.call(next);
      if (mounted) {
        HapticFeedback.lightImpact();
        SoundFx.success();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickCountry() async {
    String q = '';
    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.claySurface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filtered = kCountries.where((c) {
            if (q.isEmpty) return true;
            final low = q.toLowerCase();
            return c.name.toLowerCase().contains(low) ||
                c.dialCode.contains(low) ||
                c.iso.toLowerCase().contains(low);
          }).toList();
          return SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.65,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Select Country',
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
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (v) => setSheetState(() => q = v),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      hintText: 'Search country or dial code...',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (ctx, idx) {
                      final c = filtered[idx];
                      final selected = c.iso == _countryIso;
                      return ListTile(
                        leading:
                            Text(c.flag, style: const TextStyle(fontSize: 22)),
                        title: Text(
                          c.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Text(
                          c.dialCode,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? SkillOraColors.primary
                                : SkillOraColors.textSecondary,
                          ),
                        ),
                        selected: selected,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _countryIso = c.iso);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> openEditSheet() async {
    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.clayCanvas,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final country = countryByIso(_countryIso);
          return SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.78,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Edit Profile & Goals',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                      ClayCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'PERSONAL DETAILS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                                color: SkillOraColors.textTertiary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _nameCtrl,
                              onChanged: (_) {
                                setState(() {});
                                setSheetState(() {});
                              },
                              decoration: const InputDecoration(
                                labelText: 'Your Name',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                            ),
                            const SizedBox(height: 12),
                            InkWell(
                              borderRadius:
                                  BorderRadius.circular(SkillOraRadii.md),
                              onTap: () async {
                                await _pickCountry();
                                setSheetState(() {});
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Country',
                                  prefixIcon: Icon(Icons.public_rounded),
                                  suffixIcon: Icon(Icons.chevron_right_rounded),
                                ),
                                child: Text(
                                  country != null
                                      ? '${country.flag}  ${country.name} (${country.dialCode})'
                                      : 'Select country',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: country != null
                                        ? SkillOraColors.textPrimary
                                        : SkillOraColors.textTertiary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone Number',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      ClayCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'GOALS & DAILY TARGETS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                                color: SkillOraColors.textTertiary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            GoalTagInput(
                              goals: _goals,
                              controller: _goalCtrl,
                              focusNode: _goalFocus,
                              maxGoals: 10,
                              notice: _goalNotice,
                              onChanged: (v) {
                                if (v.contains(',') || v.contains('\n')) {
                                  _commitGoalInput();
                                  setSheetState(() {});
                                } else if (_goalNotice != null) {
                                  setState(() => _goalNotice = null);
                                  setSheetState(() {});
                                }
                              },
                              onCommit: () {
                                _commitGoalInput();
                                setSheetState(() {});
                              },
                              onRemove: (g) {
                                setState(() {
                                  _goals.remove(g);
                                  _goalNotice = null;
                                });
                                setSheetState(() {});
                              },
                              onRemoveLast: () {
                                setState(() {
                                  if (_goals.isNotEmpty) _goals.removeLast();
                                });
                                setSheetState(() {});
                              },
                              onReorder: (oldIndex, newIndex) {
                                setState(() {
                                  reorderGoalList(_goals, oldIndex, newIndex);
                                  _goalNotice = null;
                                });
                                setSheetState(() {});
                              },
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Daily Step Goal',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${NumberFormat('#,###').format(widget.vm.stepGoal)} steps',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: SkillOraColors.primary,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClaySegmentedNavbar(
                              selectedIndex: const [6000, 8000, 10000, 12000]
                                  .indexOf(widget.vm.stepGoal)
                                  .clamp(0, 3),
                              onSelected: (idx) {
                                final target =
                                    const [6000, 8000, 10000, 12000][idx];
                                widget.vm.updateStepGoal(target);
                                setSheetState(() {});
                              },
                              items: [
                                for (final target in const [
                                  6000,
                                  8000,
                                  10000,
                                  12000,
                                ])
                                  ClayNavItem(
                                    label: NumberFormat('#,###').format(target),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              await _saveProfile();
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                      icon: const Icon(Icons.check_rounded),
                      label: Text(_saving ? 'Saving...' : 'Save Profile'),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final name = _nameCtrl.text.trim();
        final phone = _phoneCtrl.text.trim();
        final country = countryByIso(_countryIso);
        final goals = _currentProfile.goals;
        final streak = widget.vm.streakInfo;
        final activeAlarms = widget.vm.alarms.where((a) => a.enabled).length;
        final stepsFormatted =
            NumberFormat('#,###').format(widget.vm.steps.todaySteps);

        return ListView(
          padding: EdgeInsets.fromLTRB(16, 14, 16, widget.bottomPadding + 8),
          children: [
                        // Identity Row (Avatar lives cleanly inside the stretched Top Panel)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name.isEmpty
                                          ? 'Skill Ora Learner'
                                          : name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.5,
                                        color: SkillOraColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      phone.isNotEmpty
                                          ? phone
                                          : (country != null
                                              ? country.name
                                              : 'Skill Ora'),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: SkillOraColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      country != null
                                          ? '${country.flag}  ${country.name}'
                                          : 'Focused daily growth',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: SkillOraColors.textTertiary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    GestureDetector(
                                      onTap: openEditSheet,
                                      child: Text(
                                        '${goals.length} ${goals.length == 1 ? 'Goal' : 'Goals'} · ${widget.coursesCount} Courses · ${widget.textbooksCount} Books',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: SkillOraColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                alignment: WrapAlignment.end,
                                children: [
                                  if (country != null)
                                    _ProfileMiniBadge(
                                      label: country.flag,
                                      bg: const Color(0xFFE7F2FF),
                                    ),
                                  _ProfileMiniBadge(
                                    icon: Icons.bolt_rounded,
                                    color: SkillOraColors.primary,
                                    bg: SkillOraColors.primarySoft,
                                  ),
                                  const _ProfileMiniBadge(
                                    icon: Icons.local_fire_department_rounded,
                                    color: Color(0xFFF59E0B),
                                    bg: Color(0xFFFEF3C7),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Customizable Splashy Studio Card
                        ClayCard(
                          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
                          onTap: () => showSplashyCustomizerSheet(
                            context,
                            initial: _currentProfile.splashyConfig,
                            onChanged: (cfg) {
                              final next = _currentProfile.copyWith(
                                splashyConfig: cfg,
                              );
                              setState(() => _currentProfile = next);
                              widget.onProfileUpdated?.call(next);
                            },
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 82,
                                height: 82,
                                decoration: clayRecessedDecoration(radius: 20),
                                alignment: Alignment.center,
                                child: FloatingSplashy(
                                  height: 70,
                                  mood: SplashyMood.wave,
                                  autoWave: true,
                                  config: _currentProfile.splashyConfig,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Customize Splashy',
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: SkillOraColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Color: ${_currentProfile.splashyConfig.colorKey} · ${_currentProfile.splashyConfig.accessory}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: SkillOraColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const StatusPill(
                                      label: 'Style & Effects',
                                      filled: true,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: SkillOraColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Appearance / Dark Theme Toggle
                        ClayCard(
                          padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: clayBoxDecoration(
                                  color: SkillOraColors.primarySoft,
                                  radius: 14,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  _currentProfile.darkMode
                                      ? Icons.dark_mode_rounded
                                      : Icons.light_mode_rounded,
                                  color: SkillOraColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Dark Theme',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: SkillOraColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      _currentProfile.darkMode
                                          ? 'Midnight ocean palette'
                                          : 'Light clay palette',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: SkillOraColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                key: const ValueKey('profile_dark_mode_switch'),
                                value: _currentProfile.darkMode,
                                onChanged: (dark) async {
                                  HapticFeedback.selectionClick();
                                  SoundFx.toggle();
                                  final next = _currentProfile.copyWith(
                                    darkMode: dark,
                                  );
                                  SkillOraColors.isDark = dark;
                                  setState(() => _currentProfile = next);
                                  await widget.onProfileUpdated?.call(next);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        ClayCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          onTap: openEditSheet,
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: clayBoxDecoration(
                                  color: SkillOraColors.primarySoft,
                                  radius: 14,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.auto_awesome_rounded,
                                  color: SkillOraColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Goal Order & Profile Details',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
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
                        const SizedBox(height: 14),
                        ClayCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          onTap: () => showFriendsDialog(
                            context,
                            profile: _currentProfile,
                            tursoService: widget.tursoService ?? TursoService(),
                            streak: streak,
                            coursesCount: widget.coursesCount,
                            textbooksCount: widget.textbooksCount,
                            todaySteps: widget.vm.steps.todaySteps,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: clayBoxDecoration(
                                  color: SkillOraColors.primarySoft,
                                  radius: 14,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.group_rounded,
                                  color: SkillOraColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Friends',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: SkillOraColors.textPrimary,
                                      ),
                                    ),
                                    if (_currentProfile.friendCode.isNotEmpty)
                                      Text(
                                        'Code: ${_currentProfile.friendCode}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: SkillOraColors.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const StatusPill(label: 'Connect', filled: true),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: SkillOraColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Padding(
                          padding: EdgeInsets.only(left: 4, bottom: 10),
                          child: Text(
                            'Statistics',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              color: SkillOraColors.textPrimary,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _StatBentoCard(
                                icon: Icons.local_fire_department_rounded,
                                iconColor: const Color(0xFFF59E0B),
                                value: '${streak.currentDays}',
                                label: 'Day streak',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatBentoCard(
                                icon: Icons.bolt_rounded,
                                iconColor: SkillOraColors.primary,
                                value: '${_currentProfile.averageGoalProgress}%',
                                label: 'Avg goal progress',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _StatBentoCard(
                                icon: Icons.directions_walk_rounded,
                                iconColor: const Color(0xFF10B981),
                                value: stepsFormatted,
                                label: "Today's steps",
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatBentoCard(
                                icon: Icons.alarm_rounded,
                                iconColor: const Color(0xFF7C3AED),
                                value: '$activeAlarms',
                                label: 'Active alarms',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Text(
                                  'Goals Priority',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.4,
                                    color: SkillOraColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: openEditSheet,
                              child: Text(
                                'EDIT GOALS',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                  color: SkillOraColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClayCard(
                          padding: const EdgeInsets.all(16),
                          child: goals.isEmpty
                              ? InkWell(
                                  onTap: openEditSheet,
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.flag_outlined,
                                        color: SkillOraColors.primary,
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Set your goals and priority order',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: SkillOraColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.add_rounded,
                                        color: SkillOraColors.primary,
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  children: [
                                    for (var i = 0; i < goals.length; i++) ...[
                                      if (i > 0) const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Container(
                                            width: 28,
                                            height: 28,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: i == 0
                                                  ? SkillOraColors.primary
                                                  : SkillOraColors.primarySoft,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '${i + 1}',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w900,
                                                color: i == 0
                                                    ? Colors.white
                                                    : SkillOraColors.primary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  goals[i],
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: SkillOraColors
                                                        .textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                LinearProgressBar(
                                                  value: _currentProfile
                                                          .progressForGoal(
                                                              goals[i]) /
                                                      100.0,
                                                  color: SkillOraColors.primary,
                                                  height: 6,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            '${_currentProfile.progressForGoal(goals[i])}%',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: SkillOraColors.primary,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: EdgeInsets.only(left: 4, bottom: 10),
                          child: Text(
                            'Badges',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              color: SkillOraColors.textPrimary,
                            ),
                          ),
                        ),
                        ClayCard(
                          padding: const EdgeInsets.all(16),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final tileW = (constraints.maxWidth - 24) / 3;
                              bool isUnlocked(SkillBadge b) =>
                                  _currentProfile.hasBadge(b.id) ||
                                  switch (b.id) {
                                    'started' =>
                                      _currentProfile.setupPermanentlyDone,
                                    'goals' => goals.isNotEmpty,
                                    'scholar' => widget.coursesCount > 0 ||
                                        widget.textbooksCount > 0,
                                    'focus' => false,
                                    'streak' => streak.bestDays > 0,
                                    'walker' => widget.vm.stepProgress >= 1.0,
                                    _ => false,
                                  };

                              return Wrap(
                                spacing: 12,
                                runSpacing: 14,
                                children: [
                                  for (final b in kSkillOraBadges)
                                    SizedBox(
                                      width: tileW,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          final unlocked = isUnlocked(b);
                                          if (unlocked) {
                                            showBadgeCelebrationDialog(
                                              context,
                                              badge: b,
                                              splashyConfig:
                                                  _currentProfile.splashyConfig,
                                              isNewUnlock: false,
                                            );
                                          } else {
                                            SoundFx.tap();
                                            ScaffoldMessenger.of(context)
                                              ..hideCurrentSnackBar()
                                              ..showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    '${b.title}: ${b.description}',
                                                  ),
                                                  duration: const Duration(
                                                    seconds: 2,
                                                  ),
                                                ),
                                              );
                                          }
                                        },
                                        child: _AchievementBadge(
                                          badge: b,
                                          unlocked: isUnlocked(b),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    );
      },
    );
  }
}

class _ProfileMiniBadge extends StatelessWidget {
  const _ProfileMiniBadge({
    this.icon,
    this.label,
    this.color,
    required this.bg,
  });

  final IconData? icon;
  final String? label;
  final Color? color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1.4),
      ),
      child: label != null
          ? Text(label!, style: const TextStyle(fontSize: 14))
          : Icon(icon, size: 15, color: color),
    );
  }
}

class _StatBentoCard extends StatelessWidget {
  const _StatBentoCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      radius: 22,
      child: Row(
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: SkillOraColors.textPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SkillOraColors.textSecondary,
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

class _AchievementBadge extends StatelessWidget {
  const _AchievementBadge({
    required this.badge,
    required this.unlocked,
  });

  final SkillBadge badge;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SkillBadgeEmblem(
          badge: badge,
          size: 56,
          unlocked: unlocked,
        ),
        const SizedBox(height: 6),
        Text(
          badge.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: unlocked
                ? SkillOraColors.textPrimary
                : SkillOraColors.textTertiary,
          ),
        ),
      ],
    );
  }
}
