import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../data/services/sound_fx.dart';
import '../../../../domain/models/course.dart';
import '../../../../domain/models/customization.dart';
import '../../../../domain/models/textbook.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/lesson_celebration_dialog.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/skill_ora_loader.dart';
import '../view_models/learn_view_model.dart';
import 'textbook_reader_screen.dart';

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
  late int _rating;

  VideoPlayerController? _videoCtrl;
  WebViewController? _webCtrl;
  bool _usingWebView = false;
  bool _webWatchMode = false;
  int _webDurationSec = 0;
  bool _playerLoading = true;
  String? _playerError;
  bool _controlsVisible = true;
  double _playbackSpeed = 1.0;
  Timer? _hideControlsTimer;

  // Real playback watch tracking (manual scrub skips are ignored)
  double _persistedWatchedFraction = 0.0;
  final Set<int> _sessionWatchedBuckets = <int>{};
  int? _lastPlayingPosSec;
  int _lastSavedBucketCount = 0;
  int _lastKnownPositionSec = 0;
  Timer? _persistProgressTimer;

  CourseVideo? get _video {
    final course = widget.viewModel.courses
        .cast<Course?>()
        .firstWhere((c) => c?.id == widget.courseId, orElse: () => null);
    return course?.videos
        .cast<CourseVideo?>()
        .firstWhere((v) => v?.id == widget.videoId, orElse: () => null);
  }

  double get _effectiveWatchedFraction {
    final base = _persistedWatchedFraction.clamp(0.0, 1.0);
    final ctrl = _videoCtrl;
    final nativeDurSec = (ctrl != null && ctrl.value.isInitialized)
        ? ctrl.value.duration.inSeconds
        : 0;
    final durSec = nativeDurSec > 0 ? nativeDurSec : _webDurationSec;
    if (durSec <= 0 || _sessionWatchedBuckets.isEmpty) {
      return base;
    }
    final added = (_sessionWatchedBuckets.length * 2.0) / durSec;
    return math.max(base, (base + added).clamp(0.0, 1.0));
  }

  @override
  void initState() {
    super.initState();
    final v = _video;
    _rating = v?.understandingRating ?? 0;
    _persistedWatchedFraction = v?.watchedFraction ?? 0.0;
    _lastKnownPositionSec = v?.lastPositionSec ?? 0;
    _persistProgressTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) {
        if (_sessionWatchedBuckets.length != _lastSavedBucketCount) {
          _lastSavedBucketCount = _sessionWatchedBuckets.length;
          unawaited(_flushWatchProgress());
        }
      },
    );
    _initNativeVideoPlayer();
  }

  Future<void> _initNativeVideoPlayer() async {
    final v = _video;
    if (v == null || v.youtubeVideoId.isEmpty) {
      if (mounted) {
        setState(() {
          _playerLoading = false;
          _playerError = 'Invalid video link';
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _playerLoading = true;
        _playerError = null;
        _usingWebView = false;
        _webWatchMode = false;
      });
    }

    try {
      final streamUri =
          await widget.viewModel.resolveDirectVideoStreamUrl(v.youtubeVideoId);
      if (!mounted) return;
      if (streamUri != null) {
        final prev = _videoCtrl;
        final ctrl = VideoPlayerController.networkUrl(streamUri);
        await ctrl.initialize().timeout(const Duration(seconds: 9));
        if (!mounted) {
          await ctrl.dispose();
          return;
        }
        await prev?.dispose();

        final resumeSec = v.lastPositionSec;
        final durSec = ctrl.value.duration.inSeconds;
        if (resumeSec > 2 && durSec > 10 && resumeSec < durSec - 3) {
          await ctrl.seekTo(Duration(seconds: resumeSec));
          _lastKnownPositionSec = resumeSec;
        }

        ctrl.addListener(_onPlayerTick);
        await ctrl.setPlaybackSpeed(_playbackSpeed);
        await ctrl.play();

        setState(() {
          _videoCtrl = ctrl;
          _usingWebView = false;
          _playerLoading = false;
          _controlsVisible = true;
        });
        _scheduleHideControls();
        return;
      }
    } catch (_) {
      // Fall through cleanly to the in-app YouTube WebView player below.
    }

    await _initWebViewFallback(v);
  }

  Future<void> _initWebViewFallback(CourseVideo v) async {
    if (!mounted) return;
    if (WebViewPlatform.instance == null) {
      setState(() {
        _playerLoading = false;
        _usingWebView = false;
        _playerError = 'Could not load video stream';
      });
      return;
    }

    final embeddable = await widget.viewModel.isVideoEmbeddable(v.youtubeVideoId);
    if (!mounted) return;

    final resumeSec = v.lastPositionSec > 2 ? v.lastPositionSec : 0;
    final ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Mobile Safari/537.36',
      )
      ..addJavaScriptChannel(
        'SkillOraPlayer',
        onMessageReceived: _onWebPlayerMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _playerLoading = false);
            if (_webWatchMode) {
              _injectWatchTrackerJs();
            }
          },
          onWebResourceError: (err) {
            if (err.isForMainFrame != true || !mounted) return;
            if (!_webWatchMode) {
              _switchToWatchMode(v);
            } else {
              setState(() {
                _playerLoading = false;
                _usingWebView = false;
                _playerError = 'Unable to load YouTube video';
              });
            }
          },
          onNavigationRequest: (req) {
            final uri = Uri.tryParse(req.url);
            if (uri == null) return NavigationDecision.prevent;
            final h = uri.host.toLowerCase();
            final allowed = uri.scheme == 'about' ||
                uri.scheme == 'data' ||
                h.contains('youtube.com') ||
                h.contains('youtube-nocookie.com') ||
                h.contains('youtu.be') ||
                h.contains('ytimg.com') ||
                h.contains('googlevideo.com') ||
                h.contains('ggpht.com') ||
                h.contains('gstatic.com') ||
                h.contains('google.com');
            return allowed
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
        ),
      );

    final platformCtrl = ctrl.platform;
    if (platformCtrl is AndroidWebViewController) {
      await platformCtrl.setMediaPlaybackRequiresUserGesture(false);
      await platformCtrl.setUseWideViewPort(true);
    }

    _webCtrl = ctrl;
    setState(() {
      _usingWebView = true;
      _webWatchMode = !embeddable;
      _playerLoading = true;
      _playerError = null;
    });

    if (!embeddable) {
      await ctrl.loadRequest(
        Uri.parse(
          'https://m.youtube.com/watch?v=${v.youtubeVideoId}${resumeSec > 0 ? '&t=${resumeSec}s' : ''}',
        ),
      );
      return;
    }

    final startParam = resumeSec > 0 ? 'start: $resumeSec,' : '';
    final embedHtml = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
  <style>
    html,body,#player{margin:0;padding:0;width:100%;height:100%;background:#000;overflow:hidden;}
  </style>
