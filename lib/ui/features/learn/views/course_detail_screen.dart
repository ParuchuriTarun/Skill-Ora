import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../data/services/sound_fx.dart';
import '../../../../domain/models/course.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/course_world_background.dart';
import '../../../core/widgets/progress_ring.dart';
import '../view_models/learn_view_model.dart';
import 'video_session_screen.dart';

class CourseDetailScreen extends StatefulWidget {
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
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fluidCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  final ScrollController _pathScrollCtrl = ScrollController();

  int? _fluidFromIdx;
  int? _fluidToIdx;
  String? _prefetchedVideoId;

  @override
  void initState() {
    super.initState();
    _fluidCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        HapticFeedback.lightImpact();
        setState(() {
          _fluidFromIdx = null;
          _fluidToIdx = null;
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefetchNextLesson());
  }

  void _prefetchNextLesson() {
    final course = _findCourse();
    if (course == null || course.videos.isEmpty) return;
    final nextIdx = course.videos.indexWhere((v) => !v.isCompleted);
    final target = nextIdx >= 0 ? course.videos[nextIdx] : course.videos.first;
    if (target.youtubeVideoId.isNotEmpty &&
        target.youtubeVideoId != _prefetchedVideoId) {
      _prefetchedVideoId = target.youtubeVideoId;
      widget.viewModel.prefetchVideoStream(target.youtubeVideoId);
    }
  }

  @override
  void dispose() {
    _fluidCtrl.dispose();
    _pathScrollCtrl.dispose();
    super.dispose();
  }

  Course? _findCourse() {
    return widget.viewModel.courses
        .cast<Course?>()
        .firstWhere((c) => c?.id == widget.courseId, orElse: () => null);
  }

  Future<void> _openVideoSession(
    Course course,
    int index,
    CourseVideo video,
  ) async {
    final beforeDoneIds =
        course.videos.where((v) => v.isCompleted).map((v) => v.id).toSet();

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => VideoSessionScreen(
          courseId: course.id,
          videoId: video.id,
          videoIndex: index,
          viewModel: widget.viewModel,
          userProfile: widget.userProfile,
          repository: widget.repository,
        ),
      ),
    );
    if (!mounted) return;

    final updated = _findCourse();
    if (updated == null || updated.videos.isEmpty) return;

    // Detect if the opened lesson (or any previously incomplete lesson) completed.
    int? newlyDoneIdx;
    if (index >= 0 &&
        index < updated.videos.length &&
        !beforeDoneIds.contains(updated.videos[index].id) &&
        updated.videos[index].isCompleted) {
      newlyDoneIdx = index;
    } else {
      for (var i = 0; i < updated.videos.length; i++) {
        final v = updated.videos[i];
        if (!beforeDoneIds.contains(v.id) && v.isCompleted) {
          newlyDoneIdx = i;
          break;
        }
      }
    }

    if (newlyDoneIdx == null) return;

    final nextPending = updated.videos.indexWhere((v) => !v.isCompleted);
    final toIdx = nextPending >= 0
        ? nextPending
        : math.min(updated.videos.length - 1, newlyDoneIdx + 1);

    setState(() {
      _fluidFromIdx = newlyDoneIdx;
      _fluidToIdx = toIdx;
    });
    _fluidCtrl.forward(from: 0.0);

