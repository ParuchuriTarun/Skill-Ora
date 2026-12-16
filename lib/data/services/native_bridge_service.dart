import 'package:flutter/services.dart';
import '../../domain/models/focus_models.dart';

class NativePermissionsStatus {
  const NativePermissionsStatus({
    this.usageStats = false,
    this.accessibility = false,
    this.contacts = false,
    this.activityRecognition = false,
    this.exactAlarm = false,
    this.notifications = false,
  });

  final bool usageStats;
  final bool accessibility;
  final bool contacts;
  final bool activityRecognition;
  final bool exactAlarm;
  final bool notifications;

  factory NativePermissionsStatus.fromMap(Map<dynamic, dynamic> map) {
    return NativePermissionsStatus(
      usageStats: (map['usageStats'] as bool?) ?? false,
      accessibility: (map['accessibility'] as bool?) ?? false,
      contacts: (map['contacts'] as bool?) ?? false,
      activityRecognition: (map['activityRecognition'] as bool?) ?? false,
      exactAlarm: (map['exactAlarm'] as bool?) ?? false,
      notifications: (map['notifications'] as bool?) ?? false,
    );
  }
}

class ScreenTimeReport {
  const ScreenTimeReport({
    this.hasPermission = false,
    this.totalMinutes = 0,
    this.apps = const [],
    this.weeklyMinutes = const [],
    this.autoBlockedPackages = const [],
    this.blockedAttemptsToday = 0,
  });

  final bool hasPermission;
  final int totalMinutes;
  final List<AppUsageStat> apps;
  final List<DailyScreenPoint> weeklyMinutes;
  final List<String> autoBlockedPackages;
  final int blockedAttemptsToday;

  factory ScreenTimeReport.fromMap(Map<dynamic, dynamic> map) {
    final appsRaw = (map['apps'] as List<dynamic>?) ?? [];
    final weeklyRaw = (map['weeklyMinutes'] as List<dynamic>?) ?? [];
    final autoRaw = (map['autoBlockedPackages'] as List<dynamic>?) ?? [];

    return ScreenTimeReport(
      hasPermission: (map['hasPermission'] as bool?) ?? false,
      totalMinutes: (map['totalMinutes'] as num?)?.toInt() ?? 0,
      apps: appsRaw
          .whereType<Map<dynamic, dynamic>>()
          .map(AppUsageStat.fromMap)
          .toList(),
      weeklyMinutes: weeklyRaw
          .whereType<Map<dynamic, dynamic>>()
          .map(DailyScreenPoint.fromMap)
          .toList(),
      autoBlockedPackages: autoRaw.map((e) => e.toString()).toList(),
      blockedAttemptsToday: (map['blockedAttemptsToday'] as num?)?.toInt() ?? 0,
    );
  }
}

class StepSummaryReport {
  const StepSummaryReport({
    this.todaySteps = 0,
    this.hasSensor = false,
    this.hasPermission = false,
    this.isTracking = true,
    this.history = const [],
    this.history30 = const [],
  });

  final int todaySteps;
  final bool hasSensor;
  final bool hasPermission;
  final bool isTracking;
  final List<DailyStepPoint> history;
  final List<DailyStepPoint> history30;

  factory StepSummaryReport.fromMap(Map<dynamic, dynamic> map) {
    final histRaw = (map['history'] as List<dynamic>?) ?? [];
    final hist30Raw = (map['history30'] as List<dynamic>?) ?? [];
    final history7 = histRaw
        .whereType<Map<dynamic, dynamic>>()
        .map(DailyStepPoint.fromMap)
        .toList();
    final history30 = hist30Raw
        .whereType<Map<dynamic, dynamic>>()
        .map(DailyStepPoint.fromMap)
        .toList();
    return StepSummaryReport(
      todaySteps: (map['todaySteps'] as num?)?.toInt() ?? 0,
      hasSensor: (map['hasSensor'] as bool?) ?? false,
      hasPermission: (map['hasPermission'] as bool?) ?? false,
      isTracking: (map['isTracking'] as bool?) ?? true,
      history: history7,
      history30: history30.isNotEmpty ? history30 : history7,
    );
  }
}

