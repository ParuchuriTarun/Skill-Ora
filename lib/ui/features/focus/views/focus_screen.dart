import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../data/services/sound_fx.dart';
import '../../../../domain/models/course.dart';
import '../../../../domain/models/focus_models.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/progress_ring.dart';
import '../view_models/focus_view_model.dart';

class FocusScreen extends StatelessWidget {
  const FocusScreen({
    super.key,
    required this.viewModel,
    required this.courses,
    this.embedded = false,
  });

  final FocusViewModel viewModel;
  final List<Course> courses;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final vm = viewModel;
        final body = ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
            children: [
              // Signature Chrono Focus Cockpit
              Container(
                padding: const EdgeInsets.all(SkillOraSpacing.xl),
                decoration: clayBoxDecoration(
                  radius: 26,
                  color: vm.isRunning
                      ? SkillOraColors.primarySoft
                      : SkillOraColors.claySurface,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            vm.activeTopic,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: SkillOraColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: vm.isRunning
                              ? null
                              : () => _pickTopicDialog(context, vm),
                          child: const Text('Topic'),
                        ),
                      ],
                    ),
                    const SizedBox(height: SkillOraSpacing.xl),
                    GestureDetector(
                      onTap: vm.isRunning
                          ? null
                          : () => _pickDurationDialog(context, vm),
                      child: ProgressRing(
                        progress: vm.timerProgress,
                        color: SkillOraColors.primary,
                        size: 184,
                        strokeWidth: 10,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              vm.formattedTimer,
                              style: const TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            if (vm.isRunning) ...[
                              const SizedBox(height: 6),
                              const StatusPill(
                                label: 'Focusing',
                                filled: true,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: SkillOraSpacing.lg),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Block distracting apps',
                        style: TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w600),
                      ),
                      value: vm.blockAppsDuringFocus,
                      onChanged: vm.isRunning
                          ? null
                          : (v) {
                              HapticFeedback.selectionClick();
                              SoundFx.toggle();
                              vm.setBlockAppsDuringFocus(v);
                            },
                    ),
                    const SizedBox(height: SkillOraSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              SoundFx.tap();
                              if (vm.isRunning) {
                                vm.pauseOrResetTimer(reset: false);
                              } else {
                                vm.startTimer();
                              }
                            },
                            icon: Icon(vm.isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded),
                            label: Text(vm.isRunning ? 'Pause' : 'Start Focus'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: () => vm.pauseOrResetTimer(reset: true),
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SkillOraSpacing.md),

              // Compact Two-Stat Summary Strip
              GroupedListContainer(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Focus Today',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: SkillOraColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatMinutesCompact(vm.focusMinutesToday),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 36,
                          color: SkillOraColors.border,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tasks Done',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: SkillOraColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${vm.completedTasksToday} / ${vm.tasks.length}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: SkillOraSpacing.xxl),
              const SectionHeader(title: 'Tasks'),
              const SizedBox(height: SkillOraSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _showAddTaskDialog(context, vm),
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: const Text('Add Task'),
                ),
              ),
              const SizedBox(height: SkillOraSpacing.md),
              if (vm.tasks.isEmpty)
                GroupedListContainer(
                  children: [
                    ListTile(
                      onTap: () => _showAddTaskDialog(context, vm),
                      leading: const Icon(Icons.task_alt_rounded,
                          color: SkillOraColors.primary),
                      title: const Text('No tasks yet'),
                      subtitle: const Text('Tap to add a study task'),
                    ),
                  ],
                )
              else
                GroupedListContainer(
                  children: vm.tasks.map((t) => _TaskRow(task: t, vm: vm)).toList(),
                ),

