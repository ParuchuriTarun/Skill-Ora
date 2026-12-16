import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../domain/models/course.dart';
import '../../domain/models/customization.dart';
import '../../domain/models/focus_models.dart';
import '../../domain/models/textbook.dart';
import '../services/database_service.dart';
import '../services/native_bridge_service.dart';
import '../services/youtube_service.dart';

class UserProfile {
  const UserProfile({
    this.userId = '',
    this.friendCode = '',
    this.onboardingCompleted = false,
    this.countryIso = '',
    this.phoneNumber = '',
    this.age = 0,
    this.dailyPhoneWasteMinutes = 0,
    this.name = '',
    this.goal = '',
    this.goalCloseness = 25,
    this.goalProgresses = const {},
    this.hiddenOverviewGoals = const [],
    this.setupPermanentlyDone = false,
    this.unlockedBadges = const [],
    this.avatarConfig = const AvatarConfig(),
    this.splashyConfig = const SplashyConfig(),
    this.darkMode = false,
  });

  final String userId;
  final String friendCode;
  final bool onboardingCompleted;
  final String countryIso; // ISO 3166-1 alpha-2, e.g. 'IN'
  final String phoneNumber;
  final int age;
  final int dailyPhoneWasteMinutes;
  final String name;
  final String goal;
  final int goalCloseness; // 0..100
  final Map<String, int> goalProgresses;
  final List<String> hiddenOverviewGoals;
  final bool setupPermanentlyDone;
  final List<String> unlockedBadges;
  final AvatarConfig avatarConfig;
  final SplashyConfig splashyConfig;
  final bool darkMode;

  bool hasBadge(String badgeId) => unlockedBadges.contains(badgeId);

  UserProfile withBadgeUnlocked(String badgeId) {
    if (unlockedBadges.contains(badgeId)) return this;
    return copyWith(unlockedBadges: [...unlockedBadges, badgeId]);
  }

  List<String> get goals => goal
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList(growable: false);

  bool isGoalVisibleOnOverview(String goalTitle) {
    final target = goalTitle.trim().toLowerCase();
    return !hiddenOverviewGoals.any((h) => h.trim().toLowerCase() == target);
  }

  List<String> get overviewGoals => goals
      .where(isGoalVisibleOnOverview)
      .toList(growable: false);

  int progressForGoal(String goalTitle) {
    final direct = goalProgresses[goalTitle];
    if (direct != null) return direct.clamp(0, 100);
    final target = goalTitle.trim().toLowerCase();
    for (final entry in goalProgresses.entries) {
      if (entry.key.trim().toLowerCase() == target) {
        return entry.value.clamp(0, 100);
      }
    }
    return goalCloseness.clamp(0, 100);
  }

  int get averageGoalProgress {
    final items = goals;
    if (items.isEmpty) return goalCloseness.clamp(0, 100);
    final sum = items.fold<int>(0, (acc, g) => acc + progressForGoal(g));
    return (sum / items.length).round().clamp(0, 100);
  }

  UserProfile withGoalProgress(String goalTitle, int value) {
    final clamped = value.clamp(0, 100);
    final items = goals;
    final nextMap = <String, int>{};
    for (final item in items) {
      if (item.toLowerCase() == goalTitle.trim().toLowerCase()) {
        nextMap[item] = clamped;
      } else {
        nextMap[item] = progressForGoal(item);
      }
    }
    if (items.isEmpty) {
      nextMap[goalTitle] = clamped;
    }
    final avg = nextMap.isEmpty
        ? clamped
        : (nextMap.values.reduce((a, b) => a + b) / nextMap.length)
            .round()
            .clamp(0, 100);
    return copyWith(
      goalProgresses: Map.unmodifiable(nextMap),
      goalCloseness: avg,
    );
  }

