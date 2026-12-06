import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/app_theme.dart';

/// Reorders [goals] using Flutter `ReorderableListView` index conventions.
void reorderGoalList(List<String> goals, int oldIndex, int newIndex) {
  var target = newIndex;
  if (target > oldIndex) target -= 1;
  final item = goals.removeAt(oldIndex);
  goals.insert(target.clamp(0, goals.length), item);
}

/// "Tags" style input (like YouTube's video tags field): every goal becomes a
/// removable chip, and the text field sits after the chips for the next one.
///
/// This widget is purely presentational. The parent owns the list, decides
/// what counts as a valid/duplicate goal, and supplies [notice] feedback.
class GoalTagInput extends StatelessWidget {
  const GoalTagInput({
    super.key,
    required this.goals,
    required this.controller,
    required this.focusNode,
    required this.maxGoals,
    required this.notice,
    required this.onChanged,
    required this.onCommit,
    required this.onRemove,
    required this.onRemoveLast,
    this.onReorder,
    this.isGoalVisible,
    this.onToggleVisibility,
  });

  final List<String> goals;
  final TextEditingController controller;
  final FocusNode focusNode;
  final int maxGoals;

  /// Short feedback message (e.g. "Already added"). Null shows the usage hint.
  final String? notice;
  final ValueChanged<String> onChanged;
  final VoidCallback onCommit;
  final ValueChanged<String> onRemove;
  final VoidCallback onRemoveLast;
  final void Function(int oldIndex, int newIndex)? onReorder;
  final bool Function(String goal)? isGoalVisible;
  final ValueChanged<String>? onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([focusNode, controller]),
      builder: (context, _) {
        final focused = focusNode.hasFocus;
        final hasText = controller.text.trim().isNotEmpty;
        final atLimit = goals.length >= maxGoals;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: focusNode.requestFocus,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            decoration: BoxDecoration(
              color: focused ? SkillOraColors.surface : SkillOraColors.surfaceAlt,
              borderRadius: BorderRadius.circular(SkillOraRadii.lg),
              border: Border.all(
                color: focused ? SkillOraColors.primary : SkillOraColors.border,
                width: focused ? 1.6 : 1,
              ),
              boxShadow: focused
                  ? [
                      BoxShadow(
                        color: SkillOraColors.primary.withValues(alpha: 0.14),
                        blurRadius: 16,
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : const [],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: goals.isEmpty
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: goals.isNotEmpty &&
                                  onReorder != null &&
                                  (goals.length > 1 ||
                                      onToggleVisibility != null)
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: const Text(
                                        'GOAL ORDER',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.7,
                                          color: SkillOraColors.textTertiary,
                                        ),
                                      ),
                                    ),
                                    ReorderableListView.builder(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      buildDefaultDragHandles: false,
                                      itemCount: goals.length,
                                      onReorder: onReorder!,
                                      itemBuilder: (context, index) {
                                        final g = goals[index];
                                        return Padding(
                                          key: ValueKey(
                                            'order-${g.toLowerCase()}',
                                          ),
                                          padding:
                                              const EdgeInsets.only(bottom: 6),
                                          child: _OrderedGoalTile(
                                            index: index,
                                            total: goals.length,
                                            label: g,
                                            visibleOnOverview:
                                                isGoalVisible?.call(g) ?? true,
                                            onToggleVisibility:
                                                onToggleVisibility != null
                                                    ? () => onToggleVisibility!(g)
                                                    : null,
                                            onRemove: () => onRemove(g),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                )
                              : SizedBox(
                                  width: double.infinity,
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final g in goals)
                                        _GoalTag(
                                          key: ValueKey(g.toLowerCase()),
                                          label: g,
                                          onRemove: () => onRemove(g),
                                        ),
                                    ],
                                  ),
                                ),
                        ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
                  decoration: BoxDecoration(
                    color: SkillOraColors.surface,
                    borderRadius: BorderRadius.circular(SkillOraRadii.md),
                    border: Border.all(
                      color: hasText || focused
                          ? SkillOraColors.primary
                          : SkillOraColors.border,
                      width: hasText || focused ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      AnimatedScale(
                        scale: hasText ? 1.15 : (focused ? 1.05 : 1.0),
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          hasText
                              ? Icons.flag_rounded
                              : Icons.edit_note_rounded,
                          size: 20,
                          color: hasText || focused
                              ? SkillOraColors.primary
                              : SkillOraColors.textTertiary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Focus(
                          canRequestFocus: false,
                          skipTraversal: true,
                          onKeyEvent: (node, event) {
                            // Backspace on an empty field removes the last tag.
                            if (event is KeyDownEvent &&
                                event.logicalKey ==
                                    LogicalKeyboardKey.backspace &&
                                controller.text.isEmpty &&
                                goals.isNotEmpty) {
                              onRemoveLast();
                              return KeyEventResult.handled;
                            }
                            return KeyEventResult.ignored;
                          },
                          child: TextField(
                            controller: controller,
                            focusNode: focusNode,
                            enabled: true,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.done,
                            onChanged: onChanged,
                            // Keeps the keyboard open so goals can be added
                            // back-to-back right from the text box.
                            onEditingComplete: () {
                              onCommit();
                              focusNode.requestFocus();
                            },
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: SkillOraColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              filled: false,
                              isDense: true,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 10),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              hintText: goals.isEmpty
                                  ? 'Type a goal & tap Add...'
                                  : (atLimit
                                      ? 'Goal limit reached'
                                      : 'Add another goal...'),
                              hintStyle: const TextStyle(
                                fontSize: 14.5,
                                color: SkillOraColors.textTertiary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Semantics(
                        button: true,
                        enabled: hasText,
                        label: 'Add goal',
                        child: GestureDetector(
                          onTap: hasText
                              ? () {
                                  onCommit();
                                  focusNode.requestFocus();
                                }
                              : null,
                          child: AnimatedScale(
                            scale: hasText ? 1.0 : 0.94,
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutBack,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: hasText
                                    ? SkillOraColors.primary
                                    : SkillOraColors.surfaceAlt,
                                borderRadius:
                                    BorderRadius.circular(SkillOraRadii.sm),
                                border: Border.all(
                                  color: hasText
                                      ? SkillOraColors.primary
                                      : SkillOraColors.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                    color: hasText
                                        ? Colors.white
                                        : SkillOraColors.textTertiary,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Add',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: hasText
                                          ? Colors.white
                                          : SkillOraColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: notice == null
                            ? const SizedBox.shrink(key: ValueKey('empty'))
                            : Align(
                                key: ValueKey(notice),
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  notice!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: SkillOraColors.primary,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    Text(
                      '${goals.length}/$maxGoals',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: SkillOraColors.textSecondary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GoalTag extends StatelessWidget {
  const _GoalTag({super.key, required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width - 110;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.6 + 0.4 * v, child: child),
      ),
      child: Semantics(
        label: 'Goal: $label',
        child: Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: const EdgeInsets.only(left: 12, top: 2, bottom: 2, right: 2),
          decoration: BoxDecoration(
            color: SkillOraColors.primarySoft,
            borderRadius: BorderRadius.circular(SkillOraRadii.pill),
            border: Border.all(color: SkillOraColors.primary),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SkillOraColors.textPrimary,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Remove goal $label',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onRemove,
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(
                      child: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: SkillOraColors.primary,
                      ),
                    ),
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

class _OrderedGoalTile extends StatelessWidget {
  const _OrderedGoalTile({
    required this.index,
    required this.total,
    required this.label,
    required this.visibleOnOverview,
    required this.onToggleVisibility,
    required this.onRemove,
  });

  final int index;
  final int total;
  final String label;
  final bool visibleOnOverview;
  final VoidCallback? onToggleVisibility;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isFirst = index == 0;
    return Semantics(
      label: 'Goal ${index + 1} of $total: $label',
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 4, 2, 4),
          decoration: BoxDecoration(
            color: SkillOraColors.primarySoft,
            borderRadius: BorderRadius.circular(SkillOraRadii.md),
            border: Border.all(
              color: isFirst
                  ? SkillOraColors.primary
                  : SkillOraColors.primaryMuted,
            ),
          ),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Icon(
                    Icons.drag_indicator_rounded,
                    size: 18,
                    color: SkillOraColors.primary,
                  ),
                ),
              ),
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isFirst
                      ? SkillOraColors.primary
                      : SkillOraColors.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: isFirst ? Colors.white : SkillOraColors.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SkillOraColors.textPrimary,
                  ),
                ),
              ),
              if (onToggleVisibility != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 30,
                    height: 30,
                  ),
                  padding: EdgeInsets.zero,
                  tooltip: visibleOnOverview
                      ? 'Hide $label from Overview'
                      : 'Show $label on Overview',
                  onPressed: onToggleVisibility,
                  icon: Icon(
                    visibleOnOverview
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                    size: 17,
                    color: visibleOnOverview
                        ? SkillOraColors.primary
                        : SkillOraColors.textTertiary,
                  ),
                ),
              Semantics(
                button: true,
                label: 'Remove goal $label',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onRemove,
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: Center(
                      child: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: SkillOraColors.primary,
                      ),
                    ),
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
