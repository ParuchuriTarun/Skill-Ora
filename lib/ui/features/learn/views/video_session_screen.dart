import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../domain/models/course.dart';
import '../../../../domain/models/customization.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/lesson_celebration_dialog.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/skill_ora_loader.dart';
import '../view_models/learn_view_model.dart';

class VideoSessionScreen extends StatefulWidget {
  const VideoSessionScreen({
    super.key,
    required this.courseId,
    required this.videoId,
    required this.viewModel,
    this.videoIndex = 0,
    this.userProfile,
    this.repository,
  });

  final String courseId;
  final String videoId;
  final LearnViewModel viewModel;
  final int videoIndex;
  final UserProfile? userProfile;
  final SkillOraRepository? repository;

  @override
  State<VideoSessionScreen> createState() => _VideoSessionScreenState();
}

class _VideoSessionScreenState extends State<VideoSessionScreen> {
  late final TextEditingController _notesCtrl;
  late int _rating;
  WebViewController? _webCtrl;
  bool _isPlaying = false;
  bool _playerLoading = false;

  static const _understandingLabels = {
    1: 'Confused',
    2: 'Shaky',
    3: 'Fair',
    4: 'Clear',
    5: 'Mastered',
  };

  CourseVideo? get _video {
    final course = widget.viewModel.courses
        .cast<Course?>()
        .firstWhere((c) => c?.id == widget.courseId, orElse: () => null);
    return course?.videos
        .cast<CourseVideo?>()
        .firstWhere((v) => v?.id == widget.videoId, orElse: () => null);
  }

  @override
  void initState() {
    super.initState();
    final v = _video;
    _notesCtrl = TextEditingController(text: v?.notes ?? '');
    _rating = v?.understandingRating ?? 0;
  }

