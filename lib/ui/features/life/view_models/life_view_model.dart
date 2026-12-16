import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../data/services/native_bridge_service.dart';
import '../../../../domain/models/focus_models.dart';

class LifeViewModel extends ChangeNotifier {
  LifeViewModel({required SkillOraRepository repository}) : _repo = repository;

  final SkillOraRepository _repo;
  StreamSubscription<StepSummaryReport>? _stepSub;

  StepSummaryReport _steps = const StepSummaryReport();
  StepSummaryReport get steps => _steps;

  int _stepGoal = 8000;
  int get stepGoal => _stepGoal;

  int _waterGlasses = 0;
  int get waterGlasses => _waterGlasses;

  List<StudyAlarm> _alarms = [];
  List<StudyAlarm> get alarms => _alarms;

  ContactsReport _contacts = const ContactsReport();
  ContactsReport get contacts => _contacts;

  StreakInfo _streakInfo = StreakInfo.empty;
  StreakInfo get streakInfo => _streakInfo;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool get isStepTrackingActive => _steps.isTracking && _steps.hasPermission;

  double get stepProgress =>
      _stepGoal <= 0 ? 0.0 : (_steps.todaySteps / _stepGoal).clamp(0.0, 1.0);

  double get estimatedDistanceKm => (_steps.todaySteps * 0.00076);
  int get estimatedCalories => (_steps.todaySteps * 0.04).round();

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _stepGoal = await _repo.getStepGoal();
      _waterGlasses = await _repo.getWaterGlassesToday();
      _steps = await _repo.native.getTodaySteps();
      _alarms = await _repo.getAlarms();
      _contacts = await _repo.native.getContacts();
      _streakInfo = await _repo.loadStreakInfo();
      _ensureStepStream();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _ensureStepStream() {
    _stepSub ??= _repo.native.stepStream.listen(
      (report) {
        _steps = report;
        notifyListeners();
      },
      onError: (_) {
        // Ignore platform stream errors in tests or unsupported platforms.
      },
    );
  }

  Future<void> requestPermissionsAndReload() async {
    await _repo.native.requestRuntimePermissions();
    await load();
  }

  Future<void> toggleStepTracking() async {
    if (!_steps.hasPermission) {
      await _repo.native.requestRuntimePermissions();
      _steps = await _repo.native.setStepTrackingEnabled(true);
      notifyListeners();
      return;
    }
    _steps = await _repo.native.setStepTrackingEnabled(!_steps.isTracking);
    notifyListeners();
  }

  Future<void> refreshSteps() async {
    _steps = await _repo.native.getTodaySteps();
    notifyListeners();
  }

  Future<Map<String, int>> getWaterHistoryMap() => _repo.getWaterHistoryMap();

  Future<Map<String, int>> getSavedMinutesHistoryMap({
    int dailyBaselineWasteMin = 0,
    int todayBlockedAttempts = 0,
    int todayScreenMinutes = 0,
  }) async {
    if (todayBlockedAttempts > 0 ||
        (dailyBaselineWasteMin > 0 && todayScreenMinutes > 0)) {
      final baselineSave = dailyBaselineWasteMin > 0
          ? (dailyBaselineWasteMin - todayScreenMinutes)
              .clamp(0, dailyBaselineWasteMin)
          : 0;
      final blockedSave = (todayBlockedAttempts * 15).clamp(0, 360);
      final todayExtra = baselineSave > blockedSave ? baselineSave : blockedSave;
      await _repo.recordTodaySavedMinutes(todayExtra);
    }
    return _repo.getSavedMinutesHistoryMap();
  }

  Future<void> updateStepGoal(int goal) async {
    await _repo.setStepGoal(goal);
    _stepGoal = goal;
    notifyListeners();
  }

  Future<void> changeWater(int delta) async {
    _waterGlasses = await _repo.updateWaterGlassesToday(_waterGlasses + delta);
    notifyListeners();
  }

  // ── Alarms ───────────────────────────────────────────────────────────────

  Future<void> saveAlarm(StudyAlarm alarm) async {
    await _repo.saveAlarm(alarm);
    _alarms = await _repo.getAlarms();
    notifyListeners();
  }

  Future<void> toggleAlarm(StudyAlarm alarm) async {
    await saveAlarm(alarm.copyWith(enabled: !alarm.enabled));
  }

  Future<void> deleteAlarm(String id) async {
    await _repo.deleteAlarm(id);
    _alarms = _alarms.where((a) => a.id != id).toList();
    notifyListeners();
  }

  Future<void> openExactAlarmSettings() =>
      _repo.native.openExactAlarmSettings();

  Future<void> reloadContacts() async {
    _contacts = await _repo.native.getContacts();
    notifyListeners();
  }

  @override
  void dispose() {
    _stepSub?.cancel();
    super.dispose();
  }
}