              if (vm.sessions.isNotEmpty) ...[
                const SizedBox(height: SkillOraSpacing.xxl),
                const SectionHeader(title: 'Recent Sessions'),
                const SizedBox(height: SkillOraSpacing.sm),
                GroupedListContainer(
                  children: vm.sessions.take(5).map((s) {
                    return ListTile(
                      leading: const Icon(Icons.check_circle_rounded,
                          color: SkillOraColors.primary, size: 20),
                      title: Text(
                        s.courseTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: Text(
                        '${s.minutes}m',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        );

        if (embedded) return body;

        return Scaffold(
          backgroundColor: SkillOraColors.clayCanvas,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ClayPageHeader(title: 'Focus & Tasks'),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickDurationDialog(
      BuildContext context, FocusViewModel vm) async {
    int mins = vm.selectedMinutes;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Session Length'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$mins min',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: SkillOraColors.primary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 8),
              Slider(
                value: mins.toDouble(),
                min: 5,
                max: 120,
                divisions: 23,
                onChanged: (v) => setDialogState(() => mins = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                vm.setPresetMinutes(mins);
                Navigator.pop(ctx);
              },
              child: const Text('Set'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTopicDialog(BuildContext context, FocusViewModel vm) async {
    final ctrl = TextEditingController(text: vm.activeTopic);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Focus Topic'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                labelText: 'What are you studying?',
              ),
            ),
            if (courses.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: courses.take(4).map((c) {
                  return ActionChip(
                    label: Text(c.title, overflow: TextOverflow.ellipsis),
                    onPressed: () => ctrl.text = c.title,
                  );
                }).toList(),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              vm.setActiveTopic(ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Set Topic'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddTaskDialog(
      BuildContext context, FocusViewModel vm) async {
    final titleCtrl = TextEditingController();
    int priority = 1;
    String dueLabel = 'Today';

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
                      'Add Study Task',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Task Title',
                  hintText: 'e.g. Complete Lecture 4 and write summary notes',
                ),
              ),
              const SizedBox(height: 12),
              ClaySegmentedNavbar(
                selectedIndex: priority == 2 ? 1 : 0,
                onSelected: (idx) =>
                    setModalState(() => priority = idx == 1 ? 2 : 1),
                items: const [
                  ClayNavItem(label: 'Normal'),
                  ClayNavItem(label: 'High Priority'),
                ],
              ),
              const SizedBox(height: 10),
              ClaySegmentedNavbar(
                selectedIndex:
                    const ['Today', 'Tomorrow', 'This Week'].indexOf(dueLabel),
                onSelected: (idx) => setModalState(
                  () => dueLabel = const ['Today', 'Tomorrow', 'This Week'][idx],
                ),
                items: const [
                  ClayNavItem(label: 'Today'),
                  ClayNavItem(label: 'Tomorrow'),
                  ClayNavItem(label: 'This Week'),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  HapticFeedback.lightImpact();
                  Navigator.pop(ctx);
                  await vm.addTask(
                    title: titleCtrl.text,
                    priority: priority,
                    dueLabel: dueLabel,
                  );
                },
                child: const Text('Save Task'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task, required this.vm});

  final StudyTask task;
  final FocusViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => vm.deleteTask(task.id),
      background: Container(
        color: SkillOraColors.primary,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: ListTile(
        leading: Checkbox(
          value: task.isDone,
          onChanged: (_) {
            HapticFeedback.lightImpact();
            vm.toggleTask(task);
          },
        ),
        title: Text(
          task.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: task.isDone ? TextDecoration.lineThrough : null,
            color: task.isDone
                ? SkillOraColors.textTertiary
                : SkillOraColors.textPrimary,
          ),
        ),
        subtitle: Row(
          children: [
            Text(
              task.dueLabel,
              style: const TextStyle(
                  fontSize: 12, color: SkillOraColors.textSecondary),
            ),
            if (task.priority == 2) ...[
              const SizedBox(width: 8),
              const Text(
                'HIGH',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: SkillOraColors.textPrimary,
                ),
              ),
            ],
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline,
              size: 19, color: SkillOraColors.textTertiary),
          onPressed: () => vm.deleteTask(task.id),
        ),
      ),
    );
  }
}