  UserProfile withGoalsUpdated(
    List<String> nextGoals, {
    Map<String, int>? overrideProgresses,
  }) {
    final seen = <String>{};
    final cleaned = <String>[];
    for (final raw in nextGoals) {
      final t = raw.replaceAll(',', ' ').trim();
      if (t.isEmpty) continue;
      if (seen.add(t.toLowerCase())) cleaned.add(t);
    }
    final nextMap = <String, int>{};
    for (final g in cleaned) {
      final over = overrideProgresses?[g];
      nextMap[g] = (over ?? progressForGoal(g)).clamp(0, 100);
    }
    final avg = nextMap.isEmpty
        ? goalCloseness.clamp(0, 100)
        : (nextMap.values.reduce((a, b) => a + b) / nextMap.length)
            .round()
            .clamp(0, 100);
    final nextHidden = hiddenOverviewGoals
        .where((h) => cleaned.any((g) => g.toLowerCase() == h.toLowerCase()))
        .toList(growable: false);
    return copyWith(
      goal: cleaned.join(', '),
      goalProgresses: Map.unmodifiable(nextMap),
      goalCloseness: avg,
      hiddenOverviewGoals: nextHidden,
    );
  }

  UserProfile copyWith({
    String? userId,
    String? friendCode,
    bool? onboardingCompleted,
    String? countryIso,
    String? phoneNumber,
    int? age,
    int? dailyPhoneWasteMinutes,
    String? name,
    String? goal,
    int? goalCloseness,
    Map<String, int>? goalProgresses,
    List<String>? hiddenOverviewGoals,
    bool? setupPermanentlyDone,
    List<String>? unlockedBadges,
    AvatarConfig? avatarConfig,
    SplashyConfig? splashyConfig,
    bool? darkMode,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      friendCode: friendCode ?? this.friendCode,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      countryIso: countryIso ?? this.countryIso,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      age: age ?? this.age,
      dailyPhoneWasteMinutes:
          dailyPhoneWasteMinutes ?? this.dailyPhoneWasteMinutes,
      name: name ?? this.name,
      goal: goal ?? this.goal,
      goalCloseness: goalCloseness ?? this.goalCloseness,
      goalProgresses: goalProgresses ?? this.goalProgresses,
      hiddenOverviewGoals: hiddenOverviewGoals ?? this.hiddenOverviewGoals,
      setupPermanentlyDone:
          setupPermanentlyDone ?? this.setupPermanentlyDone,
      unlockedBadges: unlockedBadges == null
          ? this.unlockedBadges
          : List.unmodifiable({...this.unlockedBadges, ...unlockedBadges}),
      avatarConfig: avatarConfig ?? this.avatarConfig,
      splashyConfig: splashyConfig ?? this.splashyConfig,
      darkMode: darkMode ?? this.darkMode,
    );
  }
}

class StreakInfo {
  const StreakInfo({
    required this.currentDays,
    required this.bestDays,
    required this.activeToday,
    required this.last7Days,
  });

  static const empty = StreakInfo(
    currentDays: 0,
    bestDays: 0,
    activeToday: false,
    last7Days: [false, false, false, false, false, false, false],
  );

  final int currentDays;
  final int bestDays;
  final bool activeToday;
  final List<bool> last7Days;

  bool get isStarted => currentDays > 0;
}

class BlockerSettings {
  const BlockerSettings({
    this.manualBlockedPackages = const [],
    this.exemptPackages = const [],
    this.timedBlocks = const {},
    this.scheduledBlocks = const [],
    this.autoBlockEnabled = true,
    this.autoBlockMostUsed = true,
    this.dailyLimitMinutes = 150,
    this.continuousLimitMinutes = 60,
    this.topMostUsedCount = 2,
    this.focusLockUntilMs = 0,
    this.focusLockPackages = const [],
  });

  final List<String> manualBlockedPackages;
  final List<String> exemptPackages;
  final Map<String, int> timedBlocks; // packageName -> expiry epoch ms
  final List<BlockerScheduleRule> scheduledBlocks;
  final bool autoBlockEnabled;
  final bool autoBlockMostUsed;
  final int dailyLimitMinutes;
  final int continuousLimitMinutes;
  final int topMostUsedCount;
  final int focusLockUntilMs;
  final List<String> focusLockPackages;

