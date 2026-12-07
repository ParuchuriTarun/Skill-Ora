import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/models/customization.dart';
import '../../domain/models/friend.dart';
import '../repositories/skill_ora_repository.dart';

enum FriendRequestStatus {
  sent,
  accepted,
  alreadyFriends,
  alreadyRequested,
  notFound,
  notConfigured,
}

class FriendRequestResult {
  const FriendRequestResult({
    required this.status,
    this.targetName = '',
  });

  final FriendRequestStatus status;
  final String targetName;
}

class _TursoStatement {
  const _TursoStatement(this.sql, [this.args = const []]);

  final String sql;
  final List<Object?> args;
}

/// Free-tier Turso (libSQL) cloud sync & social friends service using `/v2/pipeline`.
class TursoService {
  TursoService({
    String? databaseUrl,
    String? authToken,
    http.Client? client,
  })  : _databaseUrl = _normalizeHttpUrl(
          databaseUrl ?? const String.fromEnvironment('TURSO_DATABASE_URL'),
        ),
        _authToken = (authToken ??
                const String.fromEnvironment('TURSO_AUTH_TOKEN'))
            .trim(),
        _client = client ?? http.Client();

  final String _databaseUrl;
  final String _authToken;
  final http.Client _client;
  bool _schemaReady = false;

  bool get isConfigured => _databaseUrl.isNotEmpty && _authToken.isNotEmpty;

  String get endpointUrl => '$_databaseUrl/v2/pipeline';

  static String _normalizeHttpUrl(String raw) {
    var u = raw.trim();
    if (u.isEmpty) return '';
    if (u.startsWith('libsql://')) {
      u = 'https://${u.substring('libsql://'.length)}';
    } else if (u.startsWith('turso://')) {
      u = 'https://${u.substring('turso://'.length)}';
    }
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  static Map<String, dynamic> _encodeArg(Object? value) {
    if (value == null) return const {'type': 'null'};
    if (value is bool) {
      return {'type': 'integer', 'value': value ? '1' : '0'};
    }
    if (value is int) {
      return {'type': 'integer', 'value': value.toString()};
    }
    if (value is double) {
      return {'type': 'float', 'value': value};
    }
    return {'type': 'text', 'value': value.toString()};
  }

  static dynamic _decodeCell(dynamic cell) {
    if (cell is! Map<String, dynamic>) return null;
    final type = cell['type']?.toString() ?? 'null';
    final val = cell['value'];
    if (type == 'null' || val == null) return null;
    if (type == 'integer') {
      if (val is int) return val;
      return int.tryParse(val.toString()) ?? 0;
    }
    if (type == 'float') {
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString()) ?? 0.0;
    }
    return val.toString();
  }