</head>
<body>
  <div id="player"></div>
  <script src="https://www.youtube.com/iframe_api"></script>
  <script>
    var player;
    var timer;
    function post(obj) {
      try { SkillOraPlayer.postMessage(JSON.stringify(obj)); } catch (_) {}
    }
    function onYouTubeIframeAPIReady() {
      player = new YT.Player('player', {
        width: '100%',
        height: '100%',
        videoId: '${v.youtubeVideoId}',
        playerVars: {
          autoplay: 1,
          playsinline: 1,
          rel: 0,
          modestbranding: 1,
          enablejsapi: 1,
          origin: 'https://www.youtube.com',
          $startParam
        },
        events: {
          onReady: function(e) {
            post({type: 'ready', dur: Math.floor(e.target.getDuration() || 0)});
            try { e.target.playVideo(); } catch (_) {}
            if (timer) clearInterval(timer);
            timer = setInterval(function() {
              if (!player || typeof player.getPlayerState !== 'function') return;
              var st = player.getPlayerState();
              var cur = Math.floor(player.getCurrentTime() || 0);
              var dur = Math.floor(player.getDuration() || 0);
              post({type: 'tick', pos: cur, dur: dur, playing: st === 1, ended: st === 0});
            }, 1000);
          },
          onError: function(e) {
            post({type: 'embed_error', code: e ? e.data : -1});
          }
        }
      });
    }
  </script>