  BlockerSettings copyWith({
    List<String>? manualBlockedPackages,
    List<String>? exemptPackages,
    Map<String, int>? timedBlocks,
    List<BlockerScheduleRule>? scheduledBlocks,
    bool? autoBlockEnabled,
    bool? autoBlockMostUsed,
    int? dailyLimitMinutes,
    int? continuousLimitMinutes,
    int? topMostUsedCount,
    int? focusLockUntilMs,
    List<String>? focusLockPackages,
  }) {
    return BlockerSettings(
      manualBlockedPackages: manualBlockedPackages ?? this.manualBlockedPackages,
      exemptPackages: exemptPackages ?? this.exemptPackages,
      timedBlocks: timedBlocks ?? this.timedBlocks,
      scheduledBlocks: scheduledBlocks ?? this.scheduledBlocks,
      autoBlockEnabled: autoBlockEnabled ?? this.autoBlockEnabled,
      autoBlockMostUsed: autoBlockMostUsed ?? this.autoBlockMostUsed,
      dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
      continuousLimitMinutes:
          continuousLimitMinutes ?? this.continuousLimitMinutes,
      topMostUsedCount: topMostUsedCount ?? this.topMostUsedCount,
      focusLockUntilMs: focusLockUntilMs ?? this.focusLockUntilMs,
      focusLockPackages: focusLockPackages ?? this.focusLockPackages,
    );
  }
}

class SkillOraRepository {
  SkillOraRepository({
    required DatabaseService databaseService,
    required NativeBridgeService nativeBridge,
    required YouTubeService youTubeService,
  })  : _dbService = databaseService,
        _native = nativeBridge,
        _yt = youTubeService;

  final DatabaseService _dbService;
  final NativeBridgeService _native;
  final YouTubeService _yt;

  NativeBridgeService get native => _native;
  YouTubeService get youtube => _yt;
  final ValueNotifier<int> activityRevision = ValueNotifier<int>(0);

  // ── Courses & Videos ─────────────────────────────────────────────────────

  Future<List<Course>> getCourses() async {
    final db = await _dbService.database;
    final courseRows = await db.query('courses', orderBy: 'created_at_ms DESC');
    final videoRows = await db.query('course_videos', orderBy: 'order_index ASC');

    final videosByCourse = <String, List<CourseVideo>>{};
    for (final row in videoRows) {
      final v = CourseVideo.fromMap(row);
      videosByCourse.putIfAbsent(v.courseId, () => []).add(v);
    }

    return courseRows
        .map((c) => Course.fromMap(c, videos: videosByCourse[c['id']] ?? const []))
        .toList();
  }

  Future<Course> createCourseFromPlaylist({
    required String playlistUrl,
    String? customTitle,
    String category = 'Course',
    String goalName = '',
  }) async {
    final parsed = await _yt.fetchPlaylist(playlistUrl);
    final now = DateTime.now().millisecondsSinceEpoch;
    final courseId = 'course_$now';
    final course = Course(
      id: courseId,
      title: (customTitle != null && customTitle.trim().isNotEmpty)
          ? customTitle.trim()
          : parsed.title,
      category: category.trim().isEmpty ? 'Course' : category.trim(),
      goalName: goalName.trim(),
      playlistUrl: playlistUrl.trim(),
      playlistId: parsed.playlistId,
      createdAtMs: now,
    );

    final videos = <CourseVideo>[];
    for (var i = 0; i < parsed.videos.length; i++) {
      final pv = parsed.videos[i];
      videos.add(
        CourseVideo(
          id: 'vid_${now}_$i',
          courseId: courseId,
          title: pv.title,
          youtubeUrl: pv.url,
          youtubeVideoId: pv.videoId,
          orderIndex: i,
          durationLabel: pv.durationLabel,
          channelName: pv.channelName,
        ),
      );
    }

    final db = await _dbService.database;
    await db.transaction((txn) async {
      await txn.insert('courses', course.toMap());
      for (final v in videos) {
        await txn.insert('course_videos', v.toMap());
      }
    });

    return course.copyWith(videos: videos);
  }