class ContactsReport {
  const ContactsReport({
    this.hasPermission = false,
    this.contacts = const [],
  });

  final bool hasPermission;
  final List<ContactEntry> contacts;

  factory ContactsReport.fromMap(Map<dynamic, dynamic> map) {
    final list = (map['contacts'] as List<dynamic>?) ?? [];
    return ContactsReport(
      hasPermission: (map['hasPermission'] as bool?) ?? false,
      contacts: list
          .whereType<Map<dynamic, dynamic>>()
          .map(ContactEntry.fromMap)
          .toList(),
    );
  }
}

class NativeBridgeService {
  static const MethodChannel _channel = MethodChannel('com.skillora.skill_ora/native');
  static const EventChannel _updaterEvents = EventChannel('com.skillora.skill_ora/updater_progress');
  static const EventChannel _stepEvents = EventChannel('com.skillora.skill_ora/steps');

  Stream<Map<dynamic, dynamic>> get updateProgressStream =>
      _updaterEvents.receiveBroadcastStream().where((e) => e is Map).cast<Map<dynamic, dynamic>>();

  Stream<StepSummaryReport> get stepStream => _stepEvents
      .receiveBroadcastStream()
      .where((e) => e is Map)
      .map((e) => StepSummaryReport.fromMap(e as Map<dynamic, dynamic>));