    // Smoothly keep the target circle framed in view while the liquid flows.
    if (_pathScrollCtrl.hasClients) {
      final targetOffset = math.max(0.0, toIdx * _DuolingoOceanPath._stepHeight - 160.0);
      final clamped = targetOffset.clamp(
        0.0,
        _pathScrollCtrl.position.maxScrollExtent,
      );
      _pathScrollCtrl.animateTo(
        clamped,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final course = _findCourse();
        if (course == null) {
          return Scaffold(
            backgroundColor: SkillOraColors.clayCanvas,
            appBar: AppBar(title: const Text('Course')),
            body: const Center(child: Text('Course removed')),
          );
        }

        final currentIndex = course.videos.indexWhere((v) => !v.isCompleted);
        final nextVideoIndex = currentIndex >= 0
            ? currentIndex
            : (course.videos.isNotEmpty ? course.videos.length - 1 : -1);
        final nextVideo =
            nextVideoIndex >= 0 ? course.videos[nextVideoIndex] : null;
        final allCompleted =
            course.videos.isNotEmpty && currentIndex < 0;

        final isFirstCourse = widget.viewModel.courses.isNotEmpty &&
            widget.viewModel.courses.first.id == course.id;
        final world = CourseWorldSelector.worldForCourse(
          course.id,
          isFirst: isFirstCourse,
        );
        final palette = CourseWorldPalette.of(world, course.progress);

        return Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: palette.scaffoldBg,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            foregroundColor: Colors.white,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text(
              course.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                shadows: [
                  Shadow(
                    color: Color(0x5500264D),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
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
                    await widget.viewModel.deleteCourse(course.id);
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
          body: InteractiveOceanBackground(
            key: const ValueKey('interactive_ocean_background'),
            world: world,
            progress: course.progress,
            child: SafeArea(
              bottom: false,
              child: ResponsiveBody(
                child: Column(
                  children: [
                    if (nextVideo != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                        child: _NextVideoHeader(
                          video: nextVideo,
                          allCompleted: allCompleted,
                          palette: palette,
                          onTap: () => _openVideoSession(
                            course,
                            nextVideoIndex,
                            nextVideo,
                          ),
                        ),
                      ),
                    Expanded(
                      child: course.videos.isEmpty
                          ? Center(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(24, 16, 24, 96),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.90),
                                    borderRadius: BorderRadius.circular(26),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF023E73)
                                            .withValues(alpha: 0.28),
                                        blurRadius: 22,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 30),
                                  child: InkWell(
                                    onTap: () =>
                                        _showAddVideoDialog(context, course.id),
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
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Tap + to dive into your first lesson.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: SkillOraColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : _DuolingoOceanPath(
                              course: course,
                              palette: palette,
                              currentIndex: currentIndex,
                              scrollController: _pathScrollCtrl,
                              fluidAnimation: _fluidCtrl,
                              fluidFromIdx: _fluidFromIdx,
                              fluidToIdx: _fluidToIdx,
                              onTapNode: (index, video) =>
                                  _openVideoSession(course, index, video),
                              onLongPressNode: (index, video) =>
                                  _showNodeActions(
                                      context, course, index, video),
                            ),
                    ),
                  ],
                ),
              ),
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
              style: TextStyle(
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
                  await widget.viewModel.reorderVideos(course.id, index, index - 1);
                },
              ),
            if (index < course.videos.length - 1)
              ListTile(
                leading: const Icon(Icons.arrow_downward_rounded),
                title: const Text('Move Later'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await widget.viewModel.reorderVideos(course.id, index, index + 2);
                },
              ),
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: SkillOraColors.danger,
              ),
              title: const Text('Remove Video'),
              onTap: () async {
                Navigator.pop(ctx);
                await widget.viewModel.deleteVideo(video.id);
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
                  await widget.viewModel.addVideoToCourse(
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

/// Clean solid white header displaying ONLY the current video to be watched.
class _NextVideoHeader extends StatelessWidget {
  const _NextVideoHeader({
    required this.video,
    required this.allCompleted,
    required this.palette,
    required this.onTap,
  });

  final CourseVideo video;
  final bool allCompleted;
  final CourseWorldPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        SoundFx.tap();
        onTap();
      },
      child: Container(
        key: const ValueKey('next_video_header'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: palette.shadowTint.withValues(alpha: 0.24),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: allCompleted
                    ? const Color(0xFF10B981)
                    : SkillOraColors.primary,
              ),
              alignment: Alignment.center,
              child: Icon(
                allCompleted
                    ? Icons.check_rounded
                    : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                video.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: SkillOraColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive course world background supporting `CourseWorldTheme.ocean`
/// (animated water, bubbles, sea flora, fishes) and 8 distinct non-fish worlds.
class InteractiveOceanBackground extends StatefulWidget {
  const InteractiveOceanBackground({
    super.key,
    required this.progress,
    required this.child,
    this.world = CourseWorldTheme.ocean,
  });

  final double progress;
  final Widget child;
  final CourseWorldTheme world;

  @override
  State<InteractiveOceanBackground> createState() =>
      _InteractiveOceanBackgroundState();
}

class _InteractiveOceanBackgroundState extends State<InteractiveOceanBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  Size _size = const Size(400, 800);

  late final CourseWorldController _worldCtrl;
  late final List<_OceanFish> _fishes;
  late final List<_OceanBubble> _bubbles;
  final List<_WaterRipple> _ripples = [];
  final math.Random _rng = math.Random(42);
  Offset? _lastDragPos;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _worldCtrl = CourseWorldController(world: widget.world);
    _fishes = _createFishes();
    _bubbles = List.generate(10, (i) => _spawnBubble(initial: true));
    _worldCtrl.particles.addAll(_createWorldParticles(widget.world));
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    _ticker.muted = !active;
    if (active) _lastElapsed = Duration.zero;
  }

  List<CourseWorldParticle> _createWorldParticles(CourseWorldTheme world) {
    final count = switch (world) {
      CourseWorldTheme.cobaltRain => 36,
      CourseWorldTheme.sakuraTwilight => 24,
      CourseWorldTheme.glacialAurora => 28,
      CourseWorldTheme.sapphireCosmos => 24,
      _ => 20,
    };
    return List.generate(
      count,
      (i) => CourseWorldParticle(
        xFrac: _rng.nextDouble(),
        yFrac: _rng.nextDouble(),
        scale: 0.70 + _rng.nextDouble() * 0.85,
        speed: 0.45 + _rng.nextDouble() * 0.75,
        phase: _rng.nextDouble() * math.pi * 2,
        variant: i % 5,
      ),
    );
  }

  List<_OceanFish> _createFishes() {
    const palettes = [
      (Color(0xFFFF8A5B), Colors.white, 0),
      (Color(0xFF7CE8FF), Color(0xFFFEF08A), 1),
      (Color(0xFFFDE047), Color(0xFF1E3A5F), 2),
      (Color(0xFF5EEAD4), Colors.white, 1),
      (Color(0xFFFDA4AF), Color(0xFFFFF1F2), 0),
    ];
    final ySlots = <double>[
      0.16 + _rng.nextDouble() * 0.14,
      0.32 + _rng.nextDouble() * 0.14,
      0.48 + _rng.nextDouble() * 0.14,
      0.64 + _rng.nextDouble() * 0.12,
      0.78 + _rng.nextDouble() * 0.10,
    ]..shuffle(_rng);

    return List.generate(palettes.length, (i) {
      final (bodyColor, accentColor, species) = palettes[i];
      return _OceanFish(
        xFrac: 0.04 + _rng.nextDouble() * 0.92,
        yFrac: ySlots[i],
        speed: 30.0 + _rng.nextDouble() * 22.0,
        dir: _rng.nextBool() ? 1 : -1,
        scale: 0.74 + _rng.nextDouble() * 0.24,
        bodyColor: bodyColor,
        accentColor: accentColor,
        species: species,
        phase: _rng.nextDouble() * math.pi * 2,
      );
    });
  }

  _OceanBubble _spawnBubble({bool initial = false, Offset? at}) {
    return _OceanBubble(
      xFrac: at != null
          ? (at.dx / math.max(1.0, _size.width)).clamp(0.02, 0.98)
          : _rng.nextDouble(),
      yFrac: at != null
          ? (at.dy / math.max(1.0, _size.height)).clamp(0.05, 0.98)
          : (initial ? _rng.nextDouble() : 1.04),
      radius: 2.2 + _rng.nextDouble() * 4.5,
      speed: 0.045 + _rng.nextDouble() * 0.065,
      wobblePhase: _rng.nextDouble() * math.pi * 2,
      alpha: 0.25 + _rng.nextDouble() * 0.45,
    );
  }

  void _onTick(Duration elapsed) {
    final dt = (_lastElapsed == Duration.zero)
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0)
            .clamp(0.001, 0.05);
    _lastElapsed = elapsed;
    _worldCtrl.time = (_worldCtrl.time + dt) % (math.pi * 200);
    if (_worldCtrl.meteorBoost > 0) {
      _worldCtrl.meteorBoost = math.max(0.0, _worldCtrl.meteorBoost - dt * 1.4);
    }

    if (widget.world == CourseWorldTheme.ocean) {
      final w = math.max(1.0, _size.width);

      for (final fish in _fishes) {
        if (fish.boostTimer > 0) {
          fish.boostTimer = math.max(0.0, fish.boostTimer - dt);
        }
        final mult = 1.0 + fish.boostTimer * 2.4;
        fish.xFrac += (fish.dir * fish.speed * mult * dt) / w;
        fish.yFrac = (fish.baseYFrac +
                math.sin(
                      _worldCtrl.time * (1.05 + fish.species * 0.22) +
                          fish.phase,
                    ) *
                    0.022)
            .clamp(0.12, 0.90);

        if (fish.xFrac > 1.15) {
          fish.xFrac = -0.15;
        } else if (fish.xFrac < -0.15) {
          fish.xFrac = 1.15;
        }
      }

      for (var i = 0; i < _bubbles.length; i++) {
        final b = _bubbles[i];
        b.yFrac -= b.speed * dt;
        if (b.yFrac < -0.05) {
          _bubbles[i] = _spawnBubble();
        }
      }

      _ripples.removeWhere((r) {
        r.progress += dt * 1.35;
        return r.progress >= 1.0;
      });
    } else {
      _tickNonOceanParticles(dt);
    }

    // Repaint only the isolated background layer via ValueNotifier (zero subtree rebuilds).
    _worldCtrl.repaintTick.value++;
  }

  void _tickNonOceanParticles(double dt) {
    final t = _worldCtrl.time;
    for (final p in _worldCtrl.particles) {
      if (p.boostTimer > 0) {
        p.boostTimer = math.max(0.0, p.boostTimer - dt);
      }
      switch (widget.world) {
        case CourseWorldTheme.ocean:
          break;
        case CourseWorldTheme.glacialAurora:
          p.yFrac += dt * 0.036 * p.speed;
          p.xFrac += dt * 0.014 * math.sin(t + p.phase);
          if (p.yFrac > 1.06) {
            p.yFrac = -0.06;
            p.xFrac = _rng.nextDouble();
          }
          break;
        case CourseWorldTheme.skyGliders:
          final mult = 1.0 + p.boostTimer * 2.2;
          p.xFrac += dt * 0.044 * p.speed * mult;
          if (p.xFrac > 1.14) p.xFrac = -0.14;
          break;
        case CourseWorldTheme.cobaltRain:
          p.yFrac += dt * (0.36 + 0.18 * p.speed);
          p.xFrac -= dt * 0.065;
          if (p.yFrac > 1.08) {
            p.yFrac = -0.08;
            p.xFrac = _rng.nextDouble() * 1.15;
          }
          if (p.xFrac < -0.08) p.xFrac += 1.12;
          break;
        case CourseWorldTheme.sapphireCosmos:
          p.phase += dt * 0.85 * p.speed;
          break;
        case CourseWorldTheme.sakuraTwilight:
          p.yFrac += dt * 0.046 * p.speed;
          p.xFrac += dt * (0.024 + 0.018 * math.sin(t * 1.3 + p.phase));
          if (p.yFrac > 1.06) {
            p.yFrac = -0.06;
            p.xFrac = _rng.nextDouble() * 0.9;
          }
          if (p.xFrac > 1.08) p.xFrac = -0.08;
          break;
        case CourseWorldTheme.emeraldFireflies:
          p.phase += dt * 0.9 * p.speed;
          break;
        case CourseWorldTheme.amberLanterns:
          p.yFrac -= dt * 0.036 * p.speed;
          p.xFrac += dt * 0.008 * math.sin(t + p.phase);
          if (p.yFrac < -0.12) {
            p.yFrac = 1.10;
            p.xFrac = 0.08 + _rng.nextDouble() * 0.84;
          }
          break;
        case CourseWorldTheme.royalAmethyst:
          p.yFrac -= dt * 0.028 * p.speed;
          p.xFrac += dt * 0.010 * math.cos(t * 0.8 + p.phase);
          if (p.yFrac < -0.12) {
            p.yFrac = 1.12;
            p.xFrac = _rng.nextDouble();
          }
          break;
      }
    }

    _worldCtrl.ripples.removeWhere((r) {
      r.progress += dt * 1.3;
      return r.progress >= 1.0;
    });
  }

  void _spawnInteractionAt(Offset pos, {bool isDrag = false}) {
    if (widget.world != CourseWorldTheme.ocean) {
      if (_worldCtrl.ripples.length >= 12) {
        _worldCtrl.ripples.removeAt(0);
      }
      _worldCtrl.ripples.add(
        CourseTapRipple(
          center: pos,
          progress: 0.0,
          strength: isDrag ? 0.6 : 1.0,
        ),
      );
      if (widget.world == CourseWorldTheme.sapphireCosmos && !isDrag) {
        _worldCtrl.meteorBoost = 1.0;
      }
      var hitTarget = false;
      for (final p in _worldCtrl.particles) {
        final px = p.xFrac * _size.width;
        final py = p.yFrac * _size.height;
        if ((Offset(px, py) - pos).distance < 90) {
          p.boostTimer = 1.15;
          hitTarget = true;
        }
      }
      if (!isDrag) {
        if (hitTarget) SoundFx.tap();
        HapticFeedback.selectionClick();
      }
      _worldCtrl.repaintTick.value++;
      return;
    }

    if (_ripples.length >= 12) {
      _ripples.removeAt(0);
    }
    _ripples.add(_WaterRipple(center: pos, progress: 0.0));

    var hitFish = false;
    for (final fish in _fishes) {
      final fx = fish.xFrac * _size.width;
      final fy = fish.yFrac * _size.height;
      final dist = (Offset(fx, fy) - pos).distance;
      if (dist < 70) {
        hitFish = true;
        fish.boostTimer = 1.15;
        fish.dir = pos.dx < fx ? 1 : -1;
        for (var k = 0; k < (isDrag ? 1 : 3); k++) {
          if (_bubbles.length < 20) {
            _bubbles.add(
              _spawnBubble(
                at: Offset(
                  fx + (_rng.nextDouble() - 0.5) * 24,
                  fy + (_rng.nextDouble() - 0.5) * 16,
                ),
              ),
            );
          }
        }
      }
    }

    if (!isDrag) {
      if (hitFish) SoundFx.tap();
      HapticFeedback.selectionClick();
      for (var k = 0; k < 2; k++) {
        if (_bubbles.length < 20) {
          _bubbles.add(
            _spawnBubble(
              at: Offset(
                pos.dx + (_rng.nextDouble() - 0.5) * 24,
                pos.dy + (_rng.nextDouble() - 0.5) * 16,
              ),
            ),
          );
        }
      }
    }
    _worldCtrl.repaintTick.value++;
  }

  void _handleTapDown(TapDownDetails details) {
    _spawnInteractionAt(details.localPosition);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _worldCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        _worldCtrl.lastSize = _size;
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            _lastDragPos = e.localPosition;
            _spawnInteractionAt(e.localPosition, isDrag: true);
          },
          onPointerMove: (e) {
            final last = _lastDragPos;
            if (last == null || (e.localPosition - last).distance >= 28.0) {
              _lastDragPos = e.localPosition;
              _spawnInteractionAt(e.localPosition, isDrag: true);
            }
          },
          onPointerUp: (_) => _lastDragPos = null,
          onPointerCancel: (_) => _lastDragPos = null,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapDown: _handleTapDown,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    isComplex: false,
                    willChange: true,
                    painter: widget.world == CourseWorldTheme.ocean
                        ? _OceanScenePainter(
                            controller: _worldCtrl,
                            progress: widget.progress,
                            fishes: _fishes,
                            bubbles: _bubbles,
                            ripples: _ripples,
                          )
                        : CourseWorldScenePainter(
                            controller: _worldCtrl,
                            palette: CourseWorldPalette.of(
                              widget.world,
                              widget.progress,
                            ),
                          ),
                  ),
                ),
                widget.child,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OceanFish {
  _OceanFish({
    required this.xFrac,
    required double yFrac,
    required this.speed,
    required this.dir,
    required this.scale,
    required this.bodyColor,
    required this.accentColor,
    required this.species,
    required this.phase,
  })  : baseYFrac = yFrac,
        yFrac = yFrac;

  double xFrac;
  double yFrac;
  final double baseYFrac;
  final double speed;
  int dir;
  final double scale;
  final Color bodyColor;
  final Color accentColor;
  final int species;
  final double phase;
  double boostTimer = 0.0;
}

class _OceanBubble {
  _OceanBubble({
    required this.xFrac,
    required this.yFrac,
    required this.radius,
    required this.speed,
    required this.wobblePhase,
    required this.alpha,
  });

  final double xFrac;
  double yFrac;
  final double radius;
  final double speed;
  final double wobblePhase;
  final double alpha;
}

class _WaterRipple {
  _WaterRipple({required this.center, required this.progress});

  final Offset center;
  double progress;
}

class _OceanScenePainter extends CustomPainter {
  _OceanScenePainter({
    required this.controller,
    required this.progress,
    required this.fishes,
    required this.bubbles,
    required this.ripples,
  }) : super(repaint: controller.repaintTick);

  final CourseWorldController controller;
  final double progress;
  final List<_OceanFish> fishes;
  final List<_OceanBubble> bubbles;
  final List<_WaterRipple> ripples;

  final Paint _fillPaint = Paint()..isAntiAlias = true;
  final Paint _strokePaint = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  // Pooled Path instances for zero per-frame allocations.
  final Path _wavePath = Path();
  final Path _bedPath = Path();
  final Path _kelpPath = Path();
  final Path _tailPath = Path();
  final Path _bodyPath = Path();
  final Path _finPath = Path();
  final Path _stripePath = Path();

  double get time => controller.time;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Bright, airy oceanic gradient (cached shader for zero GC overhead)
    if (controller.cachedBgShader == null ||
        controller.cachedShaderSize != size ||
        controller.cachedShaderTheme != CourseWorldTheme.ocean) {
      final topColor = Color.lerp(
        const Color(0xFF56C6F8),
        const Color(0xFF38BDF8),
        0.25 + progress * 0.25,
      )!;
      controller.cachedBgShader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.34, 0.70, 1.0],
        colors: [
          topColor,
          const Color(0xFF2FA8EA),
          const Color(0xFF1988D1),
          const Color(0xFF0E68B0),
        ],
      ).createShader(rect);
      controller.cachedShaderSize = size;
      controller.cachedShaderTheme = CourseWorldTheme.ocean;
    }
    _fillPaint
      ..shader = controller.cachedBgShader
      ..color = Colors.white;
    canvas.drawRect(rect, _fillPaint);
    _fillPaint.shader = null;

    // 2. Single lightweight surface swell band
    _wavePath
      ..reset()
      ..moveTo(0, 0);
    for (double x = 0; x <= size.width + 48; x += 48) {
      final cx = math.min(x, size.width);
      final y = 62.0 + math.sin((cx / 70.0) + time * 0.95) * 6.0;
      _wavePath.lineTo(cx, y);
    }
    _wavePath
      ..lineTo(size.width, 0)
      ..close();
    _fillPaint.color = Colors.white.withValues(alpha: 0.14);
    canvas.drawPath(_wavePath, _fillPaint);

    // 3. Lightweight seabed silhouette & 4 gentle kelp blades
    _bedPath
      ..reset()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height - 28)
      ..quadraticBezierTo(
          size.width * 0.35, size.height - 46, size.width * 0.70, size.height - 24)
      ..quadraticBezierTo(
          size.width * 0.88, size.height - 16, size.width, size.height - 32)
      ..lineTo(size.width, size.height)
      ..close();
    _fillPaint.color = const Color(0xFF0A4D86).withValues(alpha: 0.35);
    canvas.drawPath(_bedPath, _fillPaint);

    for (var i = 0; i < 4; i++) {
      final baseX = size.width * (0.12 + i * 0.25);
      final kelpH = 54.0 + (i % 2) * 18.0;
      final tipX = baseX + math.sin(time * 1.15 + i * 1.4) * 12.0;
      _kelpPath
        ..reset()
        ..moveTo(baseX - 5, size.height)
        ..quadraticBezierTo(
          baseX + math.cos(time + i) * 7,
          size.height - kelpH * 0.5,
          tipX,
          size.height - kelpH,
        )
        ..quadraticBezierTo(
          baseX + 8 + math.cos(time + i) * 5,
          size.height - kelpH * 0.45,
          baseX + 5,
          size.height,
        )
        ..close();
      _fillPaint.color = const Color(0xFF14B8A6).withValues(alpha: 0.42);
      canvas.drawPath(_kelpPath, _fillPaint);
    }

    // 4. Lightweight bright fishes
    for (final fish in fishes) {
      _drawFish(canvas, size, fish);
    }

    // 5. Simple rising bubbles
    for (final b in bubbles) {
      final bx = b.xFrac * size.width +
          math.sin(time * 2.1 + b.wobblePhase) * 3.5;
      final by = b.yFrac * size.height;
      final c = Offset(bx, by);
      _strokePaint
        ..color = Colors.white.withValues(alpha: b.alpha * 0.82)
        ..strokeWidth = 1.0;
      canvas.drawCircle(c, b.radius, _strokePaint);
      _fillPaint.color = Colors.white.withValues(alpha: b.alpha * 0.70);
      canvas.drawCircle(
        c + Offset(-b.radius * 0.32, -b.radius * 0.32),
        math.max(0.8, b.radius * 0.25),
        _fillPaint,
      );
    }

    // 6. Lightweight tap water ripples
    for (final r in ripples) {
      final radius = 10.0 + r.progress * 66.0;
      final alpha = (1.0 - r.progress).clamp(0.0, 1.0);
      _strokePaint
        ..color = Colors.white.withValues(alpha: alpha * 0.52)
        ..strokeWidth = 1.6;
      canvas.drawCircle(r.center, radius, _strokePaint);
    }
  }

  void _drawFish(Canvas canvas, Size size, _OceanFish fish) {
    final fx = fish.xFrac * size.width;
    if (fx < -65 || fx > size.width + 65) return;
    final fy = fish.yFrac * size.height;
    final freq = fish.boostTimer > 0 ? 15.0 : 5.6;
    final tailWag = math.sin(time * freq + fish.phase) * 0.34;
    final finColor = switch (fish.species) {
      0 => const Color(0xFFFFB070),
      1 => const Color(0xFFBAE6FD),
      _ => const Color(0xFFF59E0B),
    };
    final isTallFish = fish.species == 2;

    canvas.save();
    canvas.translate(fx, fy);
    if (fish.dir < 0) {
      canvas.scale(-fish.scale, fish.scale);
    } else {
      canvas.scale(fish.scale);
    }

    // 1. Dorsal, pelvic & anal fins behind torso (no nested save/restore/clip overhead)
    _finPath.reset();
    if (isTallFish) {
      _finPath
        ..moveTo(5.0, -14.0)
        ..quadraticBezierTo(-1.0, -28.0, -11.5, -25.0)
        ..quadraticBezierTo(-8.0, -16.5, -12.0, -7.5)
        ..close()
        ..moveTo(3.5, 14.0)
        ..quadraticBezierTo(-0.5, 22.0, -5.0, 20.5)
        ..quadraticBezierTo(-2.5, 15.5, -1.0, 12.0)
        ..close()
        ..moveTo(-4.0, 13.5)
        ..quadraticBezierTo(-8.5, 24.5, -14.5, 21.5)
        ..quadraticBezierTo(-11.0, 14.0, -13.0, 6.0)
        ..close();
    } else {
      _finPath
        ..moveTo(6.0, -10.5)
        ..quadraticBezierTo(1.5, -22.5, -8.5, -21.0)
        ..quadraticBezierTo(-5.0, -14.5, -9.5, -6.5)
        ..close()
        ..moveTo(4.0, 10.5)
        ..quadraticBezierTo(0.0, 19.0, -4.5, 17.5)
        ..quadraticBezierTo(-2.5, 12.5, -1.0, 9.5)
        ..close()
        ..moveTo(-4.5, 9.5)
        ..quadraticBezierTo(-8.5, 19.5, -14.0, 17.0)
        ..quadraticBezierTo(-11.0, 11.5, -13.5, 4.0)
        ..close();
    }
    _fillPaint.color = finColor.withValues(alpha: 0.90);
    canvas.drawPath(_finPath, _fillPaint);

    // 2. Wagging forked caudal (tail) fin computed analytically (zero nested save/restore)
    final cosT = math.cos(tailWag);
    final sinT = math.sin(tailWag);
    Offset rotTail(double x, double y) =>
        Offset(-15.5 + x * cosT - y * sinT, x * sinT + y * cosT);
    final tTopAnchor = rotTail(1.5, -2.5);
    final tBotAnchor = rotTail(1.5, 2.5);
    final tTopTip = rotTail(-16.5, -12.0);
    final tBotTip = rotTail(-16.5, 12.0);
    final tMid = rotTail(-10.5, 0.0);
    final tC1Top = rotTail(-5.0, -6.5);
    final tC2Top = rotTail(-10.5, -14.0);
    final tC1Bot = rotTail(-10.5, 14.0);
    final tC2Bot = rotTail(-5.0, 6.5);
    _tailPath
      ..reset()
      ..moveTo(tTopAnchor.dx, tTopAnchor.dy)
      ..cubicTo(tC1Top.dx, tC1Top.dy, tC2Top.dx, tC2Top.dy, tTopTip.dx, tTopTip.dy)
      ..quadraticBezierTo(tMid.dx, tMid.dy, tBotTip.dx, tBotTip.dy)
      ..cubicTo(tC1Bot.dx, tC1Bot.dy, tC2Bot.dx, tC2Bot.dy, tBotAnchor.dx, tBotAnchor.dy)
      ..close();
    _fillPaint.color = finColor.withValues(alpha: 0.92);
    canvas.drawPath(_tailPath, _fillPaint);

    // 3. Rounded, natural fish torso
    _bodyPath.reset();
    if (isTallFish) {
      _bodyPath
        ..moveTo(21.5, 1.0)
        ..cubicTo(20.5, -8.5, 11.0, -17.5, 0.0, -17.5)
        ..cubicTo(-9.0, -17.5, -13.0, -8.0, -16.0, -3.4)
        ..lineTo(-16.0, 3.4)
        ..cubicTo(-13.0, 8.0, -9.0, 17.0, 0.0, 17.0)
        ..cubicTo(11.0, 17.0, 20.5, 9.5, 21.5, 1.0)
        ..close();
    } else {
      _bodyPath
        ..moveTo(23.5, 0.5)
        ..cubicTo(22.5, -6.5, 13.5, -13.5, 1.5, -13.5)
        ..cubicTo(-7.5, -13.5, -12.5, -7.0, -16.5, -3.2)
        ..lineTo(-16.5, 3.2)
        ..cubicTo(-12.5, 7.0, -7.5, 13.0, 1.5, 13.0)
        ..cubicTo(13.5, 13.0, 22.5, 7.0, 23.5, 0.5)
        ..close();
    }
    _fillPaint.color = fish.bodyColor;
    canvas.drawPath(_bodyPath, _fillPaint);

    // 4. Pre-bounded species stripes & belly highlight (zero clipPath GPU overhead)
    _fillPaint.color = Colors.white.withValues(alpha: 0.22);
    _stripePath
      ..reset()
      ..moveTo(-10.0, isTallFish ? 7.5 : 5.5)
      ..quadraticBezierTo(2.0, isTallFish ? 14.5 : 11.2, 16.0, isTallFish ? 6.0 : 4.5)
      ..quadraticBezierTo(2.0, isTallFish ? 9.5 : 7.5, -10.0, isTallFish ? 7.5 : 5.5)
      ..close();
    canvas.drawPath(_stripePath, _fillPaint);

    if (fish.species == 0) {
      _fillPaint.color = fish.accentColor.withValues(alpha: 0.88);
      _stripePath
        ..reset()
        ..moveTo(-2.5, -12.6)
        ..quadraticBezierTo(0.8, -13.3, 3.6, -12.4)
        ..quadraticBezierTo(7.2, 0.0, 3.6, 12.1)
        ..quadraticBezierTo(0.8, 12.8, -2.5, 12.0)
        ..quadraticBezierTo(1.2, 0.0, -2.5, -12.6)
        ..close()
        ..moveTo(-13.4, -7.2)
        ..quadraticBezierTo(-11.8, -8.5, -10.0, -9.4)
        ..quadraticBezierTo(-8.2, 0.0, -10.0, 9.2)
        ..quadraticBezierTo(-11.8, 8.2, -13.4, 7.0)
        ..quadraticBezierTo(-11.6, 0.0, -13.4, -7.2)
        ..close();
      canvas.drawPath(_stripePath, _fillPaint);
    } else if (fish.species == 1) {
      _fillPaint.color = fish.accentColor.withValues(alpha: 0.45);
      _stripePath
        ..reset()
        ..moveTo(8.5, -2.0)
        ..quadraticBezierTo(-3.0, -6.8, -15.6, -1.6)
        ..lineTo(-15.6, 1.0)
        ..quadraticBezierTo(-3.0, -2.8, 8.5, 0.8)
        ..close();
      canvas.drawPath(_stripePath, _fillPaint);
    } else {
      _fillPaint.color = fish.accentColor.withValues(alpha: 0.72);
      _stripePath
        ..reset()
        ..moveTo(10.6, -13.0)
        ..quadraticBezierTo(12.8, -11.8, 15.2, -9.8)
        ..quadraticBezierTo(17.8, 0.0, 15.0, 10.2)
        ..quadraticBezierTo(12.8, 12.2, 10.4, 13.0)
        ..quadraticBezierTo(13.6, 0.0, 10.6, -13.0)
        ..close()
        ..moveTo(-7.0, -15.4)
        ..quadraticBezierTo(-5.0, -16.2, -3.0, -16.8)
        ..quadraticBezierTo(-0.2, 0.0, -3.0, 16.4)
        ..quadraticBezierTo(-5.0, 15.8, -7.0, 14.8)
        ..quadraticBezierTo(-4.2, 0.0, -7.0, -15.4)
        ..close();
      canvas.drawPath(_stripePath, _fillPaint);
    }

    // 5. Gill arc & snout smile
    _strokePaint
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.28)
      ..strokeWidth = 1.35;
    _finPath
      ..reset()
      ..moveTo(10.8, -5.0)
      ..quadraticBezierTo(8.0, 0.5, 10.8, 6.0);
    canvas.drawPath(_finPath, _strokePaint);

    _strokePaint
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.34)
      ..strokeWidth = 1.25;
    _finPath
      ..reset()
      ..moveTo(isTallFish ? 20.6 : 22.6, 2.2)
      ..quadraticBezierTo(19.6, 3.6, 17.5, 2.6);
    canvas.drawPath(_finPath, _strokePaint);