  void _startVideoInPlace() {
    final v = _video;
    if (v == null || v.youtubeVideoId.isEmpty) return;

    HapticFeedback.lightImpact();

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _playerLoading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _playerLoading = false);
          },
          onNavigationRequest: (req) {
            final uri = Uri.tryParse(req.url);
            if (uri != null &&
                (uri.host.contains('youtube.com') ||
                    uri.host.contains('youtube-nocookie.com') ||
                    uri.host.contains('ytimg.com') ||
                    uri.host.contains('googlevideo.com'))) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      );

    final platformCtrl = controller.platform;
    if (platformCtrl is AndroidWebViewController) {
      platformCtrl.setMediaPlaybackRequiresUserGesture(false);
      platformCtrl.setUseWideViewPort(true);
    }

    final embedHtml = '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<style>
  * { margin: 0; padding: 0; box-sizing: border-box; }
  html, body { width: 100%; height: 100%; background: #000; overflow: hidden; }
  .wrap { position: relative; width: 100%; height: 100%; }
  iframe { position: absolute; inset: 0; width: 100%; height: 100%; border: 0; }
</style>
</head>
<body>
  <div class="wrap">
    <iframe
      src="https://www.youtube.com/embed/${v.youtubeVideoId}?autoplay=1&playsinline=1&rel=0&modestbranding=1&enablejsapi=1"
      referrerpolicy="strict-origin-when-cross-origin"
      allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; fullscreen"
      allowfullscreen>
    </iframe>
  </div>
</body>
</html>
''';

    controller.loadHtmlString(
      embedHtml,
      baseUrl: 'https://www.youtube.com',
    );

    setState(() {
      _webCtrl = controller;
      _isPlaying = true;
      _playerLoading = true;
    });
  }

  Future<void> _celebrateCompletion(CourseVideo video,
      {required bool wasCompletedBefore}) async {
    if (wasCompletedBefore) return;
    bool wasActiveToday = false;
    var streakDays = 1;
    final repo = widget.repository;
    if (repo != null) {
      final beforeStreak = await repo.loadStreakInfo();
      wasActiveToday = beforeStreak.activeToday;
    }

    await widget.viewModel.saveVideoSessionNotes(
      video: video,
      notes: _notesCtrl.text,
      understandingRating: _rating,
      markCompleted: true,
    );

    if (repo != null) {
      final afterStreak = await repo.loadStreakInfo();
      streakDays = afterStreak.currentDays;
    }

    if (!mounted) return;
    await showLessonCelebrationDialog(
      context,
      videoIndex: widget.videoIndex,
      videoTitle: video.title,
      splashyConfig: widget.userProfile?.splashyConfig ?? const SplashyConfig(),
      streakDays: streakDays,
      isFirstToday: !wasActiveToday,
    );
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveNotes({bool showFeedback = true}) async {
    final v = _video;
    if (v == null) return;
    final wasCompleted = v.isCompleted;
    HapticFeedback.lightImpact();
    if (!wasCompleted && showFeedback) {
      await _celebrateCompletion(v, wasCompletedBefore: false);
      return;
    }
    await widget.viewModel.saveVideoSessionNotes(
      video: v,
      notes: _notesCtrl.text,
      understandingRating: _rating,
      markCompleted: v.isCompleted,
    );
    if (showFeedback && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session notes and understanding saved'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = _video;
    if (v == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lesson')),
        body: const Center(child: Text('Video not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          v.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Open in YouTube App',
            onPressed: () async {
              final uri = Uri.tryParse(v.youtubeUrl);
              if (uri != null) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // Upper 16:9 Box: Thumbnail first, then in-place player when Play is tapped
          Container(
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(SkillOraRadii.lg),
              border: Border.all(color: SkillOraColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: _isPlaying && _webCtrl != null
                    ? Stack(
                        key: const ValueKey('player'),
                        fit: StackFit.expand,
                        children: [
                          WebViewWidget(controller: _webCtrl!),
                          if (_playerLoading)
                            Container(
                              color: Colors.black.withValues(alpha: 0.45),
                              child: const Center(
                                child: SkillOraLoader(
                                  size: 26,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      )
                    : PressableScale(
                        key: const ValueKey('thumbnail'),
                        onTap: _startVideoInPlace,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (v.thumbnailUrl.isNotEmpty)
                              SmoothNetworkImage(
                                url: v.thumbnailUrl,
                                fit: BoxFit.cover,
                                fallbackIconSize: 48,
                              )
                            else
                              Container(
                                color: SkillOraColors.surfaceAlt,
                                child: const Icon(
                                  Icons.ondemand_video_rounded,
                                  size: 48,
                                  color: SkillOraColors.textTertiary,
                                ),
                              ),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.15),
                                    Colors.black.withValues(alpha: 0.55),
                                  ],
                                ),
                              ),
                            ),
                            Center(
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.3),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: SkillOraColors.primary,
                                  size: 36,
                                ),
                              ),
                            ),
                            if (v.durationLabel.isNotEmpty)
                              Positioned(
                                right: 12,
                                bottom: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.78),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    v.durationLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ),
          ),

          if (_isPlaying) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => setState(() => _isPlaying = false),
                  icon: const Icon(Icons.image_outlined, size: 17),
                  label: const Text('Show Thumbnail'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () async {
                    final uri = Uri.tryParse(v.youtubeUrl);
                    if (uri != null) {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    }
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Watch on YouTube'),
                ),
              ],
            ),
          ] else
            const SizedBox(height: 16),

          // How much did you understand?
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SkillOraColors.surface,
              borderRadius: BorderRadius.circular(SkillOraRadii.lg),
              border: Border.all(color: SkillOraColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'How much did you understand?',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (_rating > 0)
                      StatusPill(
                        label: '$_rating / 5',
                        filled: true,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap your clarity level after watching this session',
                  style: TextStyle(
                    color: SkillOraColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 12),
                LinearProgressBar(
                  value: _rating / 5.0,
                  height: 5,
                ),
                const SizedBox(height: 12),
                ClaySegmentedNavbar(
                  selectedIndex: (_rating - 1).clamp(0, 4),
                  onSelected: (idx) {
                    setState(() => _rating = idx + 1);
                    _saveNotes(showFeedback: false);
                  },
                  items: [
                    for (final entry in _understandingLabels.entries)
                      ClayNavItem(label: '${entry.key}'),
                  ],
                ),
                if (_rating > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    _understandingLabels[_rating] ?? '',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: SkillOraColors.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Post-Session Notes
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SkillOraColors.surface,
              borderRadius: BorderRadius.circular(SkillOraRadii.lg),
              border: Border.all(color: SkillOraColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Post-Session Notes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _saveNotes(),
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: const Text('Save'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('+ Key Takeaway'),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _notesCtrl.text =
                            '${_notesCtrl.text}${_notesCtrl.text.isEmpty ? '' : '\n'}• Key Takeaway: ';
                      },
                    ),
                    ActionChip(
                      label: const Text('+ Doubt to Review'),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _notesCtrl.text =
                            '${_notesCtrl.text}${_notesCtrl.text.isEmpty ? '' : '\n'}? Doubt: ';
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notesCtrl,
                  minLines: 6,
                  maxLines: 14,
                  decoration: const InputDecoration(
                    hintText:
                        'Summarize key concepts, formulas, or parts to revisit...',
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _saveNotes(),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      v.isCompleted
                          ? 'Save Notes & Clarity'
                          : 'Complete Lesson & Save',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }
}
