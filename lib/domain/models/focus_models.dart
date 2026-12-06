import 'dart:convert';

class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    this.courseId,
    this.priority = 1,
    this.isDone = false,
    this.dueLabel = 'Today',
    required this.createdAtMs,
  });

  final String id;
  final String title;
  final String? courseId;
  final int priority; // 0 = low, 1 = normal, 2 = high
  final bool isDone;
  final String dueLabel;
  final int createdAtMs;

  StudyTask copyWith({
    String? id,
    String? title,
    String? courseId,
    int? priority,
    bool? isDone,
    String? dueLabel,
    int? createdAtMs,
  }) {
    return StudyTask(
      id: id ?? this.id,
      title: title ?? this.title,
      courseId: courseId ?? this.courseId,
      priority: priority ?? this.priority,
      isDone: isDone ?? this.isDone,
      dueLabel: dueLabel ?? this.dueLabel,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'course_id': courseId,
        'priority': priority,
        'is_done': isDone ? 1 : 0,
        'due_label': dueLabel,
        'created_at_ms': createdAtMs,
      };

  factory StudyTask.fromMap(Map<String, dynamic> map) {
    return StudyTask(
      id: map['id'] as String,
      title: map['title'] as String,
      courseId: map['course_id'] as String?,
      priority: (map['priority'] as int?) ?? 1,
      isDone: ((map['is_done'] as int?) ?? 0) == 1,
      dueLabel: (map['due_label'] as String?) ?? 'Today',
      createdAtMs: (map['created_at_ms'] as int?) ?? 0,
    );
  }
}

class StudyAlarm {
  const StudyAlarm({
    required this.id,
    required this.hour,
    required this.minute,
    required this.label,
    this.daysOfWeek = const [],
    this.enabled = true,
  });

  final String id;
  final int hour;
  final int minute;
  final String label;
  final List<int> daysOfWeek; // 1=Mon .. 7=Sun; empty = one-shot
  final bool enabled;

  String get formattedTime {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final mStr = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h12:$mStr $period';
  }

  String get repeatSummary {
    if (daysOfWeek.isEmpty) return 'Once';
    if (daysOfWeek.length == 7) return 'Every day';
    const names = {1: 'Mon', 2: 'Tue', 3: 'Wed', 4: 'Thu', 5: 'Fri', 6: 'Sat', 7: 'Sun'};
    final sorted = [...daysOfWeek]..sort();
    if (sorted.join(',') == '1,2,3,4,5') return 'Weekdays';
    if (sorted.join(',') == '6,7') return 'Weekends';
    return sorted.map((d) => names[d] ?? '').join(', ');
  }

  StudyAlarm copyWith({
    String? id,
    int? hour,
    int? minute,
    String? label,
    List<int>? daysOfWeek,
    bool? enabled,
  }) {
    return StudyAlarm(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'hour': hour,
        'minute': minute,
        'label': label,
        'days_json': jsonEncode(daysOfWeek),
        'enabled': enabled ? 1 : 0,
      };

  factory StudyAlarm.fromMap(Map<String, dynamic> map) {
    final daysRaw = jsonDecode((map['days_json'] as String?) ?? '[]') as List<dynamic>;
    return StudyAlarm(
      id: map['id'] as String,
      hour: (map['hour'] as int?) ?? 7,
      minute: (map['minute'] as int?) ?? 0,
      label: (map['label'] as String?) ?? 'Study Alarm',
      daysOfWeek: daysRaw.map((e) => (e as num).toInt()).toList(),
      enabled: ((map['enabled'] as int?) ?? 1) == 1,
    );
  }
}

class BlockerScheduleRule {
  const BlockerScheduleRule({
    required this.id,
    required this.label,
    required this.packages,
    required this.startMinutes,
    required this.endMinutes,
    required this.daysOfWeek,
    this.enabled = true,
  });

  final String id;
  final String label;
  final List<String> packages;
  final int startMinutes;
  final int endMinutes;
  final List<int> daysOfWeek;
  final bool enabled;

  String get windowLabel => '${_fmt(startMinutes)} – ${_fmt(endMinutes)}';

  static String _fmt(int totalMin) {
    final h = (totalMin ~/ 60) % 24;
    final m = totalMin % 60;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    final period = h >= 12 ? 'PM' : 'AM';
    return '$h12:${m.toString().padLeft(2, '0')} $period';
  }

