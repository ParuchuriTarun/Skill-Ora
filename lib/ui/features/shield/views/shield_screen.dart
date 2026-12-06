import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../data/services/sound_fx.dart';
import '../../../../domain/models/focus_models.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/progress_ring.dart';
import '../view_models/shield_view_model.dart';

class ShieldScreen extends StatefulWidget {
  const ShieldScreen({
    super.key,
    required this.viewModel,
    this.embedded = false,
  });

  final ShieldViewModel viewModel;
  final bool embedded;

  @override
  State<ShieldScreen> createState() => _ShieldScreenState();
}

class _ShieldScreenState extends State<ShieldScreen> {
  String _searchQuery = '';
  int? _selectedDayIndex;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final report = vm.screenTime;
        final perms = vm.permissions;
        final topApps = report.apps;

        final filteredInstalled = vm.installedApps.where((a) {
          if (_searchQuery.isEmpty) return true;
          return a.appName.toLowerCase().contains(_searchQuery.toLowerCase());
        }).toList();

        final activeIdx = _selectedDayIndex ??
            (report.weeklyMinutes.isNotEmpty
                ? report.weeklyMinutes.length - 1
                : 0);

        final body = ResponsiveBody(
          child: RefreshIndicator(
            onRefresh: vm.refreshScreenTime,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
              children: [
                if (!perms.usageStats || !perms.accessibility)
                  _PermissionsSetupCard(
                    hasUsageStats: perms.usageStats,
                    hasAccessibility: perms.accessibility,
                    onEnableUsage: vm.openUsageStatsSettings,
                    onEnableAccessibility: vm.openAccessibilitySettings,
                    onOpenAppInfo: vm.openAppDetailsSettings,
                  ),

                // Signature Screen Time Hero with Interactive 7-day chart
                Container(
                  padding: const EdgeInsets.all(SkillOraSpacing.xl),
                  decoration: clayBoxDecoration(radius: 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Screen Time Today',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: SkillOraColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatMinutesCompact(report.totalMinutes),
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusPill(
                            label: '${report.blockedAttemptsToday} blocked',
                            filled: true,
                            icon: Icons.shield_rounded,
                          ),
                        ],
                      ),
                      if (report.weeklyMinutes.isNotEmpty) ...[
                        const SizedBox(height: SkillOraSpacing.lg),
                        Row(
                          children: [
                            const Text(
                              'Last 7 Days',
                              style: TextStyle(
                                fontSize: 13,
                                color: SkillOraColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            if (activeIdx >= 0 &&
                                activeIdx < report.weeklyMinutes.length)
                              Text(
                                '${report.weeklyMinutes[activeIdx].dayLabel}: ${formatMinutesCompact(report.weeklyMinutes[activeIdx].minutes)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _InteractiveWeeklyBarChart(
                          points: report.weeklyMinutes,
                          selectedIndex: activeIdx,
                          onSelectDay: (idx) {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedDayIndex = idx);
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: SkillOraSpacing.xxl),

                const SectionHeader(title: 'Auto App Blocker'),
                const SizedBox(height: SkillOraSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: clayBoxDecoration(radius: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Auto-Block Apps',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        value: vm.settings.autoBlockEnabled,
                        onChanged: (v) {
                          HapticFeedback.selectionClick();
                          SoundFx.toggle();
                          vm.updateAutoAddictionConfig(autoBlockEnabled: v);
                        },
                      ),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Block Most-Used Apps',
                          style: TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w600),
                        ),
                        value: vm.settings.autoBlockMostUsed,
                        onChanged: vm.settings.autoBlockEnabled
                            ? (v) {
                                HapticFeedback.selectionClick();
                                SoundFx.toggle();
                                vm.updateAutoAddictionConfig(
                                    autoBlockMostUsed: v);
                              }
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Text('Daily App Limit',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text(
                            formatMinutesCompact(vm.settings.dailyLimitMinutes),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: vm.settings.dailyLimitMinutes.toDouble(),
                        min: 30,
                        max: 300,
                        divisions: 18,
                        onChanged: vm.settings.autoBlockEnabled
                            ? (v) => vm.updateAutoAddictionConfig(
                                dailyLimitMinutes: v.round())
                            : null,
                      ),
                      Row(
                        children: [
                          const Text('Single Session Limit',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text(
                            formatMinutesCompact(
                                vm.settings.continuousLimitMinutes),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: vm.settings.continuousLimitMinutes.toDouble(),
                        min: 15,
                        max: 180,
                        divisions: 11,
                        onChanged: vm.settings.autoBlockEnabled
                            ? (v) => vm.updateAutoAddictionConfig(
                                continuousLimitMinutes: v.round())
                            : null,
                      ),
                      if (report.autoBlockedPackages.isNotEmpty) ...[
                        const Divider(height: 20),
                        Text(
                          'Auto-Blocked Now (${report.autoBlockedPackages.length})',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        ...topApps.where((a) => a.isAutoBlocked).map(
                              (a) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '• ${a.appName}: ${a.autoBlockReason}',
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      color: SkillOraColors.textSecondary),
                                ),
                              ),
                            ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: SkillOraSpacing.xxl),

                const SectionHeader(title: 'Block Schedules'),
                const SizedBox(height: SkillOraSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showAddScheduleDialog(context, vm),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Schedule'),
                  ),
                ),
                const SizedBox(height: SkillOraSpacing.sm),
                if (vm.settings.scheduledBlocks.isEmpty)
                  GroupedListContainer(
                    children: [
                      ListTile(
                        onTap: () => _showAddScheduleDialog(context, vm),
                        leading: const Icon(Icons.schedule_rounded,
                            color: SkillOraColors.primary),
                        title: const Text('No schedules yet'),
                        subtitle: const Text('Tap to set study hours'),
                      ),
                    ],
                  )
                else
                  GroupedListContainer(
                    children: vm.settings.scheduledBlocks.map((rule) {
                      return SwitchListTile(
                        title: Text(rule.label,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${rule.windowLabel}  •  ${rule.packages.length} apps',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        value: rule.enabled,
                        onChanged: (_) => vm.toggleScheduleRule(rule.id),
                        secondary: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 19, color: SkillOraColors.textTertiary),
                          onPressed: () => vm.deleteScheduleRule(rule.id),
                        ),
                      );
                    }).toList(),
                  ),

                if (topApps.isNotEmpty) ...[
                  const SizedBox(height: SkillOraSpacing.xxl),
                  const SectionHeader(title: 'Most Used Today'),
                  const SizedBox(height: SkillOraSpacing.sm),
                  GroupedListContainer(
                    children: topApps.take(12).map((app) {
                      final maxMin = topApps.first.totalMinutes.clamp(1, 10000);
                      final isManual =
                          vm.isPackageManuallyBlocked(app.packageName);
                      final timedLeft =
                          vm.timedBlockRemainingMinutes(app.packageName);
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    app.appName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15),
                                  ),
                                ),
                                if (app.isAutoBlocked) ...[
                                  const StatusPill(
                                    label: 'Blocked',
                                    filled: true,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  formatMinutesCompact(app.totalMinutes),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressBar(
                              value: app.totalMinutes / maxMin,
                              color: SkillOraColors.primary,
                              height: 5,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${app.launchCount} opens today',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: SkillOraColors.textSecondary,
                                    ),
                                  ),
                                ),
                                if (timedLeft != null)
                                  ActionChip(
                                    label: Text('Timed ${timedLeft}m'),
                                    onPressed: () =>
                                        vm.clearTimedBlock(app.packageName),
                                  )
                                else
                                  TextButton(
                                    onPressed: () => _pickTimedBlockForApp(
                                        context,
                                        vm,
                                        app.packageName,
                                        app.appName),
                                    child: const Text('Timer'),
                                  ),
                                IconButton(
                                  tooltip: isManual ? 'Unblock' : 'Block App',
                                  icon: Icon(
                                    isManual
                                        ? Icons.lock_rounded
                                        : Icons.lock_open_rounded,
                                    size: 20,
                                    color: isManual
                                        ? SkillOraColors.primary
                                        : SkillOraColors.textSecondary,
                                  ),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    vm.toggleManualBlock(app.packageName);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],

                const SizedBox(height: SkillOraSpacing.xxl),
                const SectionHeader(title: 'All Apps'),
                const SizedBox(height: SkillOraSpacing.sm),
                TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: 'Search apps...',
                  ),
                ),
                const SizedBox(height: SkillOraSpacing.md),
                if (filteredInstalled.isNotEmpty)
                  GroupedListContainer(
                    children: filteredInstalled.map((app) {
                      final manual =
                          vm.isPackageManuallyBlocked(app.packageName);
                      final timedLeft =
                          vm.timedBlockRemainingMinutes(app.packageName);
                      return ListTile(
                        title: Text(
                          app.appName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: (timedLeft != null || manual)
                            ? Text(
                                timedLeft != null
                                    ? 'Blocked for ${timedLeft}m'
                                    : 'Blocked',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: SkillOraColors.primary,
                                ),
                              )
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: () => _pickTimedBlockForApp(context,
                                  vm, app.packageName, app.appName),
                              child: const Text('Timer'),
                            ),
                            Switch(
                              value: manual,
                              onChanged: (_) {
                                HapticFeedback.selectionClick();
                                vm.toggleManualBlock(app.packageName);
                              },
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
            ),
        );

        if (widget.embedded) return body;

        return Scaffold(
          backgroundColor: SkillOraColors.clayCanvas,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClayPageHeader(
                  title: 'App Shield',
                  trailing: ClayIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh Usage',
                    onTap: vm.refreshScreenTime,
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickTimedBlockForApp(
    BuildContext context,
    ShieldViewModel vm,
    String packageName,
    String appName,
  ) =>
      _showTimedBlockPopup(context, vm, packageName, appName);

  Future<void> _showAddScheduleDialog(
      BuildContext context, ShieldViewModel vm) async {
    final labelCtrl = TextEditingController(text: 'Deep Work Block');
    TimeOfDay start = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 17, minute: 0);
    final selectedPkgs = <String>{};
    final selectedDays = <int>{1, 2, 3, 4, 5};

    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Create Focus Schedule',
                        style: TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: labelCtrl,
                  decoration: const InputDecoration(labelText: 'Schedule Name'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                              context: ctx, initialTime: start);
                          if (picked != null) {
                            setModalState(() => start = picked);
                          }
                        },
                        child: Text('From: ${start.format(ctx)}'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                              context: ctx, initialTime: end);
                          if (picked != null) setModalState(() => end = picked);
                        },
                        child: Text('To: ${end.format(ctx)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: const {
                    1: 'M',
                    2: 'T',
                    3: 'W',
                    4: 'T',
                    5: 'F',
                    6: 'S',
                    7: 'S'
                  }.entries.map((e) {
                    final active = selectedDays.contains(e.key);
                    return FilterChip(
                      label: Text(e.value),
                      selected: active,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : SkillOraColors.textPrimary,
                      ),
                      onSelected: (v) {
                        setModalState(() {
                          if (v) {
                            selectedDays.add(e.key);
                          } else {
                            selectedDays.remove(e.key);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                const Text('Select apps to block:',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView.builder(
                    itemCount: vm.installedApps.length,
                    itemBuilder: (_, idx) {
                      final app = vm.installedApps[idx];
                      final checked = selectedPkgs.contains(app.packageName);
                      return CheckboxListTile(
                        dense: true,
                        title: Text(app.appName),
                        value: checked,
                        onChanged: (v) {
                          setModalState(() {
                            if (v == true) {
                              selectedPkgs.add(app.packageName);
                            } else {
                              selectedPkgs.remove(app.packageName);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                FilledButton(
                  onPressed: () async {
                    if (selectedPkgs.isEmpty) return;
                    final rule = BlockerScheduleRule(
                      id: 'sched_${DateTime.now().millisecondsSinceEpoch}',
                      label: labelCtrl.text.trim().isEmpty
                          ? 'Work Block'
                          : labelCtrl.text.trim(),
                      packages: selectedPkgs.toList(),
                      startMinutes: start.hour * 60 + start.minute,
                      endMinutes: end.hour * 60 + end.minute,
                      daysOfWeek: selectedDays.toList()..sort(),
                      enabled: true,
                    );
                    HapticFeedback.lightImpact();
                    Navigator.pop(ctx);
                    await vm.addScheduleRule(rule);
                  },
                  child: const Text('Save Schedule'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionsSetupCard extends StatelessWidget {
  const _PermissionsSetupCard({
    required this.hasUsageStats,
    required this.hasAccessibility,
    required this.onEnableUsage,
    required this.onEnableAccessibility,
    required this.onOpenAppInfo,
  });

  final bool hasUsageStats;
  final bool hasAccessibility;
  final VoidCallback onEnableUsage;
  final VoidCallback onEnableAccessibility;
  final VoidCallback onOpenAppInfo;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: clayBoxDecoration(radius: 24, color: SkillOraColors.primarySoft),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.security_rounded, color: SkillOraColors.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Permissions Needed',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Allow usage and blocking access so App Shield works.',
            style: TextStyle(fontSize: 13.5, color: SkillOraColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!hasUsageStats)
                FilledButton.icon(
                  onPressed: onEnableUsage,
                  icon: const Icon(Icons.bar_chart_rounded, size: 18),
                  label: const Text('Allow Usage'),
                ),
              if (!hasAccessibility)
                OutlinedButton.icon(
                  onPressed: onEnableAccessibility,
                  icon: const Icon(Icons.accessibility_new_rounded, size: 18),
                  label: const Text('Allow Blocking'),
                ),
              if (!hasAccessibility)
                TextButton(
                  onPressed: onOpenAppInfo,
                  child: const Text('App Info'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InteractiveWeeklyBarChart extends StatelessWidget {
  const _InteractiveWeeklyBarChart({
    required this.points,
    required this.selectedIndex,
    required this.onSelectDay,
  });

  final List<DailyScreenPoint> points;
  final int selectedIndex;
  final ValueChanged<int> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final maxMin = points.fold<int>(60, (m, p) => p.minutes > m ? p.minutes : m);
    return SizedBox(
      height: 112,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(points.length, (i) {
          final pt = points[i];
          final isSelected = i == selectedIndex;
          final frac = (pt.minutes / maxMin).clamp(0.08, 1.0);
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelectDay(i),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${(pt.minutes / 60).toStringAsFixed(1)}h',
                    style: TextStyle(
                      fontSize: 10,
                      color: isSelected
                          ? SkillOraColors.textPrimary
                          : SkillOraColors.textTertiary,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    child: FractionallySizedBox(
                      heightFactor: frac,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: isSelected ? 24 : 20,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? SkillOraColors.primary
                              : SkillOraColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(6),
                          border: isSelected
                              ? null
                              : Border.all(color: SkillOraColors.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pt.dayLabel,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected
                          ? SkillOraColors.textPrimary
                          : SkillOraColors.textSecondary,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Opens the searchable All Apps pop-up so users on Focus & Shield can block or
/// set timers on any installed app right from the bottom action button.
Future<void> showAllAppsPopup(
  BuildContext context,
  ShieldViewModel vm,
) async {
  if (vm.installedApps.isEmpty) {
    vm.refreshInstalledApps();
  }
  String query = '';
  await showClayPopupDialog<void>(
    context: context,
    backgroundColor: SkillOraColors.clayCanvas,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setPopupState) {
        return ListenableBuilder(
          listenable: vm,
          builder: (ctx, _) {
            final filtered = vm.installedApps.where((a) {
              if (query.isEmpty) return true;
              return a.appName.toLowerCase().contains(query.toLowerCase());
            }).toList();

            return SizedBox(
              height: MediaQuery.sizeOf(ctx).height * 0.76,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.apps_rounded,
                          color: SkillOraColors.primary,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'All Apps',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh Apps',
                          onPressed: vm.refreshInstalledApps,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: TextField(
                      onChanged: (v) => setPopupState(() => query = v),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search_rounded),
                        hintText: 'Search apps...',
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'No apps found',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: SkillOraColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    onPressed: vm.refreshInstalledApps,
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Reload Apps'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final app = filtered[idx];
                              final manual =
                                  vm.isPackageManuallyBlocked(app.packageName);
                              final timedLeft = vm.timedBlockRemainingMinutes(
                                  app.packageName);
                              return Container(
                                decoration: clayBoxDecoration(radius: 18),
                                child: ListTile(
                                  title: Text(
                                    app.appName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: (timedLeft != null || manual)
                                      ? Text(
                                          timedLeft != null
                                              ? 'Blocked for ${timedLeft}m'
                                              : 'Blocked',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: SkillOraColors.primary,
                                          ),
                                        )
                                      : null,
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: () => _showTimedBlockPopup(
                                          ctx,
                                          vm,
                                          app.packageName,
                                          app.appName,
                                        ),
                                        child: const Text('Timer'),
                                      ),
                                      Switch(
                                        value: manual,
                                        onChanged: (_) {
                                          HapticFeedback.selectionClick();
                                          vm.toggleManualBlock(app.packageName);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}

Future<void> _showTimedBlockPopup(
  BuildContext context,
  ShieldViewModel vm,
  String packageName,
  String appName,
) async {
  final customMinCtrl = TextEditingController();
  await showClayPopupDialog<void>(
    context: context,
    backgroundColor: SkillOraColors.surface,
    builder: (ctx) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Block $appName For...',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800),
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
            children: [15, 30, 60, 120, 240, 480].map((min) {
              return OutlinedButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  Navigator.pop(ctx);
                  vm.setTimedBlock(packageName, Duration(minutes: min));
                },
                child: Text(formatMinutesCompact(min)),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: customMinCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Custom minutes',
                    hintText: 'e.g. 90',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () {
                  final mins = int.tryParse(customMinCtrl.text.trim()) ?? 0;
                  if (mins <= 0) return;
                  HapticFeedback.lightImpact();
                  Navigator.pop(ctx);
                  vm.setTimedBlock(packageName, Duration(minutes: mins));
                },
                child: const Text('Apply'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