  Future<Map<String, dynamic>> getAppVersionInfo() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('getAppVersionInfo');
      if (res == null) return {'versionName': '1.0.0', 'versionCode': 1};
      return {
        'versionName': res['versionName']?.toString() ?? '1.0.0',
        'versionCode': (res['versionCode'] as num?)?.toInt() ?? 1,
      };
    } on MissingPluginException {
      return {'versionName': '1.0.0', 'versionCode': 1};
    }
  }

  Future<bool> canInstallPackages() async {
    try {
      return (await _channel.invokeMethod<bool>('canInstallPackages')) ?? true;
    } on MissingPluginException {
      return true;
    }
  }

  Future<void> openInstallUnknownAppsSettings() async {
    try {
      await _channel.invokeMethod('openInstallUnknownAppsSettings');
    } on MissingPluginException {
      // Ignored when native plugin is unavailable.
    }
  }

  Future<void> downloadAndInstallUpdate(String apkUrl) async {
    await _channel.invokeMethod('downloadAndInstallUpdate', {'apkUrl': apkUrl});
  }

  Future<bool> installLocalApk(String path) async {
    try {
      return (await _channel.invokeMethod<bool>('installLocalApk', {'path': path})) ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<NativePermissionsStatus> checkPermissions() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('checkPermissions');
      if (res == null) return const NativePermissionsStatus();
      return NativePermissionsStatus.fromMap(res);
    } on MissingPluginException {
      return const NativePermissionsStatus();
    }
  }

  Future<void> requestRuntimePermissions() async {
    try {
      await _channel.invokeMethod('requestRuntimePermissions');
    } on MissingPluginException {
      // Ignore in test environment
    }
  }

  Future<void> openUsageStatsSettings() async {
    try {
      await _channel.invokeMethod('openUsageStatsSettings');
    } on MissingPluginException {
      // Ignored when native plugin is unavailable.
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } on MissingPluginException {
      // Ignored when native plugin is unavailable.
    }
  }

  Future<void> openAppDetailsSettings() async {
    try {
      await _channel.invokeMethod('openAppDetailsSettings');
    } on MissingPluginException {
      // Ignored when native plugin is unavailable.
    }
  }

  Future<void> openExactAlarmSettings() async {
    try {
      await _channel.invokeMethod('openExactAlarmSettings');
    } on MissingPluginException {
      // Ignored when native plugin is unavailable.
    }
  }

  Future<List<InstalledAppInfo>> getInstalledApps() async {
    try {
      final res = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');
      if (res == null) return [];
      return res
          .whereType<Map<dynamic, dynamic>>()
          .map(InstalledAppInfo.fromMap)
          .toList();
    } on MissingPluginException {
      return [];
    }
  }

  Future<ScreenTimeReport> getScreenTimeStats() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('getScreenTimeStats');
      if (res == null) return const ScreenTimeReport();
      return ScreenTimeReport.fromMap(res);
    } on MissingPluginException {
      return const ScreenTimeReport();
    }
  }

  Future<void> syncBlockerConfig({
    required List<String> manualBlockedPackages,
    required List<String> exemptPackages,
    required Map<String, int> timedBlocks,
    required List<BlockerScheduleRule> scheduledBlocks,
    required bool autoBlockEnabled,
    required bool autoBlockMostUsed,
    required int dailyLimitMinutes,
    required int continuousLimitMinutes,
    required int topMostUsedCount,
    required int focusLockUntilMs,
    required List<String> focusLockPackages,
  }) async {
    try {
      await _channel.invokeMethod('syncBlockerConfig', {
        'manualBlockedPackages': manualBlockedPackages,
        'exemptPackages': exemptPackages,
        'timedBlocks': timedBlocks,
        'scheduledBlocks': scheduledBlocks.map((e) => e.toJson()).toList(),
        'autoBlockEnabled': autoBlockEnabled,
        'autoBlockMostUsed': autoBlockMostUsed,
        'dailyLimitMinutes': dailyLimitMinutes,
        'continuousLimitMinutes': continuousLimitMinutes,
        'topMostUsedCount': topMostUsedCount,
        'focusLockUntilMs': focusLockUntilMs,
        'focusLockPackages': focusLockPackages,
      });
    } on MissingPluginException {
      // Ignored when native plugin is unavailable.
    }
  }

  Future<int> scheduleAlarm(StudyAlarm alarm) async {
    try {
      final res = await _channel.invokeMethod<int>('scheduleAlarm', {
        'id': alarm.id,
        'hour': alarm.hour,
        'minute': alarm.minute,
        'label': alarm.label,
        'daysOfWeek': alarm.daysOfWeek,
        'enabled': alarm.enabled,
      });
      return res ?? 0;
    } on MissingPluginException {
      return 0;
    }
  }

  Future<void> cancelAlarm(String id) async {
    try {
      await _channel.invokeMethod('cancelAlarm', {'id': id});
    } on MissingPluginException {
      // Ignored when native plugin is unavailable.
    }
  }

  Future<StepSummaryReport> getTodaySteps() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('getTodaySteps');
      if (res == null) return const StepSummaryReport();
      return StepSummaryReport.fromMap(res);
    } on MissingPluginException {
      return const StepSummaryReport();
    }
  }

  Future<StepSummaryReport> setStepTrackingEnabled(bool enabled) async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'setStepTrackingEnabled',
        {'enabled': enabled},
      );
      if (res == null) return StepSummaryReport(isTracking: enabled);
      return StepSummaryReport.fromMap(res);
    } on MissingPluginException {
      return StepSummaryReport(isTracking: enabled);
    }
  }

  Future<ContactsReport> getContacts() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('getContacts');
      if (res == null) return const ContactsReport();
      return ContactsReport.fromMap(res);
    } on MissingPluginException {
      return const ContactsReport();
    }
  }

  Future<int> getPdfPageCount(String path) async {
    try {
      final count = await _channel.invokeMethod<int>('getPdfPageCount', {'path': path});
      return count ?? 0;
    } on MissingPluginException {
      return 0;
    }
  }

  Future<Uint8List?> renderPdfPage(String path, int pageIndex, {int width = 1080}) async {
    try {
      return await _channel.invokeMethod<Uint8List>('renderPdfPage', {
        'path': path,
        'pageIndex': pageIndex,
        'width': width,
      });
    } on MissingPluginException {
      return null;
    }
  }

  Future<int> createPdfFromImages(List<String> imagePaths, String outputPath) async {
    try {
      final pages = await _channel.invokeMethod<int>('createPdfFromImages', {
        'imagePaths': imagePaths,
        'outputPath': outputPath,
      });
      return pages ?? 0;
    } on MissingPluginException {
      return 0;
    }
  }
}