    // 6. Crisp layered fish eye
    final eyeCenter = Offset(isTallFish ? 14.5 : 15.6, isTallFish ? -2.8 : -2.5);
    _fillPaint.color = Colors.white;
    canvas.drawCircle(eyeCenter, 3.1, _fillPaint);
    _fillPaint.color = const Color(0xFF0F172A);
    canvas.drawCircle(eyeCenter + const Offset(0.7, 0.0), 1.85, _fillPaint);
    _fillPaint.color = Colors.white;
    canvas.drawCircle(eyeCenter + const Offset(1.3, -0.7), 0.7, _fillPaint);

    // 7. Gently fluttering side pectoral fin
    final pWagY = math.sin(time * freq * 1.15 + fish.phase + 0.8) * 1.8;
    _finPath
      ..reset()
      ..moveTo(7.2, (isTallFish ? 4.2 : 3.6) - 1.0)
      ..quadraticBezierTo(0.0, 1.0 + pWagY, -4.0, 6.8 + pWagY)
      ..quadraticBezierTo(1.2, 10.2 + pWagY * 0.5, 7.2, (isTallFish ? 4.2 : 3.6) + 2.2)
      ..close();
    _fillPaint.color = finColor.withValues(alpha: 0.92);
    canvas.drawPath(_finPath, _fillPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OceanScenePainter old) =>
      old.controller != controller || old.progress != progress;
}

