import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../data/services/native_bridge_service.dart';
import '../../../../domain/models/textbook.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/clay_widgets.dart';
import '../../../core/widgets/progress_ring.dart';
import '../../../core/widgets/splashy_loading_screen.dart';
import '../view_models/learn_view_model.dart';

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
  late int _currentPage;
  late int _totalPages;
  Uint8List? _pageBytes;
  String? _textContent;
  bool _loading = true;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    _currentPage =
        widget.book.currentPage.clamp(1, widget.book.totalPages.clamp(1, 10000));
    _totalPages = widget.book.totalPages.clamp(1, 10000);
    _notesCtrl = TextEditingController(text: widget.book.notes);
    _initReader();
  }

  Future<void> _initReader() async {
    if (widget.book.isPdf) {
      final count = await _native.getPdfPageCount(widget.book.filePath);
      if (count > 0 && count != _totalPages) {
        _totalPages = count;
        await widget.viewModel.updateTextbookProgress(
          widget.book,
          totalPages: count,
          currentPage: _currentPage.clamp(1, count),
        );
      }
      await _loadPdfPage(_currentPage);
    } else {
      try {
        final content = await File(widget.book.filePath).readAsString();
        setState(() {
          _textContent = content;
          _loading = false;
        });
      } catch (e) {
        setState(() {
          _textContent = 'Preview not supported for this file format ($e).';
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadPdfPage(int oneBasedPage) async {
    setState(() => _loading = true);
    final safePage = oneBasedPage.clamp(1, _totalPages);
    final bytes = await _native.renderPdfPage(
      widget.book.filePath,
      safePage - 1,
      width: 1200,
    );
    if (!mounted) return;
    setState(() {
      _currentPage = safePage;
      _pageBytes = bytes;
      _loading = false;
    });
    await widget.viewModel.updateTextbookProgress(
      widget.book,
      currentPage: safePage,
      totalPages: _totalPages,
    );
  }

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    final progress = _totalPages <= 0 ? 0.0 : _currentPage / _totalPages;
    return Scaffold(
      appBar: AppBar(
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
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      widget.book.isPdf
                          ? 'Page $_currentPage of $_totalPages'
                          : widget.book.fileName,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: SkillOraColors.textSecondary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: SkillOraColors.secondary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressBar(
                  value: progress,
                  color: SkillOraColors.secondary,
                  height: 5,
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const SplashyContentLoader()
                : widget.book.isPdf
                    ? (_pageBytes == null
                        ? const Center(
                            child: Text('Unable to render PDF page.'))
                        : InteractiveViewer(
                            minScale: 1.0,
                            maxScale: 4.0,
                            child: Center(
                              child: Container(
                                margin: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: SkillOraColors.border,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Image.memory(
                                  _pageBytes!,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: SelectableText(
                          _textContent ?? '',
                          style: const TextStyle(fontSize: 15.5, height: 1.65),
                        ),
                      ),
          ),
          if (widget.book.isPdf && _totalPages > 1)
            SafeArea(
              top: false,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: const BoxDecoration(
                  color: SkillOraColors.surface,
                  border: Border(
                    top: BorderSide(color: SkillOraColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: _currentPage > 1
                          ? () => _loadPdfPage(_currentPage - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Slider(
                        value: _currentPage.toDouble(),
                        min: 1,
                        max: _totalPages.toDouble(),
                        divisions: (_totalPages - 1).clamp(1, 500),
                        onChanged: (v) =>
                            setState(() => _currentPage = v.round()),
                        onChangeEnd: (v) => _loadPdfPage(v.round()),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: _currentPage < _totalPages
                          ? () => _loadPdfPage(_currentPage + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
