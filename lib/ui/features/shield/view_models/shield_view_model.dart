import 'package:flutter/foundation.dart';
import '../../../../data/repositories/skill_ora_repository.dart';
import '../../../../data/services/native_bridge_service.dart';
import '../../../../domain/models/focus_models.dart';

class ShieldViewModel extends ChangeNotifier {
  ShieldViewModel({required SkillOraRepository repository})
      : _repo = repository;

  final SkillOraRepository _repo;

  NativePermissionsStatus _permissions = const NativePermissionsStatus();
  NativePermissionsStatus get permissions => _permissions;

  ScreenTimeReport _screenTime = const ScreenTimeReport();
  ScreenTimeReport get screenTime => _screenTime;

  List<InstalledAppInfo> _installedApps = [];
  List<InstalledAppInfo> get installedApps => _installedApps;

  BlockerSettings _settings = const BlockerSettings();
  BlockerSettings get settings => _settings;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _permissions = await _repo.native.checkPermissions();
      _settings = await _repo.loadBlockerSettings();
      // Ensure native prefs match Flutter persisted blocker settings
      await _repo.saveBlockerSettings(_settings);
      _screenTime = await _repo.native.getScreenTimeStats();
      if (_installedApps.isEmpty) {
        _installedApps = await _repo.native.getInstalledApps();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshScreenTime() async {
    _permissions = await _repo.native.checkPermissions();
    _screenTime = await _repo.native.getScreenTimeStats();
    if (_installedApps.isEmpty) {
      _installedApps = await _repo.native.getInstalledApps();
    }
    notifyListeners();
  }

  Future<void> refreshInstalledApps() async {
    _installedApps = await _repo.native.getInstalledApps();
    notifyListeners();
  }

  Future<void> openUsageStatsSettings() =>
      _repo.native.openUsageStatsSettings();

  Future<void> openAccessibilitySettings() =>
      _repo.native.openAccessibilitySettings();

  Future<void> openAppDetailsSettings() =>
      _repo.native.openAppDetailsSettings();

  bool isPackageManuallyBlocked(String pkg) =>
      _settings.manualBlockedPackages.contains(pkg);

  int? timedBlockRemainingMinutes(String pkg) {
    final expiry = _settings.timedBlocks[pkg];
    if (expiry == null) return null;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (expiry <= now) return null;
    return ((expiry - now) / 60000).ceil();
  }

  bool isPackageExempt(String pkg) => _settings.exemptPackages.contains(pkg);

  Future<void> toggleManualBlock(String packageName) async {
    final list = [..._settings.manualBlockedPackages];
    if (list.contains(packageName)) {
      list.remove(packageName);
    } else {
      list.add(packageName);
    }
    _settings = _settings.copyWith(manualBlockedPackages: list);
    await _repo.saveBlockerSettings(_settings);
    notifyListeners();
  }

  Future<void> setTimedBlock(String packageName, Duration duration) async {
    final nextTimed = Map<String, int>.from(_settings.timedBlocks);
    if (duration.inMinutes <= 0) {
      nextTimed.remove(packageName);
    } else {
      nextTimed[packageName] =
          DateTime.now().add(duration).millisecondsSinceEpoch;
    }
    _settings = _settings.copyWith(timedBlocks: nextTimed);
    await _repo.saveBlockerSettings(_settings);
    notifyListeners();
  }

  Future<void> clearTimedBlock(String packageName) async {
    final nextTimed = Map<String, int>.from(_settings.timedBlocks)
      ..remove(packageName);
    _settings = _settings.copyWith(timedBlocks: nextTimed);
    await _repo.saveBlockerSettings(_settings);
    notifyListeners();
  }

  Future<void> toggleExemptPackage(String packageName) async {
    final list = [..._settings.exemptPackages];
    if (list.contains(packageName)) {
      list.remove(packageName);
    } else {
      list.add(packageName);
    }
    _settings = _settings.copyWith(exemptPackages: list);
    await _repo.saveBlockerSettings(_settings);
    await refreshScreenTime();
  }

  Future<void> updateAutoAddictionConfig({
    bool? autoBlockEnabled,
    bool? autoBlockMostUsed,
    int? dailyLimitMinutes,
    int? continuousLimitMinutes,
    int? topMostUsedCount,
  }) async {
    _settings = _settings.copyWith(
      autoBlockEnabled: autoBlockEnabled,
      autoBlockMostUsed: autoBlockMostUsed,
      dailyLimitMinutes: dailyLimitMinutes,
      continuousLimitMinutes: continuousLimitMinutes,
      topMostUsedCount: topMostUsedCount,
    );
    await _repo.saveBlockerSettings(_settings);
    await refreshScreenTime();
  }

  Future<void> addScheduleRule(BlockerScheduleRule rule) async {
    final list = [rule, ..._settings.scheduledBlocks];
    _settings = _settings.copyWith(scheduledBlocks: list);
    await _repo.saveBlockerSettings(_settings);
    notifyListeners();
  }

  Future<void> toggleScheduleRule(String id) async {
    final list = _settings.scheduledBlocks
        .map((r) => r.id == id ? r.copyWith(enabled: !r.enabled) : r)
        .toList();
    _settings = _settings.copyWith(scheduledBlocks: list);
    await _repo.saveBlockerSettings(_settings);
    notifyListeners();
  }

  Future<void> deleteScheduleRule(String id) async {
    final list = _settings.scheduledBlocks.where((r) => r.id != id).toList();
    _settings = _settings.copyWith(scheduledBlocks: list);
    await _repo.saveBlockerSettings(_settings);
    notifyListeners();
  }

  Future<void> startQuickLockIn(int minutes) async {
    final topAddictive = _screenTime.apps
        .where((a) => !a.isSystemApp && !isPackageExempt(a.packageName))
        .take(5)
        .map((a) => a.packageName)
        .toList();
    final until = DateTime.now()
        .add(Duration(minutes: minutes))
        .millisecondsSinceEpoch;
    _settings = _settings.copyWith(
      focusLockUntilMs: until,
      focusLockPackages: topAddictive,
    );
    await _repo.saveBlockerSettings(_settings);
    notifyListeners();
  }

  Future<void> stopQuickLockIn() async {
    _settings = _settings.copyWith(focusLockUntilMs: 0);
    await _repo.saveBlockerSettings(_settings);
    notifyListeners();
  }
}