class _DuolingoOceanPath extends StatelessWidget {
  const _DuolingoOceanPath({
    required this.course,
    required this.palette,
    required this.currentIndex,
    required this.scrollController,
    required this.fluidAnimation,
    required this.fluidFromIdx,
    required this.fluidToIdx,
    required this.onTapNode,
    required this.onLongPressNode,
  });

  final Course course;
  final CourseWorldPalette palette;
  final int currentIndex;
  final ScrollController scrollController;
  final Animation<double> fluidAnimation;
  final int? fluidFromIdx;
  final int? fluidToIdx;
  final void Function(int index, CourseVideo video) onTapNode;
  final void Function(int index, CourseVideo video) onLongPressNode;

  static const _stepHeight = 114.0;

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
          controller: scrollController,
          padding: const EdgeInsets.only(bottom: 110),
          child: SizedBox(
            width: totalWidth,
            height: totalHeight,
            child: AnimatedBuilder(
              animation: fluidAnimation,
              builder: (context, _) {
                final t = fluidAnimation.value;
                final isAnimating = fluidFromIdx != null &&
                    fluidToIdx != null &&
                    (fluidAnimation.isAnimating || t > 0.0 && t < 1.0);
                final arrived = !isAnimating || t >= 0.84;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _WindingOceanPathPainter(
                          centers: nodeCenters,
                          completedCount: course.completedCount,
                          doneColor: palette.accent,
                          fluidFromIdx: isAnimating ? fluidFromIdx : null,
                          fluidToIdx: isAnimating ? fluidToIdx : null,
                          fluidProgress: t,
                        ),
                      ),
                    ),
                    for (var i = 0; i < videos.length; i++)
                      _DuolingoLessonNode(
                        center: nodeCenters[i],
                        index: i,
                        video: videos[i],
                        isCurrent: i == currentIndex && arrived,
                        fluidPulseScale: isAnimating
                            ? (i == fluidFromIdx && t < 0.22
                                ? 1.0 + 0.14 * math.sin((t / 0.22) * math.pi)
                                : (i == fluidToIdx && t >= 0.82
                                    ? 1.0 +
                                        0.18 *
                                            math.sin(((t - 0.82) / 0.18) *
                                                math.pi)
                                    : 1.0))
                            : 1.0,
                        onTap: () {
                          SoundFx.tap();
                          onTapNode(i, videos[i]);
                        },
                        onLongPress: () => onLongPressNode(i, videos[i]),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _WindingOceanPathPainter extends CustomPainter {
  _WindingOceanPathPainter({
    required this.centers,
    required this.completedCount,
    required this.doneColor,
    this.fluidFromIdx,
    this.fluidToIdx,
    this.fluidProgress = 0.0,
  });

  final List<Offset> centers;
  final int completedCount;
  final Color doneColor;
  final int? fluidFromIdx;
  final int? fluidToIdx;
  final double fluidProgress;

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.length < 2) return;

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 9;
    final highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4;
    final dropPaint = Paint()..isAntiAlias = true;

    for (var i = 0; i < centers.length - 1; i++) {
      final a = centers[i];
      final b = centers[i + 1];
      final midY = (a.dy + b.dy) / 2;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);

      final isTargetTransition = fluidFromIdx != null &&
          fluidToIdx != null &&
          ((i == fluidFromIdx && fluidToIdx! > fluidFromIdx!) ||
              (fluidFromIdx! >= fluidToIdx! && i >= fluidToIdx! && i < fluidFromIdx!));

      final isSettledDone = i < completedCount && !isTargetTransition;

      // Empty glass channel track
      basePaint.color = Colors.white.withValues(alpha: 0.26);
      canvas.drawPath(path, basePaint);

      if (isSettledDone) {
        glowPaint
          ..strokeWidth = 14
          ..color = doneColor.withValues(alpha: 0.34);
        canvas.drawPath(path, glowPaint);

        basePaint
          ..strokeWidth = 9
          ..color = doneColor.withValues(alpha: 0.88);
        canvas.drawPath(path, basePaint);

        highlightPaint.color = Colors.white.withValues(alpha: 0.52);
        canvas.drawPath(path, highlightPaint);
      } else if (isTargetTransition && i == fluidFromIdx) {
        _paintFluidFlow(
          canvas,
          path,
          a,
          b,
          glowPaint,
          basePaint,
          highlightPaint,
          dropPaint,
        );
      }
    }
  }

