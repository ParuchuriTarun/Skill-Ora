import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../data/services/sound_fx.dart';
import '../../../../domain/models/focus_models.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/progress_ring.dart';
import '../view_models/life_view_model.dart';

class LifeScreen extends StatefulWidget {
  const LifeScreen({
    super.key,
    required this.viewModel,
    this.subTabListenable,
    this.onTabChanged,
    this.initialTab = 0,
  });

  final LifeViewModel viewModel;
  final ValueListenable<int>? subTabListenable;
  final ValueChanged<int>? onTabChanged;
  final int initialTab;

  @override
  State<LifeScreen> createState() => LifeScreenState();
}

class LifeScreenState extends State<LifeScreen> {
  late int _tab =
      (widget.subTabListenable?.value ?? widget.initialTab).clamp(0, 1);
  late final PageController _pageCtrl = PageController(initialPage: _tab);
  int? _selectedStepDay;

  /// Invoked by the `+` button docked beside the bottom panel on Alarms.
  Future<void> openAddAlarm(BuildContext context) async {
    await _showAddAlarmDialog(context, widget.viewModel);
  }

  @override
  void initState() {
    super.initState();
    widget.subTabListenable?.addListener(_onExternalSubTab);
  }

  @override
  void didUpdateWidget(covariant LifeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subTabListenable != widget.subTabListenable) {
      oldWidget.subTabListenable?.removeListener(_onExternalSubTab);
      widget.subTabListenable?.addListener(_onExternalSubTab);
    }
  }

  void _onExternalSubTab() {
    final target = (widget.subTabListenable?.value ?? 0).clamp(0, 1);
    _selectTab(target);
  }

  void _selectTab(int next) {
    if (next == _tab) return;
    setState(() => _tab = next);
    widget.onTabChanged?.call(next);
    if (_pageCtrl.hasClients) {
      _pageCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuart,
      );
    }
    if (next == 0) {
      widget.viewModel.refreshSteps();
    }
  }

  @override
  void dispose() {
    widget.subTabListenable?.removeListener(_onExternalSubTab);
    _pageCtrl.dispose();
    super.dispose();
  }

  String get _headerTitle => _tab == 0 ? 'Walking' : 'Alarms';

  IconData get _headerIcon =>
      _tab == 0 ? Icons.directions_walk_rounded : Icons.alarm_rounded;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return Scaffold(
          backgroundColor: SkillOraColors.clayCanvas,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClayPageHeader(
                title: _headerTitle,
                icon: _headerIcon,
                bottom: ClaySegmentedNavbar(
                  selectedIndex: _tab,
                  onSelected: _selectTab,
                  items: const [
                    ClayNavItem(
                      icon: Icons.directions_walk_rounded,
                      label: 'Walking',
                    ),
                    ClayNavItem(
                      icon: Icons.alarm_rounded,
                      label: 'Alarms',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ClipRect(
                  child: ResponsiveBody(
                    child: PageView(
                      controller: _pageCtrl,
                      onPageChanged: (idx) {
                        if (idx != _tab) {
                          setState(() => _tab = idx);
                          widget.onTabChanged?.call(idx);
                          if (idx == 0) vm.refreshSteps();
                        }
                      },
                      children: [
                        _LifeKeepAlive(
                          child: _HealthTab(
                            vm: vm,
                            selectedDay: _selectedStepDay,
                            onSelectDay: (idx) =>
                                setState(() => _selectedStepDay = idx),
                          ),
                        ),
                        _LifeKeepAlive(
                          child: _AlarmsTab(
                            vm: vm,
                            onAddAlarm: () => _showAddAlarmDialog(context, vm),
                          ),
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

  Future<void> _showAddAlarmDialog(
      BuildContext context, LifeViewModel vm) async {
    TimeOfDay selectedTime = TimeOfDay.now();
    final labelCtrl = TextEditingController(text: 'Morning Study Session');
    final days = <int>{};

    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Set Alarm',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(
                      context: ctx, initialTime: selectedTime);
                  if (picked != null) {
                    setModalState(() => selectedTime = picked);
                  }
                },
                icon: const Icon(Icons.access_time_rounded),
                label: Text(
                  selectedTime.format(ctx),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alarm Label',
                ),
              ),
              const SizedBox(height: 12),
              const Text('Repeat (leave empty for one-time alarm):',
                  style: TextStyle(
                      fontSize: 12.5, color: SkillOraColors.textSecondary)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: const {
                  1: 'Mon',
                  2: 'Tue',
                  3: 'Wed',
                  4: 'Thu',
                  5: 'Fri',
                  6: 'Sat',
                  7: 'Sun'
                }.entries.map((e) {
                  final sel = days.contains(e.key);
                  return FilterChip(
                    label: Text(e.value),
                    selected: sel,
                    labelStyle: TextStyle(
                      color: sel ? Colors.white : SkillOraColors.textPrimary,
                    ),
                    onSelected: (v) {
                      setModalState(() {
                        if (v) {
                          days.add(e.key);
                        } else {
                          days.remove(e.key);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  final alarm = StudyAlarm(
                    id: 'alarm_${DateTime.now().millisecondsSinceEpoch}',
                    hour: selectedTime.hour,
                    minute: selectedTime.minute,
                    label: labelCtrl.text.trim().isEmpty
                        ? 'Study Alarm'
                        : labelCtrl.text.trim(),
                    daysOfWeek: days.toList()..sort(),
                    enabled: true,
                  );
                  HapticFeedback.lightImpact();
                  Navigator.pop(ctx);
                  await vm.saveAlarm(alarm);
                },
                child: const Text('Save & Schedule Alarm'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LifeKeepAlive extends StatefulWidget {
  const _LifeKeepAlive({required this.child});

  final Widget child;

  @override
  State<_LifeKeepAlive> createState() => _LifeKeepAliveState();
}

class _LifeKeepAliveState extends State<_LifeKeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _HealthTab extends StatelessWidget {
  const _HealthTab({
    required this.vm,
    required this.selectedDay,
    required this.onSelectDay,
  });

  final LifeViewModel vm;
  final int? selectedDay;
  final ValueChanged<int> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final s = vm.steps;
    final pct = (vm.stepProgress * 100).round();
    final activeIdx =
        selectedDay ?? (s.history.isNotEmpty ? s.history.length - 1 : 0);

    return RefreshIndicator(
      onRefresh: vm.refreshSteps,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
        children: [
          if (!s.hasPermission)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SkillOraColors.surfaceAlt,
                borderRadius: BorderRadius.circular(SkillOraRadii.lg),
                border: Border.all(color: SkillOraColors.primary),
              ),
              child: Row(
                children: [
                  const Icon(Icons.directions_walk_rounded,
                      color: SkillOraColors.primary),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Allow step tracking to count your steps.',
                      style: TextStyle(fontSize: 13.5),
                    ),
                  ),
                  FilledButton(
                    onPressed: vm.requestPermissionsAndReload,
                    child: const Text('Allow'),
                  ),
                ],
              ),
            ),

          // Signature Step Ring Hero
          Container(
            padding: const EdgeInsets.all(SkillOraSpacing.xl),
            decoration: clayBoxDecoration(radius: 26),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Flexible(
                      child: Text(
                        'Daily Steps',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: SkillOraColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => _editStepGoal(context, vm),
                      icon: const Icon(Icons.flag_rounded, size: 15),
                      label: Text(
                          'Goal ${NumberFormat('#,###').format(vm.stepGoal)}'),
                    ),
                  ],
                ),
                const SizedBox(height: SkillOraSpacing.md),
                ProgressRing(
                  progress: vm.stepProgress,
                  color: SkillOraColors.primary,
                  size: 178,
                  strokeWidth: 11,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        NumberFormat('#,###').format(s.todaySteps),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        '$pct% of daily goal',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: SkillOraColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SkillOraSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: _HealthStat(
                        label: 'Distance',
                        value: '${vm.estimatedDistanceKm.toStringAsFixed(2)} km',
                      ),
                    ),
                    Expanded(
                      child: _HealthStat(
                        label: 'Calories',
                        value: '${vm.estimatedCalories} kcal',
                      ),
                    ),
                    Expanded(
                      child: _HealthStat(
                        label: 'Tracking',
                        value: !s.hasSensor
                            ? 'Off'
                            : (s.hasPermission ? 'Live' : 'Allow'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: SkillOraSpacing.md),

          // Interactive 7-Day Step History
          Container(
            padding: const EdgeInsets.all(16),
            decoration: clayBoxDecoration(radius: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Last 7 Days',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SkillOraColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    if (activeIdx >= 0 && activeIdx < s.history.length)
                      Text(
                        '${s.history[activeIdx].dayLabel}: ${NumberFormat('#,###').format(s.history[activeIdx].steps)} steps',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 112,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(s.history.length, (i) {
                      final pt = s.history[i];
                      final isSelected = i == activeIdx;
                      final maxS = vm.stepGoal.clamp(1000, 50000);
                      final frac = (pt.steps / maxS).clamp(0.08, 1.0);
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelectDay(i);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                pt.steps >= 1000
                                    ? '${(pt.steps / 1000).toStringAsFixed(1)}k'
                                    : '${pt.steps}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isSelected
                                      ? SkillOraColors.textPrimary
                                      : SkillOraColors.textTertiary,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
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
                                          : Border.all(
                                              color: SkillOraColors.border),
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
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: SkillOraSpacing.md),

          // Hydration Tracker with tappable droplet indicators
          Container(
            padding: const EdgeInsets.all(16),
            decoration: clayBoxDecoration(radius: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.water_drop_rounded,
                        color: SkillOraColors.primary, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Hydration Today',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    Text(
                      '${vm.waterGlasses} / 8 glasses',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(8, (idx) {
                    final filled = idx < vm.waterGlasses;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        SoundFx.toggle();
                        final target = filled ? idx : idx + 1;
                        vm.changeWater(target - vm.waterGlasses);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 34,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: filled
                              ? SkillOraColors.primary
                              : SkillOraColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: filled
                                ? SkillOraColors.primary
                                : SkillOraColors.border,
                          ),
                        ),
                        child: Icon(
                          filled
                              ? Icons.water_drop_rounded
                              : Icons.water_drop_outlined,
                          size: 18,
                          color: filled
                              ? Colors.white
                              : SkillOraColors.textTertiary,
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editStepGoal(BuildContext context, LifeViewModel vm) async {
    final ctrl = TextEditingController(text: '${vm.stepGoal}');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Daily Step Goal'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Steps per day'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final g = int.tryParse(ctrl.text.trim());
              if (g != null && g >= 1000) {
                vm.updateStepGoal(g);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _HealthStat extends StatelessWidget {
  const _HealthStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15.5,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
              color: SkillOraColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}

class _AlarmsTab extends StatelessWidget {
  const _AlarmsTab({
    required this.vm,
    required this.onAddAlarm,
  });

  final LifeViewModel vm;
  final VoidCallback onAddAlarm;

  @override
  Widget build(BuildContext context) {
    if (vm.alarms.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
        children: [
          ClayCard(
            onTap: onAddAlarm,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: clayBoxDecoration(isCircle: true, active: true),
                  alignment: Alignment.center,
                  child: const Icon(Icons.alarm_rounded,
                      size: 32, color: Colors.white),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Schedule Study Alarms',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tap + to set an alarm.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SkillOraColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
      children: [
        GroupedListContainer(
          children: vm.alarms.map((alarm) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alarm.formattedTime,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: alarm.enabled
                                ? SkillOraColors.textPrimary
                                : SkillOraColors.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${alarm.label}  •  ${alarm.repeatSummary}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: SkillOraColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: alarm.enabled,
                    onChanged: (_) {
                      HapticFeedback.selectionClick();
                      SoundFx.toggle();
                      vm.toggleAlarm(alarm);
                    },
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Delete alarm',
                    icon: const Icon(Icons.delete_outline,
                        color: SkillOraColors.textTertiary),
                    onPressed: () => vm.deleteAlarm(alarm.id),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