  BlockerScheduleRule copyWith({
    String? id,
    String? label,
    List<String>? packages,
    int? startMinutes,
    int? endMinutes,
    List<int>? daysOfWeek,
    bool? enabled,
  }) {
    return BlockerScheduleRule(
      id: id ?? this.id,
      label: label ?? this.label,
      packages: packages ?? this.packages,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'packages': packages,
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'daysOfWeek': daysOfWeek,
        'enabled': enabled,
      };

  factory BlockerScheduleRule.fromJson(Map<String, dynamic> json) {
    return BlockerScheduleRule(
      id: json['id'] as String,
      label: (json['label'] as String?) ?? 'Focus Block',
      packages: ((json['packages'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList(),
      startMinutes: (json['startMinutes'] as num?)?.toInt() ?? 540,
      endMinutes: (json['endMinutes'] as num?)?.toInt() ?? 1020,
      daysOfWeek: ((json['daysOfWeek'] as List<dynamic>?) ?? [])
          .map((e) => (e as num).toInt())
          .toList(),
      enabled: (json['enabled'] as bool?) ?? true,
    );
  }
}

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageName,
    required this.appName,
    required this.isSystemApp,
  });

  final String packageName;
  final String appName;
  final bool isSystemApp;

  factory InstalledAppInfo.fromMap(Map<dynamic, dynamic> map) {
    return InstalledAppInfo(
      packageName: map['packageName']?.toString() ?? '',
      appName: map['appName']?.toString() ?? '',
      isSystemApp: (map['isSystemApp'] as bool?) ?? false,
    );
  }
}

class AppUsageStat {
  const AppUsageStat({
    required this.packageName,
    required this.appName,
    required this.totalMinutes,
    required this.totalSeconds,
    required this.longestContinuousMinutes,
    required this.launchCount,
    required this.isSystemApp,
    required this.isAutoBlocked,
    required this.autoBlockReason,
  });

  final String packageName;
  final String appName;
  final int totalMinutes;
  final int totalSeconds;
  final int longestContinuousMinutes;
  final int launchCount;
  final bool isSystemApp;
  final bool isAutoBlocked;
  final String autoBlockReason;

  factory AppUsageStat.fromMap(Map<dynamic, dynamic> map) {
    return AppUsageStat(
      packageName: map['packageName']?.toString() ?? '',
      appName: map['appName']?.toString() ?? '',
      totalMinutes: (map['totalMinutes'] as num?)?.toInt() ?? 0,
      totalSeconds: (map['totalSeconds'] as num?)?.toInt() ?? 0,
      longestContinuousMinutes:
          (map['longestContinuousMinutes'] as num?)?.toInt() ?? 0,
      launchCount: (map['launchCount'] as num?)?.toInt() ?? 0,
      isSystemApp: (map['isSystemApp'] as bool?) ?? false,
      isAutoBlocked: (map['isAutoBlocked'] as bool?) ?? false,
      autoBlockReason: map['autoBlockReason']?.toString() ?? '',
    );
  }
}

class ContactEntry {
  const ContactEntry({
    required this.id,
    required this.name,
    required this.phone,
    required this.starred,
  });

  final String id;
  final String name;
  final String phone;
  final bool starred;

  factory ContactEntry.fromMap(Map<dynamic, dynamic> map) {
    return ContactEntry(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      starred: (map['starred'] as bool?) ?? false,
    );
  }
}

class DailyStepPoint {
  const DailyStepPoint({
    required this.date,
    required this.dayLabel,
    required this.steps,
  });

  final String date;
  final String dayLabel;
  final int steps;

  factory DailyStepPoint.fromMap(Map<dynamic, dynamic> map) {
    return DailyStepPoint(
      date: map['date']?.toString() ?? '',
      dayLabel: map['dayLabel']?.toString() ?? '',
      steps: (map['steps'] as num?)?.toInt() ?? 0,
    );
  }
}

class DailyScreenPoint {
  const DailyScreenPoint({
    required this.date,
    required this.dayLabel,
    required this.minutes,
  });

  final String date;
  final String dayLabel;
  final int minutes;

  factory DailyScreenPoint.fromMap(Map<dynamic, dynamic> map) {
    return DailyScreenPoint(
      date: map['date']?.toString() ?? '',
      dayLabel: map['dayLabel']?.toString() ?? '',
      minutes: (map['minutes'] as num?)?.toInt() ?? 0,
    );
  }
}

class FocusSessionRecord {
  const FocusSessionRecord({
    required this.id,
    required this.minutes,
    this.courseTitle = 'Deep Work',
    required this.completedAtMs,
  });

  final String id;
  final int minutes;
  final String courseTitle;
  final int completedAtMs;

  Map<String, dynamic> toMap() => {
        'id': id,
        'minutes': minutes,
        'course_title': courseTitle,
        'completed_at_ms': completedAtMs,
      };

  factory FocusSessionRecord.fromMap(Map<String, dynamic> map) {
    return FocusSessionRecord(
      id: map['id'] as String,
      minutes: (map['minutes'] as int?) ?? 25,
      courseTitle: (map['course_title'] as String?) ?? 'Deep Work',
      completedAtMs: (map['completed_at_ms'] as int?) ?? 0,
    );
  }
}