  void _paintFluidFlow(
    Canvas canvas,
    Path path,
    Offset fromPos,
    Offset toPos,
    Paint glowPaint,
    Paint basePaint,
    Paint highlightPaint,
    Paint dropPaint,
  ) {
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final totalLen = metric.length;

    // 1. Origin launch water ripple from previous completed circle
    if (fluidProgress < 0.28) {
      final op = (fluidProgress / 0.28).clamp(0.0, 1.0);
      basePaint
        ..strokeWidth = 2.2
        ..color = Colors.white.withValues(alpha: (1.0 - op) * 0.65);
      canvas.drawCircle(fromPos, 36.0 + op * 32.0, basePaint);
    }

    // 2. Smoothly accelerating liquid stream flowing from fromPos -> toPos
    final streamT = Curves.easeInOutCubic
        .transform(((fluidProgress - 0.06) / 0.80).clamp(0.0, 1.0));
    final headLen = totalLen * streamT;

    if (headLen > 2.0) {
      final partial = metric.extractPath(0.0, headLen);
      final pulseWidth = 10.0 + math.sin(fluidProgress * math.pi * 8) * 1.3;

      // Luminous underwater stream aura
      glowPaint
        ..strokeWidth = pulseWidth + 8.0
        ..color = doneColor.withValues(alpha: 0.48);
      canvas.drawPath(partial, glowPaint);

      // Liquid gradient stream body
      basePaint
        ..strokeWidth = pulseWidth
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            doneColor.withValues(alpha: 0.92),
            const Color(0xFF38BDF8),
            Colors.white.withValues(alpha: 0.96),
          ],
        ).createShader(Rect.fromPoints(fromPos, toPos).inflate(24));
      canvas.drawPath(partial, basePaint);
      basePaint.shader = null;