  Future<Course> createManualCourse({
    required String title,
    String category = 'Course',
    String goalName = '',
    List<String> initialVideoUrls = const [],
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final courseId = 'course_$now';
    final course = Course(
      id: courseId,
      title: title.trim(),
      category: category.trim().isEmpty ? 'Course' : category.trim(),
      goalName: goalName.trim(),
      createdAtMs: now,
    );

    final db = await _dbService.database;
    await db.insert('courses', course.toMap());

    final videos = <CourseVideo>[];
    for (var i = 0; i < initialVideoUrls.length; i++) {
      final rawUrl = initialVideoUrls[i].trim();
      if (rawUrl.isEmpty) continue;
      final parsed = await _yt.fetchSingleVideo(rawUrl);
      final video = CourseVideo(
        id: 'vid_${now}_$i',
        courseId: courseId,
        title: parsed.title,
        youtubeUrl: parsed.url,
        youtubeVideoId: parsed.videoId,
        orderIndex: videos.length,
        channelName: parsed.channelName,
      );
      await db.insert('course_videos', video.toMap());
      videos.add(video);
    }

    return course.copyWith(videos: videos);
  }

  Future<CourseVideo> addVideoToCourse({
    required String courseId,
    required String youtubeUrl,
    String? customTitle,
  }) async {
    final parsed = await _yt.fetchSingleVideo(youtubeUrl, fallbackTitle: customTitle);
    final db = await _dbService.database;
    final maxOrderRes = await db.rawQuery(
      'SELECT COALESCE(MAX(order_index), -1) AS max_idx FROM course_videos WHERE course_id = ?',
      [courseId],
    );
    final nextIdx = ((maxOrderRes.first['max_idx'] as int?) ?? -1) + 1;
    final now = DateTime.now().millisecondsSinceEpoch;
    final video = CourseVideo(
      id: 'vid_${now}_$nextIdx',
      courseId: courseId,
      title: (customTitle != null && customTitle.trim().isNotEmpty)
          ? customTitle.trim()
          : parsed.title,
      youtubeUrl: parsed.url,
      youtubeVideoId: parsed.videoId,
      orderIndex: nextIdx,
      channelName: parsed.channelName,
    );
    await db.insert('course_videos', video.toMap());
    return video;
  }

  Future<void> updateCourseVideo(CourseVideo video) async {
    final db = await _dbService.database;
    await db.update(
      'course_videos',
      video.toMap(),
      where: 'id = ?',
      whereArgs: [video.id],
    );
  }

  Future<void> reorderCourseVideos(String courseId, List<CourseVideo> ordered) async {
    final db = await _dbService.database;
    await db.transaction((txn) async {
      for (var i = 0; i < ordered.length; i++) {
        await txn.update(
          'course_videos',
          {'order_index': i},
          where: 'id = ? AND course_id = ?',
          whereArgs: [ordered[i].id, courseId],
        );
      }
    });
  }

  Future<void> deleteCourseVideo(String videoId) async {
    final db = await _dbService.database;
    await db.delete('course_videos', where: 'id = ?', whereArgs: [videoId]);
  }

  Future<void> deleteCourse(String courseId) async {
    final db = await _dbService.database;
    await db.delete('courses', where: 'id = ?', whereArgs: [courseId]);
  }

  // ── Textbooks ────────────────────────────────────────────────────────────

  Future<List<Textbook>> getTextbooks() async {
    final db = await _dbService.database;
    final rows = await db.query('textbooks', orderBy: 'added_at_ms DESC');
    return rows.map(Textbook.fromMap).toList();
  }

  Future<void> addTextbook(Textbook book) async {
    final db = await _dbService.database;
    await db.insert(
      'textbooks',
      book.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateTextbook(Textbook book) async {
    final db = await _dbService.database;
    await db.update(
      'textbooks',
      book.toMap(),
      where: 'id = ?',
      whereArgs: [book.id],
    );
  }

  Future<void> deleteTextbook(String id) async {
    final db = await _dbService.database;
    await db.delete('textbooks', where: 'id = ?', whereArgs: [id]);
  }

  // ── Tasks & Focus Sessions ───────────────────────────────────────────────

  Future<List<StudyTask>> getTasks() async {
    final db = await _dbService.database;
    final rows = await db.query('study_tasks', orderBy: 'is_done ASC, priority DESC, created_at_ms DESC');
    return rows.map(StudyTask.fromMap).toList();
  }

  Future<void> upsertTask(StudyTask task) async {
    final db = await _dbService.database;
    await db.insert('study_tasks', task.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteTask(String id) async {
    final db = await _dbService.database;
    await db.delete('study_tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<FocusSessionRecord>> getFocusSessions() async {
    final db = await _dbService.database;
    final rows = await db.query('focus_sessions', orderBy: 'completed_at_ms DESC', limit: 50);
    return rows.map(FocusSessionRecord.fromMap).toList();
  }

  Future<void> recordFocusSession(FocusSessionRecord session) async {
    final db = await _dbService.database;
    await db.insert('focus_sessions', session.toMap());
  }

  // ── Alarms ───────────────────────────────────────────────────────────────

  Future<List<StudyAlarm>> getAlarms() async {
    final db = await _dbService.database;
    final rows = await db.query('study_alarms', orderBy: 'hour ASC, minute ASC');
    return rows.map(StudyAlarm.fromMap).toList();
  }

  Future<void> saveAlarm(StudyAlarm alarm) async {
    final db = await _dbService.database;
    await db.insert('study_alarms', alarm.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    await _native.scheduleAlarm(alarm);
  }

  Future<void> deleteAlarm(String id) async {
    final db = await _dbService.database;
    await db.delete('study_alarms', where: 'id = ?', whereArgs: [id]);
    await _native.cancelAlarm(id);
  }

  // ── Blocker & Health Preferences ─────────────────────────────────────────

  Future<BlockerSettings> loadBlockerSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final manual = prefs.getStringList('blocker_manual') ?? [];
    final exempt = prefs.getStringList('blocker_exempt') ?? [];
    final timedStr = prefs.getString('blocker_timed_json') ?? '{}';
    final schedStr = prefs.getString('blocker_sched_json') ?? '[]';

    final now = DateTime.now().millisecondsSinceEpoch;
    final timedRaw = jsonDecode(timedStr) as Map<String, dynamic>;
    final timed = <String, int>{};
    for (final entry in timedRaw.entries) {
      final expiry = (entry.value as num).toInt();
      if (expiry > now) timed[entry.key] = expiry;
    }

    final schedRaw = jsonDecode(schedStr) as List<dynamic>;
    final schedules = schedRaw
        .whereType<Map<String, dynamic>>()
        .map(BlockerScheduleRule.fromJson)
        .toList();

    return BlockerSettings(
      manualBlockedPackages: manual,
      exemptPackages: exempt,
      timedBlocks: timed,
      scheduledBlocks: schedules,
      autoBlockEnabled: prefs.getBool('blocker_auto_enabled') ?? true,
      autoBlockMostUsed: prefs.getBool('blocker_auto_most_used') ?? true,
      dailyLimitMinutes: prefs.getInt('blocker_daily_limit_min') ?? 150,
      continuousLimitMinutes: prefs.getInt('blocker_cont_limit_min') ?? 60,
      topMostUsedCount: prefs.getInt('blocker_top_count') ?? 2,
      focusLockUntilMs: prefs.getInt('blocker_focus_until') ?? 0,
      focusLockPackages: prefs.getStringList('blocker_focus_pkgs') ?? [],
    );
  }

  Future<void> saveBlockerSettings(BlockerSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('blocker_manual', settings.manualBlockedPackages);
    await prefs.setStringList('blocker_exempt', settings.exemptPackages);
    await prefs.setString('blocker_timed_json', jsonEncode(settings.timedBlocks));
    await prefs.setString(
      'blocker_sched_json',
      jsonEncode(settings.scheduledBlocks.map((e) => e.toJson()).toList()),
    );
    await prefs.setBool('blocker_auto_enabled', settings.autoBlockEnabled);
    await prefs.setBool('blocker_auto_most_used', settings.autoBlockMostUsed);
    await prefs.setInt('blocker_daily_limit_min', settings.dailyLimitMinutes);
    await prefs.setInt('blocker_cont_limit_min', settings.continuousLimitMinutes);
    await prefs.setInt('blocker_top_count', settings.topMostUsedCount);
    await prefs.setInt('blocker_focus_until', settings.focusLockUntilMs);
    await prefs.setStringList('blocker_focus_pkgs', settings.focusLockPackages);

    await _native.syncBlockerConfig(
      manualBlockedPackages: settings.manualBlockedPackages,
      exemptPackages: settings.exemptPackages,
      timedBlocks: settings.timedBlocks,
      scheduledBlocks: settings.scheduledBlocks,
      autoBlockEnabled: settings.autoBlockEnabled,
      autoBlockMostUsed: settings.autoBlockMostUsed,
      dailyLimitMinutes: settings.dailyLimitMinutes,
      continuousLimitMinutes: settings.continuousLimitMinutes,
      topMostUsedCount: settings.topMostUsedCount,
      focusLockUntilMs: settings.focusLockUntilMs,
      focusLockPackages: settings.focusLockPackages,
    );
  }

  Future<int> getStepGoal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('health_step_goal') ?? 8000;
  }

  Future<void> setStepGoal(int goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('health_step_goal', goal.clamp(1000, 50000));
  }

  Future<int> getWaterGlassesToday() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();
    if (prefs.getString('health_water_date') == today) {
      return prefs.getInt('health_water_count') ?? 0;
    }
    final hist = await getWaterHistoryMap();
    return hist[today] ?? 0;
  }

  Future<int> updateWaterGlassesToday(int count) async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();
    final clamped = count.clamp(0, 20);
    await prefs.setString('health_water_date', today);
    await prefs.setInt('health_water_count', clamped);
    final hist = await getWaterHistoryMap();
    hist[today] = clamped;
    await _saveDateIntMap(prefs, 'health_water_history_json', hist);
    return clamped;
  }

  Future<Map<String, int>> getWaterHistoryMap() async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decodeDateIntMap(
      prefs.getString('health_water_history_json'),
    );
    final today = _todayKey();
    if (prefs.getString('health_water_date') == today) {
      map[today] = prefs.getInt('health_water_count') ?? (map[today] ?? 0);
    }
    return map;
  }

  Future<void> recordTodaySavedMinutes(int minutes) async {
    if (minutes <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();
    final hist = _decodeDateIntMap(
      prefs.getString('skillora_saved_minutes_history_json'),
    );
    final prev = hist[today] ?? 0;
    if (minutes > prev) {
      hist[today] = minutes;
      await _saveDateIntMap(prefs, 'skillora_saved_minutes_history_json', hist);
    }
  }

  Future<Map<String, int>> getSavedMinutesHistoryMap() async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decodeDateIntMap(
      prefs.getString('skillora_saved_minutes_history_json'),
    );
    try {
      final db = await _dbService.database;
      final sessionRows = await db.query(
        'focus_sessions',
        columns: ['minutes', 'completed_at_ms'],
      );
      final focusByDay = <String, int>{};
      for (final row in sessionRows) {
        final min = (row['minutes'] as num?)?.toInt() ?? 0;
        final ms = (row['completed_at_ms'] as num?)?.toInt() ?? 0;
        if (min > 0 && ms > 0) {
          final key = _dateKey(DateTime.fromMillisecondsSinceEpoch(ms));
          focusByDay[key] = (focusByDay[key] ?? 0) + min;
        }
      }
      for (final entry in focusByDay.entries) {
        map[entry.key] = (map[entry.key] ?? 0) + entry.value;
      }
    } catch (_) {
      // Safe fallback in unit tests without SQLite plugin initialization.
    }
    return map;
  }

  Map<String, int> _decodeDateIntMap(String? raw) {
    final result = <String, int>{};
    if (raw == null || raw.isEmpty) return result;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final v = (entry.value as num?)?.toInt();
        if (v != null && v >= 0) result[entry.key] = v;
      }
    } catch (_) {}
    return result;
  }

