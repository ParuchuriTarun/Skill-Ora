import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../domain/models/focus_models.dart';

class FocusViewModel extends ChangeNotifier {
  FocusViewModel({required SkillOraRepository repository})
      : _repo = repository;

  final SkillOraRepository _repo;

  List<StudyTask> _tasks = [];
  List<StudyTask> get tasks => _tasks;

  List<FocusSessionRecord> _sessions = [];
  List<FocusSessionRecord> get sessions => _sessions;

  int _selectedMinutes = 25;
  int get selectedMinutes => _selectedMinutes;

  int _remainingSeconds = 25 * 60;
  int get remainingSeconds => _remainingSeconds;

  bool _isRunning = false;
  bool get isRunning => _isRunning;

  bool _blockAppsDuringFocus = true;
  bool get blockAppsDuringFocus => _blockAppsDuringFocus;

  String _activeTopic = 'Deep Study Session';
  String get activeTopic => _activeTopic;

  Timer? _timer;

  int get completedTasksToday => _tasks.where((t) => t.isDone).length;

  int get focusMinutesToday {
    final now = DateTime.now();
    final startOfDay =
        DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    return _sessions
        .where((s) => s.completedAtMs >= startOfDay)
        .fold<int>(0, (acc, s) => acc + s.minutes);
  }

  double get timerProgress {
    final total = _selectedMinutes * 60;
    if (total <= 0) return 0;
    return ((total - _remainingSeconds) / total).clamp(0.0, 1.0);
  }

  String get formattedTimer {
    final m = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> load() async {
    _tasks = await _repo.getTasks();
    _sessions = await _repo.getFocusSessions();
    notifyListeners();
  }

  void setPresetMinutes(int minutes) {
    if (_isRunning) return;
    _selectedMinutes = minutes.clamp(5, 180);
    _remainingSeconds = _selectedMinutes * 60;
    notifyListeners();
  }

  void setActiveTopic(String topic) {
    _activeTopic = topic.trim().isEmpty ? 'Deep Study Session' : topic.trim();
    notifyListeners();
  }

  void setBlockAppsDuringFocus(bool val) {
    _blockAppsDuringFocus = val;
    notifyListeners();
  }

  Future<void> startTimer({List<String> blockPackages = const []}) async {
    if (_isRunning) return;
    _isRunning = true;
    notifyListeners();

    if (_blockAppsDuringFocus) {
      final settings = await _repo.loadBlockerSettings();
      final until =
          DateTime.now().millisecondsSinceEpoch + (_remainingSeconds * 1000);
      await _repo.saveBlockerSettings(
        settings.copyWith(
          focusLockUntilMs: until,
          focusLockPackages: blockPackages,
        ),
      );
    }

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_remainingSeconds <= 1) {
        await _completeSession();
      } else {
        _remainingSeconds--;
        notifyListeners();
      }
    });
  }

  Future<void> pauseOrResetTimer({bool reset = false}) async {
    _timer?.cancel();
    _isRunning = false;
    if (reset) {
      _remainingSeconds = _selectedMinutes * 60;
    }

    final settings = await _repo.loadBlockerSettings();
    if (settings.focusLockUntilMs > 0) {
      await _repo.saveBlockerSettings(
        settings.copyWith(focusLockUntilMs: 0),
      );
    }
    notifyListeners();
  }

  Future<void> _completeSession() async {
    _timer?.cancel();
    _isRunning = false;
    _remainingSeconds = _selectedMinutes * 60;

    final record = FocusSessionRecord(
      id: 'focus_${DateTime.now().millisecondsSinceEpoch}',
      minutes: _selectedMinutes,
      courseTitle: _activeTopic,
      completedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _repo.recordFocusSession(record);
    _sessions = [record, ..._sessions];

    final settings = await _repo.loadBlockerSettings();
    await _repo.saveBlockerSettings(settings.copyWith(focusLockUntilMs: 0));
    notifyListeners();
  }

  // ── Tasks ────────────────────────────────────────────────────────────────

  Future<void> addTask({
    required String title,
    int priority = 1,
    String dueLabel = 'Today',
    String? courseId,
  }) async {
    final task = StudyTask(
      id: 'task_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      priority: priority,
      dueLabel: dueLabel,
      courseId: courseId,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _repo.upsertTask(task);
    _tasks = await _repo.getTasks();
    notifyListeners();
  }

  Future<void> toggleTask(StudyTask task) async {
    final completedNow = !task.isDone;
    await _repo.upsertTask(task.copyWith(isDone: completedNow));
    if (completedNow) {
      await _repo.markActivityToday();
    }
    _tasks = await _repo.getTasks();
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    await _repo.deleteTask(id);
    _tasks = _tasks.where((t) => t.id != id).toList();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