      // Specular glossy ribbon along top center of fluid stream
      highlightPaint.color = Colors.white.withValues(alpha: 0.80);
      canvas.drawPath(partial, highlightPaint);

      // Sparkling liquid droplets traveling down inside the flowing stream
      for (var k = 1; k <= 4; k++) {
        final dLen = headLen - k * 18.0;
        if (dLen > 8.0) {
          final tan = metric.getTangentForOffset(dLen);
          if (tan != null) {
            final side = math.sin(fluidProgress * 18.0 + k * 1.7) * 2.2;
            final normal = Offset(-tan.vector.dy, tan.vector.dx);
            dropPaint.color = Colors.white.withValues(alpha: 0.85 - k * 0.14);
            canvas.drawCircle(
              tan.position + normal * side,
              3.2 - k * 0.45,
              dropPaint,
            );
          }
        }
      }

      // Bulbous rounded liquid meniscus head droplet leading the flow
      final headTan = metric.getTangentForOffset(headLen);
      if (headTan != null && streamT < 0.995) {
        final headPos = headTan.position;
        glowPaint
          ..strokeWidth = 14
          ..color = Colors.white.withValues(alpha: 0.45);
        canvas.drawCircle(headPos, 7.5, glowPaint);

        dropPaint.color = const Color(0xFFE0F2FE);
        canvas.drawCircle(headPos, 7.2, dropPaint);
        dropPaint.color = Colors.white;
        canvas.drawCircle(headPos + const Offset(-2, -2), 2.5, dropPaint);
      }
    }

    // 3. Arrival concentric water ripple waves as fluid fills into the next circle
    if (fluidProgress >= 0.76) {
      final ap = ((fluidProgress - 0.76) / 0.24).clamp(0.0, 1.0);
      for (var ring = 0; ring < 2; ring++) {
        final rp = ((ap - ring * 0.25) / 0.75).clamp(0.0, 1.0);
        if (rp > 0) {
          basePaint
            ..strokeWidth = 2.6 * (1.0 - rp * 0.5)
            ..color = (ring == 0 ? Colors.white : doneColor)
                .withValues(alpha: (1.0 - rp) * 0.78);
          canvas.drawCircle(toPos, 32.0 + rp * 44.0, basePaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WindingOceanPathPainter old) =>
      old.centers.length != centers.length ||
      old.completedCount != completedCount ||
      old.doneColor != doneColor ||
      old.fluidFromIdx != fluidFromIdx ||
      old.fluidToIdx != fluidToIdx ||
      old.fluidProgress != fluidProgress;
}

class _DuolingoLessonNode extends StatelessWidget {
  const _DuolingoLessonNode({
    required this.center,
    required this.index,
    required this.video,
    required this.isCurrent,
    required this.onTap,
    required this.onLongPress,
    this.fluidPulseScale = 1.0,
  });

  final Offset center;
  final int index;
  final CourseVideo video;
  final bool isCurrent;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final double fluidPulseScale;

  @override
  Widget build(BuildContext context) {
    const nodeSize = 72.0;
    final done = video.isCompleted;
    final isMilestone = (index + 1) % 4 == 0;

    final topColor = done
        ? const Color(0xFF10B981)
        : (isCurrent ? const Color(0xFF38BDF8) : Colors.white);
    final lipColor = done
        ? const Color(0xFF047857)
        : (isCurrent ? const Color(0xFF0284C7) : const Color(0xFF93C5FD));
    final iconColor = done || isCurrent ? Colors.white : SkillOraColors.primary;

    return Positioned(
      left: center.dx - 56,
      top: center.dy - nodeSize / 2 - (isCurrent ? 24 : 0),
      width: 112,
      child: Transform.scale(
        scale: fluidPulseScale,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isCurrent) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF012B55).withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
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
                      color: const Color(0xFF012B55).withValues(alpha: 0.34),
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
                      color: Colors.white.withValues(alpha: 0.9),
                      width: 2.4,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: done
                      ? Icon(
                          isMilestone
                              ? Icons.star_rounded
                              : Icons.check_rounded,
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
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            )),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