  Future<void> _saveDateIntMap(
    SharedPreferences prefs,
    String key,
    Map<String, int> map,
  ) async {
    final sortedKeys = map.keys.toList()..sort();
    final trimmed = sortedKeys.length > 90
        ? sortedKeys.sublist(sortedKeys.length - 90)
        : sortedKeys;
    final compact = <String, int>{
      for (final k in trimmed) k: map[k]!,
    };
    await prefs.setString(key, jsonEncode(compact));
  }

  String _todayKey() => _dateKey(DateTime.now());

  String _dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<bool> hasCompletedVideoToday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('streak_last_video_date') == _todayKey();
  }

  Future<void> markVideoCompletedToday() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('streak_last_video_date', _todayKey());
    await markActivityToday();
  }

  Future<void> markActivityToday() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();
    final dates = (prefs.getStringList('streak_active_dates') ?? []).toSet();
    final changed = dates.add(today);
    if (changed) {
      final sorted = dates.toList()..sort();
      final trimmed =
          sorted.length > 400 ? sorted.sublist(sorted.length - 400) : sorted;
      await prefs.setStringList('streak_active_dates', trimmed);
    }
    final info = await loadStreakInfo();
    final storedBest = prefs.getInt('streak_best_days') ?? 0;
    if (info.currentDays > storedBest) {
      await prefs.setInt('streak_best_days', info.currentDays);
    }
    activityRevision.value++;
  }

  Future<StreakInfo> loadStreakInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final dates = (prefs.getStringList('streak_active_dates') ?? []).toSet();

    try {
      final db = await _dbService.database;
      final videoRows = await db.query(
        'course_videos',
        columns: ['last_updated_ms'],
        where: 'is_completed = 1 AND last_updated_ms > 0',
      );
      for (final row in videoRows) {
        final ms = (row['last_updated_ms'] as int?) ?? 0;
        if (ms > 0) {
          dates.add(_dateKey(DateTime.fromMillisecondsSinceEpoch(ms)));
        }
      }
    } catch (_) {
      // Safe fallback when database isn't available (e.g., isolated widget tests).
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final activeToday = dates.contains(_dateKey(today));
    final yesterday = today.subtract(const Duration(days: 1));
    final activeYesterday = dates.contains(_dateKey(yesterday));

    var streak = 0;
    if (activeToday || activeYesterday) {
      var cursor = activeToday ? today : yesterday;
      while (dates.contains(_dateKey(cursor))) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      }
    }

    final storedBest = prefs.getInt('streak_best_days') ?? 0;
    final best = math.max(storedBest, streak);
    final last7 = List<bool>.generate(7, (idx) {
      final d = today.subtract(Duration(days: 6 - idx));
      return dates.contains(_dateKey(d));
    });

    return StreakInfo(
      currentDays: streak,
      bestDays: best,
      activeToday: activeToday,
      last7Days: last7,
    );
  }

  Future<UserProfile> loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final rawProgress = prefs.getString('user_goal_progress_json');
    final progressMap = <String, int>{};
    if (rawProgress != null && rawProgress.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProgress) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final v = (entry.value as num?)?.toInt();
          if (v != null) progressMap[entry.key] = v.clamp(0, 100);
        }
      } catch (_) {}
    }

    AvatarConfig avatarConfig = const AvatarConfig();
    final rawAvatar = prefs.getString('user_avatar_config_json');
    if (rawAvatar != null && rawAvatar.isNotEmpty) {
      try {
        avatarConfig =
            AvatarConfig.fromMap(jsonDecode(rawAvatar) as Map<String, dynamic>);
      } catch (_) {}
    }

    SplashyConfig splashyConfig = const SplashyConfig();
    final rawSplashy = prefs.getString('user_splashy_config_json');
    if (rawSplashy != null && rawSplashy.isNotEmpty) {
      try {
        splashyConfig = SplashyConfig.fromMap(
          jsonDecode(rawSplashy) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    var userId = prefs.getString('user_id') ?? '';
    if (userId.isEmpty) {
      final rand = math.Random.secure().nextInt(0xFFFFFF);
      userId =
          'u_${DateTime.now().millisecondsSinceEpoch}_${rand.toRadixString(36)}';
      await prefs.setString('user_id', userId);
    }

    var friendCode = prefs.getString('user_friend_code') ?? '';
    if (friendCode.isEmpty) {
      const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      final rng = math.Random.secure();
      final suffix = List.generate(
        4,
        (_) => alphabet[rng.nextInt(alphabet.length)],
      ).join();
      friendCode = 'ORA-$suffix';
      await prefs.setString('user_friend_code', friendCode);
    }

    return UserProfile(
      userId: userId,
      friendCode: friendCode,
      onboardingCompleted: prefs.getBool('user_onboarding_done') ?? false,
      countryIso: prefs.getString('user_country_iso') ?? '',
      phoneNumber: prefs.getString('user_phone') ?? '',
      age: prefs.getInt('user_age') ?? 0,
      dailyPhoneWasteMinutes: prefs.getInt('user_daily_phone_waste_min') ?? 0,
      name: prefs.getString('user_name') ?? '',
      goal: prefs.getString('user_goal') ?? '',
      goalCloseness: prefs.getInt('user_goal_closeness') ?? 25,
      goalProgresses: Map.unmodifiable(progressMap),
      hiddenOverviewGoals:
          List.unmodifiable(prefs.getStringList('user_hidden_overview_goals') ?? const []),
      setupPermanentlyDone:
          prefs.getBool('user_setup_permanently_done') ?? false,
      unlockedBadges:
          List.unmodifiable(prefs.getStringList('user_unlocked_badges') ?? const []),
      avatarConfig: avatarConfig,
      splashyConfig: splashyConfig,
      darkMode: prefs.getBool('user_dark_mode') ?? false,
    );
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    if (profile.userId.isNotEmpty) {
      await prefs.setString('user_id', profile.userId);
    }
    if (profile.friendCode.isNotEmpty) {
      await prefs.setString('user_friend_code', profile.friendCode);
    }
    await prefs.setBool('user_onboarding_done', profile.onboardingCompleted);
    await prefs.setString('user_country_iso', profile.countryIso);
    await prefs.setString('user_phone', profile.phoneNumber);
    await prefs.setInt('user_age', profile.age);
    await prefs.setInt(
      'user_daily_phone_waste_min',
      profile.dailyPhoneWasteMinutes,
    );
    await prefs.setString('user_name', profile.name);
    await prefs.setString('user_goal', profile.goal);
    await prefs.setInt('user_goal_closeness', profile.goalCloseness.clamp(0, 100));
    await prefs.setString(
      'user_goal_progress_json',
      jsonEncode(profile.goalProgresses),
    );
    await prefs.setStringList(
      'user_hidden_overview_goals',
      profile.hiddenOverviewGoals,
    );
    await prefs.setBool(
      'user_setup_permanently_done',
      profile.setupPermanentlyDone,
    );
    final existingBadges =
        prefs.getStringList('user_unlocked_badges') ?? const <String>[];
    final mergedBadges = <String>{
      ...existingBadges,
      ...profile.unlockedBadges,
    }.toList(growable: false);
    await prefs.setStringList(
      'user_unlocked_badges',
      mergedBadges,
    );
    await prefs.setString(
      'user_avatar_config_json',
      jsonEncode(profile.avatarConfig.toMap()),
    );
    await prefs.setString(
      'user_splashy_config_json',
      jsonEncode(profile.splashyConfig.toMap()),
    );
    await prefs.setBool('user_dark_mode', profile.darkMode);
  }

  /// Exports local SQLite study data as a compact JSON map for Turso cloud backup.
  Future<Map<String, dynamic>> buildCloudBackupPayload() async {
    final courses = await getCourses();
    final textbooks = await getTextbooks();
    final tasks = await getTasks();
    final alarms = await getAlarms();
    final focus = await getFocusSessions();
    return {
      'courses': [
        for (final c in courses)
          {
            ...c.toMap(),
            'videos': [for (final v in c.videos) v.toMap()],
          },
      ],
      'textbooks': [for (final t in textbooks) t.toMap()],
      'tasks': [for (final t in tasks) t.toMap()],
      'alarms': [for (final a in alarms) a.toMap()],
      'focusSessions': [for (final f in focus) f.toMap()],
    };
  }
}
