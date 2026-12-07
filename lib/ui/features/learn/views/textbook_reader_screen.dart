import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../data/services/native_bridge_service.dart';
import '../../../../domain/models/textbook.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/splashy_loading_screen.dart';
import '../view_models/learn_view_model.dart';

/// Continuous vertical PDF-style textbook reader with estimated reading progress.
class TextbookReaderScreen extends StatefulWidget {
  const TextbookReaderScreen({
    super.key,
    required this.book,
    required this.viewModel,
  });

  final Textbook book;
  final LearnViewModel viewModel;

  @override
  State<TextbookReaderScreen> createState() => _TextbookReaderScreenState();
}

class _TextbookReaderScreenState extends State<TextbookReaderScreen> {
  final NativeBridgeService _native = NativeBridgeService();
  final ScrollController _scrollCtrl = ScrollController();

  late int _visiblePage;
  late int _estimatedHighestPage;
  late int _totalPages;
  final Map<int, Uint8List> _pageCache = {};
  final Set<int> _inFlightPages = {};
  String? _textContent;
  bool _initializing = true;
  Timer? _estimateTimer;
  double _lastEstimatedPageExtent = 460.0;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    _totalPages = widget.book.totalPages.clamp(1, 10000);
    _visiblePage = widget.book.currentPage.clamp(1, _totalPages);
    _estimatedHighestPage = _visiblePage;
    _notesCtrl = TextEditingController(text: widget.book.notes);
    _scrollCtrl.addListener(_onScroll);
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
        await widget.viewModel.updateTextbookProgress(
          widget.book,
          totalPages: count,
          currentPage: _estimatedHighestPage,
        );
      }
      setState(() => _initializing = false);
      _prefetchAround(_visiblePage);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _jumpToInitialPage();
      });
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

  void _jumpToInitialPage() {
    if (!_scrollCtrl.hasClients || _visiblePage <= 1 || _totalPages <= 1) return;
    final approxItemHeight = _lastEstimatedPageExtent;
    final target = ((_visiblePage - 1) * approxItemHeight)
        .clamp(0.0, _scrollCtrl.position.maxScrollExtent);
    _scrollCtrl.jumpTo(target);
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final maxExt = _scrollCtrl.position.maxScrollExtent;
    if (maxExt <= 0) return;

    if (widget.book.isPdf) {
      final itemEst = (maxExt + _scrollCtrl.position.viewportDimension) /
          _totalPages.clamp(1, 10000);
      if (itemEst > 120) _lastEstimatedPageExtent = itemEst;
      final offsetRatio = (_scrollCtrl.offset / maxExt).clamp(0.0, 1.0);
      final nextPage =
          (offsetRatio * (_totalPages - 1)).round() + 1;
      final clamped = nextPage.clamp(1, _totalPages);
      if (clamped != _visiblePage) {
        setState(() => _visiblePage = clamped);
        _prefetchAround(clamped);
      }
      _scheduleEstimatedProgressUpdate(clamped);
    } else {
      final frac = (_scrollCtrl.offset / maxExt).clamp(0.0, 1.0);
      final estPage = (frac * (_totalPages - 1)).round() + 1;
      _scheduleEstimatedProgressUpdate(estPage.clamp(1, _totalPages));
    }
  }

  void _scheduleEstimatedProgressUpdate(int viewedPage) {
    _estimateTimer?.cancel();
    _estimateTimer = Timer(const Duration(milliseconds: 650), () async {
      if (!mounted) return;
      // Estimated read tracks forward smoothly without erratic slider snaps
      final nextEstimated = viewedPage > _estimatedHighestPage
          ? viewedPage
          : _estimatedHighestPage;
      if (nextEstimated != _estimatedHighestPage ||
          viewedPage != widget.book.currentPage) {
        _estimatedHighestPage = nextEstimated;
        await widget.viewModel.updateTextbookProgress(
          widget.book,
          currentPage: nextEstimated,
          totalPages: _totalPages,
        );
      }
    });
  }

  Future<void> _prefetchAround(int centerPage) async {
    for (final p in [centerPage, centerPage + 1, centerPage - 1, centerPage + 2]) {
      if (p >= 1 && p <= _totalPages) {
        _ensurePageRendered(p);
      }
    }
  }

  Future<void> _ensurePageRendered(int oneBasedPage) async {
    if (_pageCache.containsKey(oneBasedPage) ||
        _inFlightPages.contains(oneBasedPage)) {
      return;
    }
    _inFlightPages.add(oneBasedPage);
    try {
      final bytes = await _native.renderPdfPage(
        widget.book.filePath,
        oneBasedPage - 1,
        width: 1120,
      );
      if (!mounted || bytes == null) return;
      setState(() {
        _pageCache[oneBasedPage] = bytes;
        // Trim far pages to keep memory light on large textbooks
        if (_pageCache.length > 14) {
          final keys = _pageCache.keys.toList()
            ..sort((a, b) =>
                (b - _visiblePage).abs().compareTo((a - _visiblePage).abs()));
          for (final k in keys.take(_pageCache.length - 12)) {
            _pageCache.remove(k);
          }
        }
      });
    } finally {
      _inFlightPages.remove(oneBasedPage);
    }
  }

  @override
  void dispose() {
    _estimateTimer?.cancel();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _openBookNotes() {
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
                  await widget.viewModel.updateTextbookProgress(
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Textbook?'),
        content: Text('Delete "${widget.book.title}" from your library?'),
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
      await widget.viewModel.deleteTextbook(widget.book);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estPct = _totalPages <= 0
        ? 0
        : ((_estimatedHighestPage / _totalPages) * 100).round().clamp(0, 100);

    return Scaffold(
      backgroundColor: const Color(0xFFE5ECF5),
      appBar: AppBar(
        backgroundColor: SkillOraColors.surface,
        title: Text(
          widget.book.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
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
      ),
      body: Stack(
        children: [
          _initializing
              ? const SplashyContentLoader()
              : widget.book.isPdf
                  ? InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 72),
                        itemCount: _totalPages,
                        itemBuilder: (context, idx) {
                          final pageNum = idx + 1;
                          _ensurePageRendered(pageNum);
                          final bytes = _pageCache[pageNum];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: bytes != null
                                  ? Image.memory(
                                      bytes,
                                      fit: BoxFit.fitWidth,
                                      gaplessPlayback: true,
                                    )
                                  : AspectRatio(
                                      aspectRatio: 1 / 1.414,
                                      child: Center(
                                        child: Text(
                                          'Page $pageNum',
                                          style: const TextStyle(
                                            color: SkillOraColors.textTertiary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          );
                        },
                      ),
                    )
                  : SingleChildScrollView(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 72),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: SelectableText(
                          _textContent ?? '',
                          style: const TextStyle(fontSize: 15.5, height: 1.65),
                        ),
                      ),
                    ),
          if (!_initializing)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: SafeArea(
                top: false,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: SkillOraColors.textPrimary.withValues(alpha: 0.84),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      widget.book.isPdf
                          ? 'Page $_visiblePage / $_totalPages  •  ~$estPct% read'
                          : '~$estPct% read',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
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
}
