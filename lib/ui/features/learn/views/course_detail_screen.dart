import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../domain/models/course.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/progress_ring.dart';
import '../view_models/learn_view_model.dart';
import 'video_session_screen.dart';

class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({
    super.key,
    required this.courseId,
    required this.viewModel,
  });

  final String courseId;
  final LearnViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final course = viewModel.courses
            .cast<Course?>()
            .firstWhere((c) => c?.id == courseId, orElse: () => null);
        if (course == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Course')),
            body: const Center(child: Text('Course removed')),
          );
        }

        final pct = (course.progress * 100).round();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              course.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: 'Delete Course',
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Course?'),
                      content: Text(
                        'Remove "${course.title}" and all its saved notes?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await viewModel.deleteCourse(course.id);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: ResponsiveBody(
            child: Column(
              children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: clayBoxDecoration(radius: 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${course.completedCount}/${course.videos.length} Videos Watched',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '$pct%',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: SkillOraColors.primary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressBar(
                        value: course.progress,
                        color: SkillOraColors.primary,
                        height: 8,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Tap any video to watch and write post-session notes. Drag handle to reorder.',
                        style: TextStyle(
                          color: SkillOraColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showAddVideoDialog(context, course.id),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Video One by One'),
                  ),
                ),
              ),
              Expanded(
                child: course.videos.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.playlist_add_rounded,
                                  size: 48, color: SkillOraColors.primary),
                              const SizedBox(height: 12),
                              const Text(
                                'No videos in this course yet',
                                style: TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Tap "+ Add Video One by One" above to add YouTube videos in order.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: SkillOraColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                        itemCount: course.videos.length,
                        onReorderItem: (oldIndex, newIndex) {
                          final adjusted =
                              newIndex > oldIndex ? newIndex + 1 : newIndex;
                          viewModel.reorderVideos(
                              course.id, oldIndex, adjusted);
                        },
                        itemBuilder: (ctx, index) {
                          final video = course.videos[index];
                          return _VideoOrderTile(
                            key: ValueKey(video.id),
                            index: index,
                            video: video,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => VideoSessionScreen(
                                    courseId: course.id,
                                    videoId: video.id,
                                    viewModel: viewModel,
                                  ),
                                ),
                              );
                            },
                            onDelete: () => viewModel.deleteVideo(video.id),
                          );
                        },
                      ),
              ),
            ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddVideoDialog(
      BuildContext context, String courseId) async {
    final urlCtrl = TextEditingController();
    final titleCtrl = TextEditingController();

    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.surface,
      builder: (ctx) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Add YouTube Video',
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
                controller: urlCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'YouTube Video Link',
                  hintText: 'https://www.youtube.com/watch?v=... or youtu.be/...',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Custom Title (optional, auto-fetches from YouTube)',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  if (urlCtrl.text.trim().isEmpty) return;
                  HapticFeedback.lightImpact();
                  Navigator.pop(ctx);
                  await viewModel.addVideoToCourse(
                    courseId: courseId,
                    youtubeUrl: urlCtrl.text.trim(),
                    customTitle: titleCtrl.text.trim(),
                  );
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Video in Order'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VideoOrderTile extends StatelessWidget {
  const _VideoOrderTile({
    super.key,
    required this.index,
    required this.video,
    required this.onTap,
    required this.onDelete,
  });

  final int index;
  final CourseVideo video;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final hasNotes = video.notes.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PressableScale(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: SkillOraColors.surface,
            borderRadius: BorderRadius.circular(SkillOraRadii.md),
            border: Border.all(color: SkillOraColors.border),
          ),
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              // Clean thumbnail with #order badge (no checkbox!)
              Container(
                width: 96,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: SkillOraColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (video.thumbnailUrl.isNotEmpty)
                      SmoothNetworkImage(
                        url: video.thumbnailUrl,
                        fit: BoxFit.cover,
                        fallbackIconSize: 22,
                      )
                    else
                      Container(
                        color: SkillOraColors.surfaceAlt,
                        child: const Icon(Icons.play_arrow_rounded,
                            color: SkillOraColors.textTertiary),
                      ),
                    Positioned(
                      left: 4,
                      top: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '#${index + 1}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: SkillOraColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (video.durationLabel.isNotEmpty)
                          Text(
                            video.durationLabel,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: SkillOraColors.textSecondary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        if (hasNotes)
                          const Text(
                            'Notes',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: SkillOraColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        if (video.understandingRating > 0)
                          Text(
                            '${video.understandingRating}/5 clarity',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: SkillOraColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    size: 18, color: SkillOraColors.textTertiary),
                onPressed: onDelete,
              ),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.drag_handle_rounded,
                      color: SkillOraColors.textTertiary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
