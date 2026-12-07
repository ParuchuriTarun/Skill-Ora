import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../data/services/sound_fx.dart';
import '../../../../domain/models/course.dart';
import '../../../../domain/models/customization.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/progress_ring.dart';
import '../view_models/learn_view_model.dart';
import '../../onboarding/widgets/onboarding_motion.dart';
import 'video_session_screen.dart';

class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({
    super.key,
    required this.courseId,
    required this.viewModel,
    this.userProfile,
    this.repository,
  });

  final String courseId;
  final LearnViewModel viewModel;
  final UserProfile? userProfile;
  final SkillOraRepository? repository;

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
            backgroundColor: SkillOraColors.clayCanvas,
            appBar: AppBar(title: const Text('Course')),
            body: const Center(child: Text('Course removed')),
          );
        }

        final splashyCfg = userProfile?.splashyConfig ?? const SplashyConfig();
        final currentIndex = course.videos.indexWhere((v) => !v.isCompleted);

        return Scaffold(
          backgroundColor: SkillOraColors.clayCanvas,
          appBar: AppBar(
            backgroundColor: SkillOraColors.clayCanvas,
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
          floatingActionButton: ClayIconButton(
            key: const ValueKey('course_add_video_fab'),
            icon: Icons.add_rounded,
            primary: true,
            size: 58,
            iconSize: 28,
            tooltip: 'Add Video',
            onTap: () => _showAddVideoDialog(context, course.id),
          ),
          body: ResponsiveBody(
            child: course.videos.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 96),
                      child: ClayCard(
                        onTap: () => _showAddVideoDialog(context, course.id),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 30),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: clayBoxDecoration(
                                  isCircle: true, active: true),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.playlist_add_rounded,
                                size: 32,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'No videos in this course yet',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Tap + at the bottom right to start your lesson path.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: SkillOraColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : _DuolingoCoursePath(
                    course: course,
                    currentIndex: currentIndex,
                    splashyConfig: splashyCfg,
                    onTapNode: (index, video) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => VideoSessionScreen(
                            courseId: course.id,
                            videoId: video.id,
                            videoIndex: index,
                            viewModel: viewModel,
                            userProfile: userProfile,
                            repository: repository,
                          ),
                        ),
                      );
                    },
                    onLongPressNode: (index, video) =>
                        _showNodeActions(context, course, index, video),
                  ),
          ),
        );
      },
    );
  }

  Future<void> _showNodeActions(
    BuildContext context,
    Course course,
    int index,
    CourseVideo video,
  ) async {
    await showClayPopupDialog<void>(
      context: context,
      backgroundColor: SkillOraColors.surface,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Lesson #${index + 1}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              video.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: SkillOraColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            if (index > 0)
              ListTile(
                leading: const Icon(Icons.arrow_upward_rounded),
                title: const Text('Move Earlier'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await viewModel.reorderVideos(course.id, index, index - 1);
                },
              ),
            if (index < course.videos.length - 1)
              ListTile(
                leading: const Icon(Icons.arrow_downward_rounded),
                title: const Text('Move Later'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await viewModel.reorderVideos(course.id, index, index + 2);
                },
              ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: SkillOraColors.danger,
              ),
              title: const Text('Remove Video'),
              onTap: () async {
                Navigator.pop(ctx);
                await viewModel.deleteVideo(video.id);
              },
            ),
          ],
        ),
      ),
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
                label: const Text('Add Video'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DuolingoCoursePath extends StatelessWidget {
  const _DuolingoCoursePath({
    required this.course,
    required this.currentIndex,
    required this.splashyConfig,
    required this.onTapNode,
    required this.onLongPressNode,
  });

  final Course course;
  final int currentIndex;
  final SplashyConfig splashyConfig;
  final void Function(int index, CourseVideo video) onTapNode;
  final void Function(int index, CourseVideo video) onLongPressNode;

  static const _stepHeight = 128.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final centerX = totalWidth / 2;
        final maxSwing = (totalWidth * 0.24).clamp(44.0, 92.0);
        final videos = course.videos;
        final totalHeight = videos.length * _stepHeight + 130;

        final nodeCenters = <Offset>[
          for (var i = 0; i < videos.length; i++)
            Offset(
              centerX + math.sin(i * 1.05) * maxSwing,
              i * _stepHeight + 68,
            ),
        ];

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 110),
          child: SizedBox(
            width: totalWidth,
            height: totalHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Connecting Duolingo-style curved path behind nodes
                Positioned.fill(
                  child: CustomPaint(
                    painter: _WindingPathPainter(
                      centers: nodeCenters,
                      completedCount: course.completedCount,
                    ),
                  ),
                ),

                // Companion custom Splashy characters along the open sides of the path
                for (var i = 0; i < videos.length; i++)
                  if (i == 1 || (i > 1 && i % 3 == 1))
                    Positioned(
                      left: nodeCenters[i].dx >= centerX ? 18 : null,
                      right: nodeCenters[i].dx < centerX ? 18 : null,
                      top: nodeCenters[i].dy - 54,
                      child: IgnorePointer(
                        child: Column(
                          children: [
                            FloatingSplashy(
                              height: 92,
                              autoWave: true,
                              mood: i == 1
                                  ? SplashyMood.goals
                                  : SplashyMood.wave,
                              intensity: 0.7,
                              config: splashyConfig,
                            ),
                          ],
                        ),
                      ),
                    ),

                // Circular stepping-stone video nodes
                for (var i = 0; i < videos.length; i++)
                  _DuolingoLessonNode(
                    center: nodeCenters[i],
                    index: i,
                    video: videos[i],
                    isCurrent: i == currentIndex,
                    onTap: () {
                      SoundFx.tap();
                      onTapNode(i, videos[i]);
                    },
                    onLongPress: () => onLongPressNode(i, videos[i]),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WindingPathPainter extends CustomPainter {
  _WindingPathPainter({
    required this.centers,
    required this.completedCount,
  });

  final List<Offset> centers;
  final int completedCount;

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.length < 2) return;

    for (var i = 0; i < centers.length - 1; i++) {
      final a = centers[i];
      final b = centers[i + 1];
      final midY = (a.dy + b.dy) / 2;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);

      final isDone = i < completedCount;
      canvas.drawPath(
        path,
        Paint()
          ..color = isDone
              ? SkillOraColors.primary.withValues(alpha: 0.45)
              : SkillOraColors.clayTrack
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WindingPathPainter old) =>
      old.centers.length != centers.length ||
      old.completedCount != completedCount;
}

class _DuolingoLessonNode extends StatelessWidget {
  const _DuolingoLessonNode({
    required this.center,
    required this.index,
    required this.video,
    required this.isCurrent,
    required this.onTap,
    required this.onLongPress,
  });

  final Offset center;
  final int index;
  final CourseVideo video;
  final bool isCurrent;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    const nodeSize = 72.0;
    final done = video.isCompleted;
    final isMilestone = (index + 1) % 4 == 0;

    final topColor = done
        ? SkillOraColors.primary
        : (isCurrent ? SkillOraColors.primary : Colors.white);
    final lipColor = done || isCurrent
        ? SkillOraColors.secondary
        : const Color(0xFFBBD0EC);
    final iconColor = done || isCurrent ? Colors.white : SkillOraColors.primary;

    return Positioned(
      left: center.dx - 88,
      top: center.dy - nodeSize / 2 - (isCurrent ? 22 : 0),
      width: 176,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCurrent) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: SkillOraColors.primary.withValues(alpha: 0.35),
                ),
                boxShadow: [
                  BoxShadow(
                    color: SkillOraColors.clayShadow.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Text(
                'START',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: SkillOraColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 5),
          ],
          GestureDetector(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Container(
              width: nodeSize,
              height: nodeSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: lipColor,
                boxShadow: [
                  BoxShadow(
                    color: (done || isCurrent
                            ? SkillOraColors.primary
                            : SkillOraColors.clayShadow)
                        .withValues(alpha: 0.32),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: topColor,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.85),
                    width: 2.2,
                  ),
                ),
                alignment: Alignment.center,
                child: done
                    ? Icon(
                        isMilestone ? Icons.star_rounded : Icons.check_rounded,
                        size: 32,
                        color: iconColor,
                      )
                    : (isCurrent
                        ? Icon(Icons.play_arrow_rounded,
                            size: 34, color: iconColor)
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: iconColor,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          )),
              ),
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: SkillOraColors.border.withValues(alpha: 0.9),
                ),
              ),
              child: Text(
                video.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: SkillOraColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
