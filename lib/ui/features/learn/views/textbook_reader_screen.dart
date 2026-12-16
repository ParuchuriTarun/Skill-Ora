import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../../../../data/services/native_bridge_service.dart';
import '../../../../domain/models/textbook.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/splashy_loading_screen.dart';
import '../view_models/learn_view_model.dart';

/// Continuous vertical PDF-style textbook reader with smooth 2D pinch-to-zoom,
/// free diagonal panning when zoomed, double-tap zoom, zoom pill controls,
/// high-res re-rendering on zoom, and estimated reading progress.
class TextbookReaderScreen extends StatefulWidget {
  const TextbookReaderScreen({
    super.key,
    required this.book,
    this.viewModel,
    this.isStandaloneAttachment = false,
  });

  final Textbook book;
  final LearnViewModel? viewModel;
  final bool isStandaloneAttachment;

  @override
  State<TextbookReaderScreen> createState() => _TextbookReaderScreenState();
}

class _TextbookReaderScreenState extends State<TextbookReaderScreen>
    with TickerProviderStateMixin {
  static const double _minZoom = 1.0;
  static const double _maxZoom = 4.5;
  static const double _pageGap = 10.0;
  static const double _bottomClearance = 88.0;
  static const double _defaultAspect = 1.0 / 1.414;

  final NativeBridgeService _native = NativeBridgeService();
  final ScrollController _textScrollCtrl = ScrollController();

  late int _visiblePage;
  late int _estimatedHighestPage;
  late int _totalPages;
  final Map<int, Uint8List> _pageCache = {};
  final Map<int, int> _pageCacheWidth = {};
  final Map<int, double> _pageAspects = {};
  final Set<int> _inFlightPages = {};
  String? _textContent;
  bool _initializing = true;
  bool _immersiveMode = false;
  Timer? _estimateTimer;
  Timer? _zoomRefetchTimer;
  late final TextEditingController _notesCtrl;

  // Unified 2D Viewport transform state (eliminates nested Scrollable conflicts)
  double _zoomScale = 1.0;
  double _scrollX = 0.0;
  double _scrollY = 0.0;
  Size _viewportSize = Size.zero;
  bool _initialJumpApplied = false;

  // Scale/pan gesture tracking
  double _gestureStartZoom = 1.0;
  double _gestureStartScrollX = 0.0;
  double _gestureStartScrollY = 0.0;
  Offset _gestureStartFocal = Offset.zero;
  double _gestureBaseScale = 1.0;
  int _lastPointerCount = 0;

  Offset _doubleTapLocalPos = Offset.zero;

  // Animated zoom (double-tap) and fling inertia
  late final AnimationController _zoomAnimCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 190),
  );
  late final AnimationController _flingCtrl =
      AnimationController.unbounded(vsync: this);
  VoidCallback? _zoomAnimListener;
  VoidCallback? _flingListener;
  Offset _flingStartScroll = Offset.zero;
  Offset _flingLastDelta = Offset.zero;

  @override
  void initState() {
    super.initState();
    _totalPages = widget.book.totalPages.clamp(1, 10000);
    _visiblePage = widget.book.currentPage.clamp(1, _totalPages);
    _estimatedHighestPage = _visiblePage;
    _notesCtrl = TextEditingController(text: widget.book.notes);
    _textScrollCtrl.addListener(_onTextScroll);
    _initReader();
  }

  Future<void> _initReader() async {
    if (widget.book.isPdf) {
      final count = await _native.getPdfPageCount(widget.book.filePath);
      if (!mounted) return;
      if (count > 0 && count != _totalPages) {
        _totalPages = count;
        _visiblePage = _visiblePage.clamp(1, count);
        _estimatedHighestPage = _estimatedHighestPage.clamp(1, count);
        await widget.viewModel?.updateTextbookProgress(
          widget.book,
          totalPages: count,
          currentPage: _estimatedHighestPage,
        );
      }
      setState(() => _initializing = false);
      _prefetchAround(_visiblePage);
    } else {
      try {
        final content = await File(widget.book.filePath).readAsString();
        if (!mounted) return;
        setState(() {
          _textContent = content;
          _initializing = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _textContent = 'Preview not supported for this file format ($e).';
          _initializing = false;
        });
      }
    }
  }

  void _onTextScroll() {
    if (!_textScrollCtrl.hasClients) return;
    final maxExt = _textScrollCtrl.position.maxScrollExtent;
    if (maxExt <= 0) return;
    final frac = (_textScrollCtrl.offset / maxExt).clamp(0.0, 1.0);
    final estPage = (frac * (_totalPages - 1)).round() + 1;
    _scheduleEstimatedProgressUpdate(estPage.clamp(1, _totalPages));
  }

  void _scheduleEstimatedProgressUpdate(int viewedPage) {
    if (widget.viewModel == null) return;
    _estimateTimer?.cancel();
    _estimateTimer = Timer(const Duration(milliseconds: 650), () async {
      if (!mounted) return;
      final nextEstimated = viewedPage > _estimatedHighestPage
          ? viewedPage
          : _estimatedHighestPage;
      if (nextEstimated != _estimatedHighestPage ||
          viewedPage != widget.book.currentPage) {
        _estimatedHighestPage = nextEstimated;
        await widget.viewModel?.updateTextbookProgress(
          widget.book,
          currentPage: nextEstimated,
          totalPages: _totalPages,
        );
      }
    });
  }

  int get _desiredRenderWidth {
    if (_zoomScale >= 2.2) return 2200;
    if (_zoomScale >= 1.45) return 1800;
    return 1200;
  }

  double? _extractPngAspectRatio(Uint8List bytes) {
    // Parse PNG IHDR chunk header directly (magic + length + 'IHDR' + width + height)
    if (bytes.length < 24) return null;
    if (bytes[0] != 0x89 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x4E ||
        bytes[3] != 0x47) {
      return null;
    }
    final width =
        (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
    final height =
        (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
    if (width <= 0 || height <= 0) return null;
    return width / height;
  }

  Future<void> _prefetchAround(int centerPage) async {
    for (final p in [
      centerPage,
      centerPage + 1,
      centerPage - 1,
      centerPage + 2,
    ]) {
      if (p >= 1 && p <= _totalPages) {
        _ensurePageRendered(p);
      }
    }
  }

  Future<void> _ensurePageRendered(int oneBasedPage) async {
    final desiredWidth = _desiredRenderWidth;
    final cachedWidth = _pageCacheWidth[oneBasedPage] ?? 0;
    if ((_pageCache.containsKey(oneBasedPage) && cachedWidth >= desiredWidth) ||
        _inFlightPages.contains(oneBasedPage)) {
      return;
    }
    _inFlightPages.add(oneBasedPage);
    try {
      final bytes = await _native.renderPdfPage(
        widget.book.filePath,
        oneBasedPage - 1,
        width: desiredWidth,
      );
      if (!mounted || bytes == null) return;
      final parsedAspect = _extractPngAspectRatio(bytes);
      setState(() {
        if (parsedAspect != null) {
          final oldAspect = _pageAspects[oneBasedPage];
          _pageAspects[oneBasedPage] = parsedAspect;
          // Preserve reading position cleanly if a page above the fold changed height.
          if (oldAspect == null &&
              oneBasedPage < _visiblePage &&
              !_viewportSize.isEmpty) {
            final baseW = math.max(100.0, _viewportSize.width - _pageGap * 2);
            final oldH = baseW / _defaultAspect;
            final newH = baseW / parsedAspect;
            _scrollY = math.max(0.0, _scrollY + (newH - oldH) * _zoomScale);
          }
        }
        _pageCache[oneBasedPage] = bytes;
        _pageCacheWidth[oneBasedPage] = desiredWidth;
        if (_pageCache.length > 14) {
          final keys = _pageCache.keys.toList()
            ..sort((a, b) =>
                (b - _visiblePage).abs().compareTo((a - _visiblePage).abs()));
          for (final k in keys.take(_pageCache.length - 12)) {
            _pageCache.remove(k);
            _pageCacheWidth.remove(k);
          }
        }
      });
    } finally {
      _inFlightPages.remove(oneBasedPage);
    }
  }

  /// Computes unscaled page layout boxes `[top, height]` for pages `1.._totalPages`
  /// plus the unscaled total document height.
  ({List<double> tops, List<double> heights, double totalHeight})
      _computeDocMetrics(double viewportWidth) {
    final basePageWidth = math.max(100.0, viewportWidth - _pageGap * 2);
    final tops = List<double>.filled(_totalPages, 0.0);
    final heights = List<double>.filled(_totalPages, 0.0);
    var cursorY = _pageGap;
    for (var i = 0; i < _totalPages; i++) {
      final aspect = _pageAspects[i + 1] ?? _defaultAspect;
      final h = basePageWidth / aspect;
      tops[i] = cursorY;
      heights[i] = h;
      cursorY += h + _pageGap;
    }
    return (
      tops: tops,
      heights: heights,
      totalHeight: cursorY + _bottomClearance,
    );
  }

  ({double maxX, double maxY}) _maxScrollFor(
    double zoom,
    Size viewport,
    double totalDocHeight,
  ) {
    if (viewport.isEmpty) return (maxX: 0.0, maxY: 0.0);
    return (
      maxX: math.max(0.0, viewport.width * zoom - viewport.width),
      maxY: math.max(0.0, totalDocHeight * zoom - viewport.height),
    );
  }

  void _updateVisiblePage(
    ({List<double> tops, List<double> heights, double totalHeight}) metrics,
  ) {
    if (_viewportSize.isEmpty || _totalPages <= 0) return;
    final probeDocY = (_scrollY + _viewportSize.height * 0.42) / _zoomScale;
    var nextPage = _totalPages;
    for (var i = 0; i < _totalPages; i++) {
      final bottom = metrics.tops[i] + metrics.heights[i] + _pageGap * 0.5;
      if (probeDocY <= bottom) {
        nextPage = i + 1;
        break;
      }
    }
    nextPage = nextPage.clamp(1, _totalPages);
    if (nextPage != _visiblePage) {
      _visiblePage = nextPage;
      _prefetchAround(nextPage);
    }
    _scheduleEstimatedProgressUpdate(nextPage);
  }

  void _scheduleZoomQualityRefetch() {
    _zoomRefetchTimer?.cancel();
    _zoomRefetchTimer = Timer(const Duration(milliseconds: 140), () {
      if (mounted && _zoomScale >= 1.45) {
        _prefetchAround(_visiblePage);
      }
    });
  }

  void _applyTransform({
    required double zoom,
    required double scrollX,
    required double scrollY,
  }) {
    final metrics = _computeDocMetrics(_viewportSize.width);
    final bounds = _maxScrollFor(zoom, _viewportSize, metrics.totalHeight);
    _zoomScale = zoom.clamp(_minZoom, _maxZoom);
    _scrollX = scrollX.clamp(0.0, bounds.maxX);
    _scrollY = scrollY.clamp(0.0, bounds.maxY);
    _updateVisiblePage(metrics);
  }

  void _snapZoomTo(double targetZoom, Offset focalInViewport) {
    final clamped = targetZoom.clamp(_minZoom, _maxZoom);
    if (!widget.book.isPdf || _viewportSize.isEmpty) {
      setState(() => _zoomScale = clamped);
      return;
    }
    _flingCtrl.stop();
    _zoomAnimCtrl.stop();
    final oldZoom = _zoomScale;
    final docFocalX = (_scrollX + focalInViewport.dx) / oldZoom;
    final docFocalY = (_scrollY + focalInViewport.dy) / oldZoom;
    setState(() {
      _applyTransform(
        zoom: clamped,
        scrollX: docFocalX * clamped - focalInViewport.dx,
        scrollY: docFocalY * clamped - focalInViewport.dy,
      );
    });
    _scheduleZoomQualityRefetch();
  }

  void _animateZoomTo(double targetZoom, Offset focalInViewport) {
    final clampedTarget = targetZoom.clamp(_minZoom, _maxZoom);
    if (!widget.book.isPdf || _viewportSize.isEmpty) {
      setState(() => _zoomScale = clampedTarget);
      return;
    }
    _flingCtrl.stop();
    _zoomAnimCtrl.stop();
    if (_zoomAnimListener != null) {
      _zoomAnimCtrl.removeListener(_zoomAnimListener!);
    }

    final startZoom = _zoomScale;
    final startScrollX = _scrollX;
    final startScrollY = _scrollY;
    final docFocalX = (startScrollX + focalInViewport.dx) / startZoom;
    final docFocalY = (startScrollY + focalInViewport.dy) / startZoom;

    final curved = CurvedAnimation(
      parent: _zoomAnimCtrl,
      curve: Curves.easeOutCubic,
    );

    _zoomAnimListener = () {
      if (!mounted) return;
      final z = startZoom + (clampedTarget - startZoom) * curved.value;
      final nextX = docFocalX * z - focalInViewport.dx;
      final nextY = docFocalY * z - focalInViewport.dy;
      setState(() {
        _applyTransform(zoom: z, scrollX: nextX, scrollY: nextY);
      });
      if (_zoomAnimCtrl.isCompleted) {
        _scheduleZoomQualityRefetch();
      }
    };
    _zoomAnimCtrl
      ..addListener(_zoomAnimListener!)
      ..forward(from: 0.0);
  }

  void _stepZoom(double delta) {
    HapticFeedback.selectionClick();
    final center = _viewportSize.isEmpty
        ? const Offset(180, 280)
        : Offset(_viewportSize.width / 2, _viewportSize.height / 2);
    _snapZoomTo(_zoomScale + delta, center);
  }

  void _handleDoubleTap() {
    HapticFeedback.selectionClick();
    final target = _zoomScale > 1.25 ? 1.0 : 2.25;
    final focal = _doubleTapLocalPos == Offset.zero
        ? Offset(_viewportSize.width / 2, _viewportSize.height / 2)
        : _doubleTapLocalPos;
    _animateZoomTo(target, focal);
  }

  void _onScaleStart(ScaleStartDetails details) {
    _flingCtrl.stop();
    _zoomAnimCtrl.stop();
    _gestureStartZoom = _zoomScale;
    _gestureStartScrollX = _scrollX;
    _gestureStartScrollY = _scrollY;
    _gestureStartFocal = details.localFocalPoint;
    _gestureBaseScale = 1.0;
    _lastPointerCount = details.pointerCount;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_viewportSize.isEmpty) return;

    // Re-anchor smoothly if fingers are added or lifted mid-gesture (e.g. 1->2 or 2->1)
    if (details.pointerCount != _lastPointerCount) {
      _gestureStartZoom = _zoomScale;
      _gestureStartScrollX = _scrollX;
      _gestureStartScrollY = _scrollY;
      _gestureStartFocal = details.localFocalPoint;
      _gestureBaseScale = details.scale == 0.0 ? 1.0 : details.scale;
      _lastPointerCount = details.pointerCount;
      return;
    }

    final relScale = _gestureBaseScale == 0.0
        ? details.scale
        : details.scale / _gestureBaseScale;
    final nextZoom = details.pointerCount >= 2
        ? (_gestureStartZoom * relScale).clamp(_minZoom, _maxZoom)
        : _gestureStartZoom;

    final docStartX =
        (_gestureStartScrollX + _gestureStartFocal.dx) / _gestureStartZoom;
    final docStartY =
        (_gestureStartScrollY + _gestureStartFocal.dy) / _gestureStartZoom;

    final nextScrollX = docStartX * nextZoom - details.localFocalPoint.dx;
    final nextScrollY = docStartY * nextZoom - details.localFocalPoint.dy;

    setState(() {
      _applyTransform(
        zoom: nextZoom,
        scrollX: nextScrollX,
        scrollY: nextScrollY,
      );
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (_zoomScale >= 1.45) {
      _scheduleZoomQualityRefetch();
    }
    final velocity = details.velocity.pixelsPerSecond;
    final speed = velocity.distance;
    if (speed < 90.0 || _viewportSize.isEmpty) return;

    final dir = velocity / speed;
    final sim = FrictionSimulation(0.135, 0.0, speed.clamp(0.0, 3200.0));
    _flingCtrl.stop();
    if (_flingListener != null) {
      _flingCtrl.removeListener(_flingListener!);
    }
    _flingStartScroll = Offset(_scrollX, _scrollY);
    _flingLastDelta = Offset.zero;

    _flingListener = () {
      if (!mounted) return;
      final dist = _flingCtrl.value;
      // Moving finger down (+Y) scrolls viewport up (-scrollY).
      final nextX = _flingStartScroll.dx - dir.dx * dist;
      final nextY = _flingStartScroll.dy - dir.dy * dist;
      final metrics = _computeDocMetrics(_viewportSize.width);
      final bounds = _maxScrollFor(_zoomScale, _viewportSize, metrics.totalHeight);
      final clampedX = nextX.clamp(0.0, bounds.maxX);
      final clampedY = nextY.clamp(0.0, bounds.maxY);

      setState(() {
        _applyTransform(
          zoom: _zoomScale,
          scrollX: clampedX,
          scrollY: clampedY,
        );
      });

      final currentDelta = Offset(clampedX, clampedY) - _flingStartScroll;
      if ((currentDelta - _flingLastDelta).distance < 0.15 &&
          _flingCtrl.velocity.abs() < 40) {
        _flingCtrl.stop();
      }
      _flingLastDelta = currentDelta;
    };
    _flingCtrl
      ..addListener(_flingListener!)
      ..animateWith(sim);
  }

  @override
  void dispose() {
    _estimateTimer?.cancel();
    _zoomRefetchTimer?.cancel();
    _zoomAnimCtrl.dispose();
    _flingCtrl.dispose();
    _textScrollCtrl.removeListener(_onTextScroll);
    _textScrollCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _openBookNotes() {
    if (widget.viewModel == null) return;
    showClayPopupDialog<void>(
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
                  Expanded(
                    child: Text(
                      'Notes: ${widget.book.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                minLines: 5,
                maxLines: 10,
                decoration: const InputDecoration(
                  hintText:
                      'Write textbook highlights, chapter summaries, page references...',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  await widget.viewModel?.updateTextbookProgress(
                    widget.book,
                    notes: _notesCtrl.text,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Textbook Notes'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteBook() async {
    if (widget.viewModel == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Textbook?'),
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
    if (ok == true) {
      await widget.viewModel?.deleteTextbook(widget.book);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estPct = _totalPages <= 0
        ? 0
        : ((_estimatedHighestPage / _totalPages) * 100).round().clamp(0, 100);

    return Scaffold(
      backgroundColor:
          _immersiveMode ? Colors.white : const Color(0xFFE5ECF5),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.only(
                top: _immersiveMode
                    ? 0.0
                    : MediaQuery.paddingOf(context).top + kToolbarHeight,
              ),
              child: _initializing
                  ? const SplashyContentLoader()
                  : widget.book.isPdf
                      ? LayoutBuilder(
                          builder: (context, constraints) {
                            _viewportSize = constraints.biggest;
                            final metrics =
                                _computeDocMetrics(constraints.maxWidth);
                            if (!_initialJumpApplied) {
                              _initialJumpApplied = true;
                              if (_visiblePage > 1 &&
                                  _visiblePage <= metrics.tops.length) {
                                final bounds = _maxScrollFor(
                                  _zoomScale,
                                  _viewportSize,
                                  metrics.totalHeight,
                                );
                                _scrollY = (metrics.tops[_visiblePage - 1] *
                                        _zoomScale)
                                    .clamp(0.0, bounds.maxY);
                              }
                            }

                            final basePageWidth = math.max(
                                100.0, constraints.maxWidth - _pageGap * 2);
                            final scaledPageWidth = basePageWidth * _zoomScale;
                            final scaledLeft = _pageGap * _zoomScale - _scrollX;

                            // Determine virtualized slice of pages intersecting viewport (+1 buffer)
                            final viewTop = _scrollY;
                            final viewBottom = _scrollY + constraints.maxHeight;
                            var firstIdx = 0;
                            var lastIdx = _totalPages - 1;
                            for (var i = 0; i < _totalPages; i++) {
                              final bottom =
                                  (metrics.tops[i] + metrics.heights[i]) *
                                      _zoomScale;
                              if (bottom >= viewTop - 220) {
                                firstIdx = math.max(0, i - 1);
                                break;
                              }
                            }
                            for (var i = firstIdx; i < _totalPages; i++) {
                              final top = metrics.tops[i] * _zoomScale;
                              if (top > viewBottom + 220) {
                                lastIdx = math.min(_totalPages - 1, i);
                                break;
                              }
                            }

                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(
                                () => _immersiveMode = !_immersiveMode,
                              ),
                              onDoubleTapDown: (d) =>
                                  _doubleTapLocalPos = d.localPosition,
                              onDoubleTap: _handleDoubleTap,
                              onScaleStart: _onScaleStart,
                              onScaleUpdate: _onScaleUpdate,
                              onScaleEnd: _onScaleEnd,
                              child: ClipRect(
                                child: Stack(
                                  clipBehavior: Clip.hardEdge,
                                  children: [
                                    for (var i = firstIdx; i <= lastIdx; i++)
                                      _buildPositionedPage(
                                        pageNum: i + 1,
                                        left: scaledLeft,
                                        top: metrics.tops[i] * _zoomScale -
                                            _scrollY,
                                        width: scaledPageWidth,
                                        height: metrics.heights[i] * _zoomScale,
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        )
                      : GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(
                            () => _immersiveMode = !_immersiveMode,
                          ),
                          child: SingleChildScrollView(
                            controller: _textScrollCtrl,
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 86),
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: SelectableText(
                                _textContent ?? '',
                                style: TextStyle(
                                  fontSize: 15.5 * _zoomScale,
                                  height: 1.65,
                                ),
                              ),
                            ),
                          ),
                        ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: _immersiveMode,
              child: AnimatedSlide(
                offset: _immersiveMode ? const Offset(0, -1) : Offset.zero,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: _immersiveMode ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 180),
                  child: Material(
                    color: SkillOraColors.surface,
                    elevation: 1,
                    child: SafeArea(
                      bottom: false,
                      child: SizedBox(
                        height: kToolbarHeight,
                        child: Row(
                          children: [
                            const BackButton(),
                            Expanded(
                              child: Text(
                                widget.book.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: SkillOraColors.textPrimary,
                                ),
                              ),
                            ),
                            if (!widget.isStandaloneAttachment &&
                                widget.viewModel != null) ...[
                              IconButton(
                                tooltip: 'Textbook Notes',
                                onPressed: _openBookNotes,
                                icon: const Icon(Icons.edit_note_rounded),
                              ),
                              IconButton(
                                tooltip: 'Remove Textbook',
                                onPressed: _confirmDeleteBook,
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!_initializing)
            Positioned(
              left: 14,
              right: 14,
              bottom: 16,
              child: IgnorePointer(
                ignoring: _immersiveMode,
                child: AnimatedSlide(
                  offset: _immersiveMode ? const Offset(0, 1.5) : Offset.zero,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _immersiveMode ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 180),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: SkillOraColors.textPrimary
                                    .withValues(alpha: 0.86),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                widget.book.isPdf
                                    ? (widget.isStandaloneAttachment
                                        ? 'Page $_visiblePage / $_totalPages'
                                        : 'Page $_visiblePage / $_totalPages  •  ~$estPct% read')
                                    : '~$estPct% read',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: SkillOraColors.textPrimary
                                  .withValues(alpha: 0.86),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ZoomPillButton(
                                  tooltip: 'Zoom Out',
                                  icon: Icons.remove_rounded,
                                  enabled: _zoomScale > 1.01,
                                  onTap: () => _stepZoom(-0.4),
                                ),
                                GestureDetector(
                                  onTap: () => _snapZoomTo(
                                    1.0,
                                    Offset(
                                      _viewportSize.width / 2,
                                      _viewportSize.height / 2,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6),
                                    child: Text(
                                      '${(_zoomScale * 100).round()}%',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                _ZoomPillButton(
                                  tooltip: 'Zoom In',
                                  icon: Icons.add_rounded,
                                  enabled: _zoomScale < _maxZoom - 0.01,
                                  onTap: () => _stepZoom(0.4),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPositionedPage({
    required int pageNum,
    required double left,
    required double top,
    required double width,
    required double height,
  }) {
    _ensurePageRendered(pageNum);
    final bytes = _pageCache[pageNum];
    return Positioned(
      key: ValueKey('pdf-page-$pageNum'),
      left: left,
      top: top,
      width: width,
      height: height,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.09),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: bytes != null
            ? Image.memory(
                bytes,
                width: width,
                height: height,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
              )
            : Center(
                child: Text(
                  'Page $pageNum',
                  style: TextStyle(
                    color: SkillOraColors.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
      ),
    );
  }
}

class _ZoomPillButton extends StatelessWidget {
  const _ZoomPillButton({
    required this.tooltip,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 16,
            color: enabled
                ? Colors.white
                : Colors.white.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}