</body>
</html>
''';
    await ctrl.loadHtmlString(embedHtml, baseUrl: 'https://www.youtube.com');
  }

  Future<void> _switchToWatchMode(CourseVideo v) async {
    final ctrl = _webCtrl;
    if (ctrl == null || !mounted || _webWatchMode) return;
    setState(() {
      _webWatchMode = true;
      _playerLoading = true;
    });
    final resumeSec = _lastKnownPositionSec > 2 ? _lastKnownPositionSec : 0;
    await ctrl.loadRequest(
      Uri.parse(
        'https://m.youtube.com/watch?v=${v.youtubeVideoId}${resumeSec > 0 ? '&t=${resumeSec}s' : ''}',
      ),
    );
  }

  void _injectWatchTrackerJs() {
    _webCtrl?.runJavaScript('''
      (function(){
        if (window._skillOraHooked) return;
        window._skillOraHooked = true;
        setInterval(function(){
          var vid = document.querySelector('video');
          if (!vid) return;
          var pos = Math.floor(vid.currentTime || 0);
          var dur = Math.floor(vid.duration || 0);
          var playing = !vid.paused && !vid.ended && vid.readyState >= 2;
          try {
            SkillOraPlayer.postMessage(JSON.stringify({
              type: 'tick', pos: pos, dur: dur, playing: playing, ended: !!vid.ended
            }));
          } catch (_) {}
        }, 1000);
      })();
    ''');
  }

  void _onWebPlayerMessage(JavaScriptMessage msg) {
    if (!mounted) return;
    try {
      final data = jsonDecode(msg.message) as Map<String, dynamic>;
      final type = data['type'] as String?;
      if (type == 'embed_error') {
        final v = _video;
        if (v != null && !_webWatchMode) {
          _switchToWatchMode(v);
        }
        return;
      }
      if (type == 'ready') {
        final dur = (data['dur'] as num?)?.toInt() ?? 0;
        if (dur > 0) setState(() => _webDurationSec = dur);
        return;
      }
      if (type == 'tick') {
        final posSec = (data['pos'] as num?)?.toInt() ?? 0;
        final durSec = (data['dur'] as num?)?.toInt() ?? 0;
        final isPlaying = data['playing'] == true;
        final ended = data['ended'] == true;
        if (durSec > 0) _webDurationSec = durSec;
        _recordPlaybackSample(
          posSec: posSec,
          durSec: _webDurationSec,
          isPlaying: isPlaying,
          ended: ended,
        );
      }
    } catch (_) {}
  }

  void _recordPlaybackSample({
    required int posSec,
    required int durSec,
    required bool isPlaying,
    required bool ended,
  }) {
    _lastKnownPositionSec = posSec;
    if (durSec > 0) {
      final prev = _lastPlayingPosSec;
      final reachedEnd =
          !isPlaying && durSec > 0 && (ended || posSec >= durSec - 2);
      if (isPlaying || (prev != null && reachedEnd)) {
        if (prev != null) {
          final delta = posSec - prev;
          if (delta >= 0 && delta <= 5) {
            for (var s = prev; s <= posSec; s++) {
              _sessionWatchedBuckets.add(s ~/ 2);
            }
          }
        } else {
          _sessionWatchedBuckets.add(posSec ~/ 2);
        }
        if (isPlaying) {
          _lastPlayingPosSec = posSec;
          if (_sessionWatchedBuckets.length - _lastSavedBucketCount >= 6) {
            _lastSavedBucketCount = _sessionWatchedBuckets.length;
            unawaited(_flushWatchProgress());
          }
        } else {
          _lastPlayingPosSec = null;
          _lastSavedBucketCount = _sessionWatchedBuckets.length;
          unawaited(_flushWatchProgress());
        }
      } else {
        _lastPlayingPosSec = null;
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _flushWatchProgress() async {
    final v = _video;
    if (v == null) return;
    await widget.viewModel.updateVideoWatchProgress(
      video: v,
      watchedFraction: _effectiveWatchedFraction,
      lastPositionSec: _lastKnownPositionSec,
    );
  }

  void _onPlayerTick() {
    final ctrl = _videoCtrl;
    if (ctrl != null && ctrl.value.isInitialized) {
      final val = ctrl.value;
      _recordPlaybackSample(
        posSec: val.position.inSeconds,
        durSec: val.duration.inSeconds,
        isPlaying: val.isPlaying,
        ended: val.duration > Duration.zero &&
            val.position.inSeconds >= val.duration.inSeconds - 2,
      );
      return;
    }
    if (mounted) setState(() {});
  }

  void _scheduleHideControls() {
    _hideControlsTimer?.cancel();
    if (_videoCtrl?.value.isPlaying ?? false) {
      _hideControlsTimer = Timer(const Duration(seconds: 3), () {
        if (mounted && (_videoCtrl?.value.isPlaying ?? false)) {
          setState(() => _controlsVisible = false);
        }
      });
    }
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) {
      _scheduleHideControls();
    }
  }

  Future<void> _togglePlayPause() async {
    final ctrl = _videoCtrl;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    HapticFeedback.selectionClick();
    if (ctrl.value.isPlaying) {
      await ctrl.pause();
      _hideControlsTimer?.cancel();
      if (mounted) setState(() => _controlsVisible = true);
    } else {
      if (ctrl.value.position >= ctrl.value.duration &&
          ctrl.value.duration > Duration.zero) {
        await ctrl.seekTo(Duration.zero);
      }
      await ctrl.play();
      _scheduleHideControls();
    }
  }

  Future<void> _seekBy(Duration delta) async {
    final ctrl = _videoCtrl;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    HapticFeedback.selectionClick();
    _lastPlayingPosSec = null;
    final target = ctrl.value.position + delta;
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > ctrl.value.duration ? ctrl.value.duration : target);
    await ctrl.seekTo(clamped);
    _scheduleHideControls();
  }

  Future<void> _cycleSpeed() async {
    final ctrl = _videoCtrl;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    HapticFeedback.selectionClick();
    const speeds = [1.0, 1.25, 1.5, 2.0];
    final nextIdx = (speeds.indexOf(_playbackSpeed) + 1) % speeds.length;
    final nextSpeed = speeds[nextIdx];
    await ctrl.setPlaybackSpeed(nextSpeed);
    if (mounted) {
      setState(() => _playbackSpeed = nextSpeed);
      _scheduleHideControls();
    }
  }

  Future<void> _openFullscreen() async {
    final ctrl = _videoCtrl;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    HapticFeedback.selectionClick();
    _hideControlsTimer?.cancel();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _FullscreenVideoPage(
          controller: ctrl,
          title: _video?.title ?? '',
          initialSpeed: _playbackSpeed,
          onSpeedChanged: (s) {
            if (mounted) setState(() => _playbackSpeed = s);
          },
        ),
      ),
    );
    if (mounted) _scheduleHideControls();
  }

  Future<void> _openInExternalYouTube(CourseVideo v) async {
    final uri = Uri.tryParse(v.youtubeUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _celebrateCompletion(
    CourseVideo video, {
    required bool wasCompletedBefore,
  }) async {
    if (wasCompletedBefore) return;
    var hadVideoToday = false;
    var streakDays = 1;
    var last7Days = const [false, false, false, false, false, false, true];
    final repo = widget.repository;
    if (repo != null) {
      hadVideoToday = await repo.hasCompletedVideoToday();
    }

    await widget.viewModel.saveVideoSessionNotes(
      video: video,
      notes: video.notes,
      understandingRating: _rating,
      markCompleted: true,
      watchedFraction: _effectiveWatchedFraction,
      lastPositionSec: _lastKnownPositionSec,
    );

    if (repo != null) {
      final afterStreak = await repo.loadStreakInfo();
      streakDays = afterStreak.currentDays;
      last7Days = afterStreak.last7Days;
    }

    if (!mounted) return;
    await showLessonCelebrationDialog(
      context,
      videoIndex: widget.videoIndex,
      videoTitle: video.title,
      splashyConfig: widget.userProfile?.splashyConfig ?? const SplashyConfig(),
      streakDays: streakDays,
      isFirstToday: !hadVideoToday,
      last7Days: last7Days,
    );
  }

  @override
  void dispose() {
    _persistProgressTimer?.cancel();
    _hideControlsTimer?.cancel();
    if (_sessionWatchedBuckets.isNotEmpty) {
      unawaited(_flushWatchProgress());
    }
    _videoCtrl?.removeListener(_onPlayerTick);
    _videoCtrl?.dispose();
    super.dispose();
  }

  Future<void> _saveNotes({bool showFeedback = true}) async {
    final v = _video;
    if (v == null) return;
    final wasCompleted = v.isCompleted;
    final watched = _effectiveWatchedFraction;
    final canComplete =
        wasCompleted || watched >= CourseVideo.completionWatchThreshold;
    HapticFeedback.lightImpact();
    if (!wasCompleted && canComplete && showFeedback) {
      await _celebrateCompletion(v, wasCompletedBefore: false);
      return;
    }
    await widget.viewModel.saveVideoSessionNotes(
      video: v,
      notes: v.notes,
      understandingRating: _rating,
      markCompleted: wasCompleted,
      watchedFraction: watched,
      lastPositionSec: _lastKnownPositionSec,
    );
    if (showFeedback && mounted) {
      final pct = (watched * 100).round().clamp(0, 100);
      SoundFx.success();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasCompleted
                ? 'Saved'
                : 'Saved • Watch ${(CourseVideo.completionWatchThreshold * 100).round()}% to complete ($pct% watched)',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _uploadPhotosAsPdf(CourseVideo video) async {
    SoundFx.tap();
    final created = await widget.viewModel.pickPhotosAndCreatePdf(
      video: video,
    );
    if (!mounted) return;
    if (created != null) {
      SoundFx.success();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF added: ${created.title}'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _attachExistingPdf(CourseVideo video) async {
    SoundFx.tap();
    final added = await widget.viewModel.pickAndAttachExistingPdfs(
      video: video,
    );
    if (!mounted || added.isEmpty) return;
    SoundFx.success();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added.length == 1
              ? 'PDF added: ${added.first.title}'
              : '${added.length} PDFs added',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openAttachmentPdf(VideoPdfAttachment attachment) {
    SoundFx.tap();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TextbookReaderScreen(
          isStandaloneAttachment: true,
          book: Textbook(
            id: attachment.id,
            title: attachment.title,
            subject: 'Video Notes',
            filePath: attachment.filePath,
            fileName: '${attachment.title}.pdf',
            totalPages: attachment.pageCount,
            currentPage: 1,
            addedAtMs: attachment.createdAtMs,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final v = _video;
        if (v == null) {
          return Scaffold(
            backgroundColor: SkillOraColors.clayCanvas,
            appBar: AppBar(title: const Text('Lesson')),
            body: const Center(child: Text('Video not found')),
          );
        }

        final ctrl = _videoCtrl;
        final isReady = ctrl != null && ctrl.value.isInitialized;

        return Scaffold(
          backgroundColor: SkillOraColors.clayCanvas,
          appBar: AppBar(
            backgroundColor: SkillOraColors.clayCanvas,
            title: Text(
              v.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: ResponsiveBody(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
              children: [
                // Native fitted 16:9 ExoPlayer video player
                Container(
                  decoration: clayBoxDecoration(radius: 22).copyWith(
                    color: Colors.black,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (isReady)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _toggleControls,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Container(
                                  color: Colors.black,
                                  child: Center(
                                    child: AspectRatio(
                                      aspectRatio: ctrl.value.aspectRatio > 0
                                          ? ctrl.value.aspectRatio
                                          : 16 / 9,
                                      child: VideoPlayer(ctrl),
                                    ),
                                  ),
                                ),
                                if (ctrl.value.isBuffering)
                                  const Center(
                                    child: SkillOraLoader(
                                      size: 28,
                                      color: Colors.white,
                                    ),
                                  ),
                                AnimatedOpacity(
                                  opacity: _controlsVisible ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 200),
                                  child: IgnorePointer(
                                    ignoring: !_controlsVisible,
                                    child: _VideoControlsOverlay(
                                      controller: ctrl,
                                      speed: _playbackSpeed,
                                      onTogglePlay: _togglePlayPause,
                                      onRewind10: () =>
                                          _seekBy(const Duration(seconds: -10)),
                                      onForward10: () =>
                                          _seekBy(const Duration(seconds: 10)),
                                      onCycleSpeed: _cycleSpeed,
                                      onToggleFullscreen: _openFullscreen,
                                      onSeekStart: () {
                                        _lastPlayingPosSec = null;
                                        _hideControlsTimer?.cancel();
                                      },
                                      onSeekEnd: () {
                                        _lastPlayingPosSec = null;
                                        _scheduleHideControls();
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (_usingWebView && _webCtrl != null)
                          Stack(
                            fit: StackFit.expand,
                            children: [
                              WebViewWidget(controller: _webCtrl!),
                              if (_playerLoading)
                                Container(
                                  color: Colors.black,
                                  child: const Center(
                                    child: SkillOraLoader(
                                      size: 30,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          )
                        else if (_playerLoading)
                          Container(
                            color: Colors.black,
                            child: const Center(
                              child: SkillOraLoader(
                                size: 30,
                                color: Colors.white,
                              ),
                            ),
                          )
                        else
                          Container(
                            color: Colors.black,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _playerError ?? 'Unable to play video',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: _initNativeVideoPlayer,
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Retry'),
                                    ),
                                    const SizedBox(width: 10),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: BorderSide(
                                          color: Colors.white
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                      onPressed: () =>
                                          _openInExternalYouTube(v),
                                      icon: const Icon(
                                        Icons.open_in_new_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('YouTube'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Real watch-progress strip
                Builder(
                  builder: (context) {
                    final watched = _effectiveWatchedFraction;
                    final pct = (watched * 100).round().clamp(0, 100);
                    final readyToComplete = v.isCompleted ||
                        watched >= CourseVideo.completionWatchThreshold;
                    final accent = readyToComplete
                        ? SkillOraColors.success
                        : SkillOraColors.primary;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                readyToComplete
                                    ? Icons.check_circle_rounded
                                    : Icons.play_circle_outline_rounded,
                                size: 16,
                                color: accent,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  v.isCompleted
                                      ? 'Lesson Completed ($pct% watched)'
                                      : (readyToComplete
                                          ? 'Watched $pct% • Ready to complete'
                                          : 'Watched $pct% / ${(CourseVideo.completionWatchThreshold * 100).round()}% to complete'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: readyToComplete
                                        ? SkillOraColors.success
                                        : SkillOraColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: watched,
                              minHeight: 5,
                              backgroundColor:
                                  SkillOraColors.primary.withValues(alpha: 0.14),
                              valueColor: AlwaysStoppedAnimation<Color>(accent),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),

                // Understanding rating
                ClayCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Understanding',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (_rating > 0)
                            StatusPill(
                              label: '$_rating / 5',
                              filled: true,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClaySegmentedNavbar(
                        selectedIndex: (_rating - 1).clamp(0, 4),
                        onSelected: (idx) {
                          setState(() => _rating = idx + 1);
                          _saveNotes(showFeedback: false);
                        },
                        items: [
                          for (var i = 1; i <= 5; i++)
                            ClayNavItem(label: '$i'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Handwritten Note Photos -> Multiple PDFs
                ClayCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Note PDFs',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Attach PDF',
                            onPressed: widget.viewModel.isImporting
                                ? null
                                : () => _attachExistingPdf(v),
                            icon: Icon(
                              Icons.picture_as_pdf_rounded,
                              color: SkillOraColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: widget.viewModel.isImporting
                            ? null
                            : () => _uploadPhotosAsPdf(v),
                        icon: widget.viewModel.isImporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.add_a_photo_rounded),
                        label: const Text('Upload Photos as PDF'),
                      ),
                      if (v.pdfAttachments.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        for (var i = 0; i < v.pdfAttachments.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _AttachedPdfTile(
                            attachment: v.pdfAttachments[i],
                            onTap: () => _openAttachmentPdf(v.pdfAttachments[i]),
                            onDelete: () =>
                                widget.viewModel.removeVideoPdfAttachment(
                              video: v,
                              attachmentId: v.pdfAttachments[i].id,
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 14),
                      Builder(
                        builder: (context) {
                          final canComplete = v.isCompleted ||
                              _effectiveWatchedFraction >=
                                  CourseVideo.completionWatchThreshold;
                          return SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () => _saveNotes(),
                              icon: Icon(
                                v.isCompleted
                                    ? Icons.check_rounded
                                    : (canComplete
                                        ? Icons.celebration_rounded
                                        : Icons.save_rounded),
                              ),
                              label: Text(
                                v.isCompleted
                                    ? 'Save'
                                    : (canComplete ? 'Complete Lesson' : 'Save'),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VideoControlsOverlay extends StatelessWidget {
  const _VideoControlsOverlay({
    required this.controller,
    required this.speed,
    required this.onTogglePlay,
    required this.onRewind10,
    required this.onForward10,
    required this.onCycleSpeed,
    required this.onToggleFullscreen,
    this.onSeekStart,
    this.onSeekEnd,
    this.isFullscreen = false,
  });

  final VideoPlayerController controller;
  final double speed;
  final VoidCallback onTogglePlay;
  final VoidCallback onRewind10;
  final VoidCallback onForward10;
  final VoidCallback onCycleSpeed;
  final VoidCallback onToggleFullscreen;
  final VoidCallback? onSeekStart;
  final VoidCallback? onSeekEnd;
  final bool isFullscreen;

  String _formatDuration(Duration d) {
    final totalSec = d.inSeconds;
    final h = totalSec ~/ 3600;
    final m = (totalSec % 3600) ~/ 60;
    final s = totalSec % 60;
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final val = controller.value;
    final durationMs = val.duration.inMilliseconds.clamp(1, 1 << 30);
    final posMs = val.position.inMilliseconds.clamp(0, durationMs);
    final isPlaying = val.isPlaying;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.35),
            Colors.black.withValues(alpha: 0.15),
            Colors.black.withValues(alpha: 0.65),
          ],
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: onRewind10,
                  icon: const Icon(Icons.replay_10_rounded),
                  color: Colors.white,
                  iconSize: 30,
                ),
                const SizedBox(width: 14),
                GestureDetector(
                  onTap: onTogglePlay,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: SkillOraColors.primary.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                IconButton(
                  onPressed: onForward10,
                  icon: const Icon(Icons.forward_10_rounded),
                  color: Colors.white,
                  iconSize: 30,
                ),
              ],
            ),
          ),
          Positioned(
            left: 10,
            right: 6,
            bottom: 4,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 12),
                    activeTrackColor: SkillOraColors.primary,
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.3),
                    thumbColor: Colors.white,
                  ),
                  child: Slider(
                    value: posMs.toDouble(),
                    min: 0,
                    max: durationMs.toDouble(),
                    onChangeStart: (_) => onSeekStart?.call(),
                    onChanged: (v) {
                      controller.seekTo(Duration(milliseconds: v.round()));
                    },
                    onChangeEnd: (_) => onSeekEnd?.call(),
                  ),
                ),
                Row(
                  children: [
                    const SizedBox(width: 6),
                    Text(
                      '${_formatDuration(val.position)} / ${_formatDuration(val.duration)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: onCycleSpeed,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          '${speed == speed.roundToDouble() ? speed.toInt() : speed}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      onPressed: onToggleFullscreen,
                      icon: Icon(
                        isFullscreen
                            ? Icons.fullscreen_exit_rounded
                            : Icons.fullscreen_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FullscreenVideoPage extends StatefulWidget {
  const _FullscreenVideoPage({
    required this.controller,
    required this.title,
    required this.initialSpeed,
    required this.onSpeedChanged,
  });

  final VideoPlayerController controller;
  final String title;
  final double initialSpeed;
  final ValueChanged<double> onSpeedChanged;

  @override
  State<_FullscreenVideoPage> createState() => _FullscreenVideoPageState();
}

class _FullscreenVideoPageState extends State<_FullscreenVideoPage> {
  bool _controlsVisible = true;
  late double _speed = widget.initialSpeed;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
    ]);
    widget.controller.addListener(_tick);
    _scheduleHide();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (widget.controller.value.isPlaying) {
      _hideTimer = Timer(const Duration(seconds: 3), () {
        if (mounted && widget.controller.value.isPlaying) {
          setState(() => _controlsVisible = false);
        }
      });
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.controller.removeListener(_tick);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _controlsVisible = !_controlsVisible);
          if (_controlsVisible) _scheduleHide();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: ctrl.value.aspectRatio > 0
                    ? ctrl.value.aspectRatio
                    : 16 / 9,
                child: VideoPlayer(ctrl),
              ),
            ),
            AnimatedOpacity(
              opacity: _controlsVisible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !_controlsVisible,
                child: Stack(
                  children: [
                    Positioned(
                      top: 12,
                      left: 12,
                      right: 12,
                      child: SafeArea(
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: Colors.white,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _VideoControlsOverlay(
                      controller: ctrl,
                      speed: _speed,
                      isFullscreen: true,
                      onTogglePlay: () async {
                        if (ctrl.value.isPlaying) {
                          await ctrl.pause();
                          _hideTimer?.cancel();
                        } else {
                          await ctrl.play();
                          _scheduleHide();
                        }
                      },
                      onRewind10: () async {
                        final target =
                            ctrl.value.position - const Duration(seconds: 10);
                        await ctrl.seekTo(
                          target < Duration.zero ? Duration.zero : target,
                        );
                        _scheduleHide();
                      },
                      onForward10: () async {
                        final target =
                            ctrl.value.position + const Duration(seconds: 10);
                        await ctrl.seekTo(
                          target > ctrl.value.duration
                              ? ctrl.value.duration
                              : target,
                        );
                        _scheduleHide();
                      },
                      onCycleSpeed: () async {
                        const speeds = [1.0, 1.25, 1.5, 2.0];
                        final next =
                            speeds[(speeds.indexOf(_speed) + 1) % speeds.length];
                        await ctrl.setPlaybackSpeed(next);
                        setState(() => _speed = next);
                        widget.onSpeedChanged(next);
                        _scheduleHide();
                      },
                      onToggleFullscreen: () => Navigator.pop(context),
                      onSeekStart: () => _hideTimer?.cancel(),
                      onSeekEnd: _scheduleHide,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachedPdfTile extends StatelessWidget {
  const _AttachedPdfTile({
    required this.attachment,
    required this.onTap,
    required this.onDelete,
  });

  final VideoPdfAttachment attachment;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: clayRecessedDecoration(radius: 16),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: SkillOraColors.primarySoft,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.picture_as_pdf_rounded,
            color: SkillOraColors.primary,
            size: 20,
          ),
        ),
        title: Text(
          attachment.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: SkillOraColors.textPrimary,
          ),
        ),
        subtitle: Text(
          '${attachment.pageCount} ${attachment.pageCount == 1 ? 'page' : 'pages'}',
          style: TextStyle(
            fontSize: 12,
            color: SkillOraColors.textSecondary,
          ),
        ),
        trailing: IconButton(
          tooltip: 'Remove PDF',
          onPressed: onDelete,
          icon: Icon(
            Icons.delete_outline_rounded,
            size: 20,
            color: SkillOraColors.textTertiary,
          ),
        ),
      ),
    );
  }
}