  Future<List<List<Map<String, dynamic>>>> _pipeline(
    List<_TursoStatement> statements,
  ) async {
    if (!isConfigured) {
      throw StateError('Turso database is not configured.');
    }

    final payload = {
      'requests': [
        for (final s in statements)
          {
            'type': 'execute',
            'stmt': {
              'sql': s.sql,
              if (s.args.isNotEmpty)
                'args': [for (final a in s.args) _encodeArg(a)],
            },
          },
        const {'type': 'close'},
      ],
    };

    final res = await _client
        .post(
          Uri.parse(endpointUrl),
          headers: {
            'Authorization': 'Bearer $_authToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 12));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Turso request failed (HTTP ${res.statusCode}).');
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final results = (decoded['results'] as List?) ?? const [];
    final tables = <List<Map<String, dynamic>>>[];

    for (var i = 0; i < statements.length && i < results.length; i++) {
      final item = results[i];
      if (item is! Map<String, dynamic>) {
        tables.add(const []);
        continue;
      }
      if (item['type'] == 'error') {
        final msg = (item['error'] as Map?)?['message']?.toString() ??
            'Unknown Turso SQL error';
        throw Exception(msg);
      }
      final resp = item['response'] as Map<String, dynamic>?;
      final result = resp?['result'] as Map<String, dynamic>?;
      final cols = ((result?['cols'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map((c) => c['name']?.toString() ?? '')
          .toList();
      final rows = (result?['rows'] as List?) ?? const [];
      final mappedRows = <Map<String, dynamic>>[];

      for (final r in rows) {
        if (r is! List) continue;
        final rowMap = <String, dynamic>{};
        for (var cIdx = 0; cIdx < cols.length && cIdx < r.length; cIdx++) {
          rowMap[cols[cIdx]] = _decodeCell(r[cIdx]);
        }
        mappedRows.add(rowMap);
      }
      tables.add(mappedRows);
    }

    return tables;
  }

  Future<List<Map<String, dynamic>>> query(
    String sql, [
    List<Object?> args = const [],
  ]) async {
    final results = await _pipeline([_TursoStatement(sql, args)]);
    return results.isEmpty ? const [] : results.first;
  }

  Future<void> ensureSchema() async {
    if (_schemaReady || !isConfigured) return;
    await _pipeline(const [
      _TursoStatement('''
        CREATE TABLE IF NOT EXISTS users (
          user_id TEXT PRIMARY KEY,
          friend_code TEXT NOT NULL UNIQUE,
          phone_key TEXT NOT NULL DEFAULT '',
          name TEXT NOT NULL DEFAULT '',
          country_iso TEXT NOT NULL DEFAULT '',
          goals_json TEXT NOT NULL DEFAULT '[]',
          goal_progresses_json TEXT NOT NULL DEFAULT '{}',
          goal_closeness INTEGER NOT NULL DEFAULT 0,
          streak_days INTEGER NOT NULL DEFAULT 0,
          best_streak_days INTEGER NOT NULL DEFAULT 0,
          courses_count INTEGER NOT NULL DEFAULT 0,
          textbooks_count INTEGER NOT NULL DEFAULT 0,
          today_steps INTEGER NOT NULL DEFAULT 0,
          avatar_json TEXT NOT NULL DEFAULT '{}',
          splashy_json TEXT NOT NULL DEFAULT '{}',
          unlocked_badges_json TEXT NOT NULL DEFAULT '[]',
          updated_at_ms INTEGER NOT NULL DEFAULT 0
        )
      '''),
      _TursoStatement(
        'CREATE INDEX IF NOT EXISTS idx_users_phone_key ON users (phone_key)',
      ),
      _TursoStatement('''
        CREATE TABLE IF NOT EXISTS friendships (
          id TEXT PRIMARY KEY,
          requester_id TEXT NOT NULL,
          addressee_id TEXT NOT NULL,
          status TEXT NOT NULL,
          created_at_ms INTEGER NOT NULL,
          updated_at_ms INTEGER NOT NULL
        )
      '''),
      _TursoStatement(
        'CREATE INDEX IF NOT EXISTS idx_friendships_users ON friendships (requester_id, addressee_id)',
      ),
      _TursoStatement('''
        CREATE TABLE IF NOT EXISTS user_backups (
          user_id TEXT PRIMARY KEY,
          payload_json TEXT NOT NULL,
          updated_at_ms INTEGER NOT NULL
        )
      '''),
    ]);
    _schemaReady = true;
  }

  static String canonicalPairId(String a, String b) {
    return a.compareTo(b) <= 0 ? '${a}__$b' : '${b}__$a';
  }

  static String normalizePhoneKey(String rawPhone) {
    return rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
  }

  Future<void> syncUserState({
    required UserProfile profile,
    required StreakInfo streak,
    required int coursesCount,
    required int textbooksCount,
    required int todaySteps,
    Map<String, dynamic>? backupPayload,
  }) async {
    if (!isConfigured || profile.userId.isEmpty) return;
    await ensureSchema();

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final phoneKey = normalizePhoneKey(profile.phoneNumber);
    final statements = <_TursoStatement>[
      _TursoStatement(
        '''
        INSERT INTO users (
          user_id, friend_code, phone_key, name, country_iso,
          goals_json, goal_progresses_json, goal_closeness,
          streak_days, best_streak_days, courses_count, textbooks_count,
          today_steps, avatar_json, splashy_json, unlocked_badges_json, updated_at_ms
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(user_id) DO UPDATE SET
          friend_code = excluded.friend_code,
          phone_key = excluded.phone_key,
          name = excluded.name,
          country_iso = excluded.country_iso,
          goals_json = excluded.goals_json,
          goal_progresses_json = excluded.goal_progresses_json,
          goal_closeness = excluded.goal_closeness,
          streak_days = excluded.streak_days,
          best_streak_days = excluded.best_streak_days,
          courses_count = excluded.courses_count,
          textbooks_count = excluded.textbooks_count,
          today_steps = excluded.today_steps,
          avatar_json = excluded.avatar_json,
          splashy_json = excluded.splashy_json,
          unlocked_badges_json = excluded.unlocked_badges_json,
          updated_at_ms = excluded.updated_at_ms
        ''',
        [
          profile.userId,
          profile.friendCode.toUpperCase(),
          phoneKey,
          profile.name.isEmpty ? 'Skill Ora Learner' : profile.name,
          profile.countryIso,
          jsonEncode(profile.goals),
          jsonEncode(profile.goalProgresses),
          profile.averageGoalProgress,
          streak.currentDays,
          streak.bestDays,
          coursesCount,
          textbooksCount,
          todaySteps,
          jsonEncode(profile.avatarConfig.toMap()),
          jsonEncode(profile.splashyConfig.toMap()),
          jsonEncode(profile.unlockedBadges),
          nowMs,
        ],
      ),
      if (backupPayload != null)
        _TursoStatement(
          '''
          INSERT INTO user_backups (user_id, payload_json, updated_at_ms)
          VALUES (?, ?, ?)
          ON CONFLICT(user_id) DO UPDATE SET
            payload_json = excluded.payload_json,
            updated_at_ms = excluded.updated_at_ms
          ''',
          [profile.userId, jsonEncode(backupPayload), nowMs],
        ),
    ];

    await _pipeline(statements);
  }

  Future<FriendsOverview> loadFriendsOverview(String myUserId) async {
    if (!isConfigured || myUserId.isEmpty) return FriendsOverview.empty;
    await ensureSchema();

    final rows = await query(
      '''
      SELECT
        f.requester_id,
        f.addressee_id,
        f.status,
        u.user_id,
        u.friend_code,
        u.name,
        u.country_iso,
        u.goals_json,
        u.goal_closeness,
        u.streak_days,
        u.best_streak_days,
        u.courses_count,
        u.textbooks_count,
        u.today_steps,
        u.avatar_json,
        u.splashy_json,
        u.updated_at_ms
      FROM friendships f
      JOIN users u
        ON u.user_id = CASE
          WHEN f.requester_id = ? THEN f.addressee_id
          ELSE f.requester_id
        END
      WHERE f.requester_id = ? OR f.addressee_id = ?
      ORDER BY u.streak_days DESC, u.goal_closeness DESC
      ''',
      [myUserId, myUserId, myUserId],
    );

    final friends = <SkillOraFriend>[];
    final incoming = <SkillOraFriend>[];
    final outgoing = <SkillOraFriend>[];

    for (final r in rows) {
      final rawStatus = r['status']?.toString() ?? 'pending';
      final requesterId = r['requester_id']?.toString() ?? '';
      final FriendStatus status;
      if (rawStatus == 'accepted') {
        status = FriendStatus.accepted;
      } else if (requesterId == myUserId) {
        status = FriendStatus.pendingOutgoing;
      } else {
        status = FriendStatus.pendingIncoming;
      }

      final friend = _friendFromRow(r, status);
      switch (status) {
        case FriendStatus.accepted:
          friends.add(friend);
          break;
        case FriendStatus.pendingIncoming:
          incoming.add(friend);
          break;
        case FriendStatus.pendingOutgoing:
          outgoing.add(friend);
          break;
      }
    }

    return FriendsOverview(
      friends: friends,
      incomingRequests: incoming,
      outgoingRequests: outgoing,
    );
  }

  Future<FriendRequestResult> sendFriendRequest({
    required UserProfile me,
    required String queryText,
  }) async {
    if (!isConfigured || me.userId.isEmpty) {
      return const FriendRequestResult(status: FriendRequestStatus.notConfigured);
    }
    await ensureSchema();

    final trimmed = queryText.trim();
    if (trimmed.isEmpty) {
      return const FriendRequestResult(status: FriendRequestStatus.notFound);
    }

    final upperCode = trimmed.toUpperCase();
    final digits = normalizePhoneKey(trimmed);

    final matches = await query(
      '''
      SELECT user_id, name
      FROM users
      WHERE user_id != ?
        AND (UPPER(friend_code) = ? OR (? != '' AND phone_key = ?))
      LIMIT 1
      ''',
      [me.userId, upperCode, digits, digits],
    );

    if (matches.isEmpty) {
      return const FriendRequestResult(status: FriendRequestStatus.notFound);
    }

    final targetId = matches.first['user_id']?.toString() ?? '';
    final targetName = matches.first['name']?.toString() ?? 'Friend';
    if (targetId.isEmpty) {
      return const FriendRequestResult(status: FriendRequestStatus.notFound);
    }

    final pairId = canonicalPairId(me.userId, targetId);
    final existing = await query(
      'SELECT requester_id, status FROM friendships WHERE id = ? LIMIT 1',
      [pairId],
    );

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (existing.isNotEmpty) {
      final st = existing.first['status']?.toString() ?? '';
      final reqId = existing.first['requester_id']?.toString() ?? '';
      if (st == 'accepted') {
        return FriendRequestResult(
          status: FriendRequestStatus.alreadyFriends,
          targetName: targetName,
        );
      }
      if (reqId == me.userId) {
        return FriendRequestResult(
          status: FriendRequestStatus.alreadyRequested,
          targetName: targetName,
        );
      }
      // Target already sent a pending request -> accept cleanly!
      await query(
        "UPDATE friendships SET status = 'accepted', updated_at_ms = ? WHERE id = ?",
        [nowMs, pairId],
      );
      return FriendRequestResult(
        status: FriendRequestStatus.accepted,
        targetName: targetName,
      );
    }

    await query(
      '''
      INSERT INTO friendships (id, requester_id, addressee_id, status, created_at_ms, updated_at_ms)
      VALUES (?, ?, ?, 'pending', ?, ?)
      ''',
      [pairId, me.userId, targetId, nowMs, nowMs],
    );

    return FriendRequestResult(
      status: FriendRequestStatus.sent,
      targetName: targetName,
    );
  }

  Future<void> respondToFriendRequest({
    required String myUserId,
    required String otherUserId,
    required bool accept,
  }) async {
    if (!isConfigured || myUserId.isEmpty || otherUserId.isEmpty) return;
    await ensureSchema();
    final pairId = canonicalPairId(myUserId, otherUserId);
    if (accept) {
      await query(
        "UPDATE friendships SET status = 'accepted', updated_at_ms = ? WHERE id = ?",
        [DateTime.now().millisecondsSinceEpoch, pairId],
      );
    } else {
      await query('DELETE FROM friendships WHERE id = ?', [pairId]);
    }
  }

  Future<void> removeFriend({
    required String myUserId,
    required String otherUserId,
  }) async {
    if (!isConfigured || myUserId.isEmpty || otherUserId.isEmpty) return;
    await ensureSchema();
    final pairId = canonicalPairId(myUserId, otherUserId);
    await query('DELETE FROM friendships WHERE id = ?', [pairId]);
  }

  Future<Map<String, dynamic>?> fetchUserBackup(String userId) async {
    if (!isConfigured || userId.isEmpty) return null;
    await ensureSchema();
    final rows = await query(
      'SELECT payload_json FROM user_backups WHERE user_id = ? LIMIT 1',
      [userId],
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['payload_json']?.toString();
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static SkillOraFriend _friendFromRow(
    Map<String, dynamic> r,
    FriendStatus status,
  ) {
    List<String> goals = const [];
    try {
      final raw = r['goals_json']?.toString() ?? '[]';
      goals = (jsonDecode(raw) as List).map((e) => e.toString()).toList();
    } catch (_) {}

    AvatarConfig avatar = const AvatarConfig();
    try {
      final raw = r['avatar_json']?.toString() ?? '{}';
      avatar = AvatarConfig.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {}

    SplashyConfig splashy = const SplashyConfig();
    try {
      final raw = r['splashy_json']?.toString() ?? '{}';
      splashy = SplashyConfig.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {}

    return SkillOraFriend(
      userId: r['user_id']?.toString() ?? '',
      friendCode: r['friend_code']?.toString() ?? '',
      name: r['name']?.toString() ?? 'Skill Ora Learner',
      countryIso: r['country_iso']?.toString() ?? '',
      goals: goals,
      goalCloseness: (r['goal_closeness'] as num?)?.toInt() ?? 0,
      streakDays: (r['streak_days'] as num?)?.toInt() ?? 0,
      bestStreakDays: (r['best_streak_days'] as num?)?.toInt() ?? 0,
      coursesCount: (r['courses_count'] as num?)?.toInt() ?? 0,
      textbooksCount: (r['textbooks_count'] as num?)?.toInt() ?? 0,
      todaySteps: (r['today_steps'] as num?)?.toInt() ?? 0,
      avatarConfig: avatar,
      splashyConfig: splashy,
      friendshipStatus: status,
      updatedAtMs: (r['updated_at_ms'] as num?)?.toInt() ?? 0,
    );
  }
}
