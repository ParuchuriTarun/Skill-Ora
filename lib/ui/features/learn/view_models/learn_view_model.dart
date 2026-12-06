import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../domain/models/course.dart';
import '../../../../domain/models/textbook.dart';

class LearnViewModel extends ChangeNotifier {
  LearnViewModel({required SkillOraRepository repository})
      : _repo = repository;

  final SkillOraRepository _repo;

  List<Course> _courses = [];
  List<Course> get courses => _courses;

  List<Textbook> _textbooks = [];
  List<Textbook> get textbooks => _textbooks;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isImporting = false;
  bool get isImporting => _isImporting;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int get totalVideos =>
      _courses.fold<int>(0, (acc, c) => acc + c.videos.length);

  int get completedVideos =>
      _courses.fold<int>(0, (acc, c) => acc + c.completedCount);

  double get overallCourseProgress =>
      totalVideos == 0 ? 0.0 : completedVideos / totalVideos;

  int get totalNotesCount => _courses.fold<int>(
        0,
        (acc, c) =>
            acc + c.videos.where((v) => v.notes.trim().isNotEmpty).length,
      );

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _courses = await _repo.getCourses();
      _textbooks = await _repo.getTextbooks();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Course?> addCourseFromPlaylist({
    required String playlistUrl,
    String? title,
    String category = 'Course',
    String goalName = '',
  }) async {
    _isImporting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await _repo.createCourseFromPlaylist(
        playlistUrl: playlistUrl,
        customTitle: title,
        category: category,
        goalName: goalName,
      );
      _courses = [created, ..._courses];
      return created;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  Future<Course?> addManualCourse({
    required String title,
    required String category,
    String goalName = '',
    required List<String> videoUrls,
  }) async {
    _isImporting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await _repo.createManualCourse(
        title: title,
        category: category,
        goalName: goalName,
        initialVideoUrls: videoUrls,
      );
      _courses = [created, ..._courses];
      return created;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  Future<bool> addVideoToCourse({
    required String courseId,
    required String youtubeUrl,
    String? customTitle,
  }) async {
    _isImporting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repo.addVideoToCourse(
        courseId: courseId,
        youtubeUrl: youtubeUrl,
        customTitle: customTitle,
      );
      _courses = await _repo.getCourses();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  Future<void> toggleVideoCompleted(CourseVideo video) async {
    final completedNow = !video.isCompleted;
    final updated = video.copyWith(
      isCompleted: completedNow,
      lastUpdatedMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _repo.updateCourseVideo(updated);
    if (completedNow) {
      await _repo.markActivityToday();
    }
    _replaceLocalVideo(updated);
  }

  Future<void> saveVideoSessionNotes({
    required CourseVideo video,
    required String notes,
    required int understandingRating,
    bool? markCompleted,
  }) async {
    final isDone = markCompleted ?? video.isCompleted;
    final updated = video.copyWith(
      notes: notes,
      understandingRating: understandingRating,
      isCompleted: isDone,
      lastUpdatedMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _repo.updateCourseVideo(updated);
    if (isDone) {
      await _repo.markActivityToday();
    }
    _replaceLocalVideo(updated);
  }

  Future<void> reorderVideos(
    String courseId,
    int oldIndex,
    int newIndex,
  ) async {
    final idx = _courses.indexWhere((c) => c.id == courseId);
    if (idx == -1) return;
    final list = [..._courses[idx].videos];
    if (newIndex > oldIndex) newIndex -= 1;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    final reindexed = <CourseVideo>[
      for (var i = 0; i < list.length; i++) list[i].copyWith(orderIndex: i),
    ];
    _courses[idx] = _courses[idx].copyWith(videos: reindexed);
    notifyListeners();
    await _repo.reorderCourseVideos(courseId, reindexed);
  }

  Future<void> deleteVideo(String videoId) async {
    await _repo.deleteCourseVideo(videoId);
    _courses = await _repo.getCourses();
    notifyListeners();
  }

  Future<void> deleteCourse(String courseId) async {
    await _repo.deleteCourse(courseId);
    _courses = _courses.where((c) => c.id != courseId).toList();
    notifyListeners();
  }

  void _replaceLocalVideo(CourseVideo updated) {
    _courses = _courses.map((course) {
      if (course.id != updated.courseId) return course;
      return course.copyWith(
        videos: course.videos
            .map((v) => v.id == updated.id ? updated : v)
            .toList(),
      );
    }).toList();
    notifyListeners();
  }

  // ── Textbooks ────────────────────────────────────────────────────────────

  Future<Textbook?> pickAndImportTextbook({
    required String title,
    required String subject,
  }) async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'epub', 'txt', 'md'],
    );
    if (picked == null) return null;
    final srcPath = picked.path;
    if (srcPath == null) return null;

    final appDocs = await getApplicationDocumentsDirectory();
    final booksDir = Directory(p.join(appDocs.path, 'textbooks'));
    if (!booksDir.existsSync()) {
      booksDir.createSync(recursive: true);
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final ext = p.extension(picked.name);
    final destPath = p.join(booksDir.path, 'book_$now$ext');
    await File(srcPath).copy(destPath);

    int totalPages = 1;
    if (ext.toLowerCase() == '.pdf') {
      final count = await _repo.native.getPdfPageCount(destPath);
      if (count > 0) totalPages = count;
    }

    final book = Textbook(
      id: 'book_$now',
      title: title.trim().isEmpty
          ? p.basenameWithoutExtension(picked.name)
          : title.trim(),
      subject: subject.trim().isEmpty ? 'General' : subject.trim(),
      filePath: destPath,
      fileName: picked.name,
      totalPages: totalPages,
      currentPage: 1,
      addedAtMs: now,
    );

    await _repo.addTextbook(book);
    _textbooks = [book, ..._textbooks];
    notifyListeners();
    return book;
  }

  Future<void> updateTextbookProgress(
    Textbook book, {
    int? currentPage,
    int? totalPages,
    String? notes,
  }) async {
    final updated = book.copyWith(
      currentPage: currentPage ?? book.currentPage,
      totalPages: totalPages ?? book.totalPages,
      notes: notes ?? book.notes,
    );
    await _repo.updateTextbook(updated);
    if (currentPage != null && currentPage != book.currentPage) {
      await _repo.markActivityToday();
    }
    _textbooks = _textbooks.map((b) => b.id == updated.id ? updated : b).toList();
    notifyListeners();
  }

  Future<void> deleteTextbook(Textbook book) async {
    await _repo.deleteTextbook(book.id);
    try {
      final f = File(book.filePath);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
    _textbooks = _textbooks.where((b) => b.id != book.id).toList();
    notifyListeners();
  }
}
