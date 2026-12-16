import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'skill_ora.db');
    _db = await openDatabase(
      dbPath,
      version: 4,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE courses ADD COLUMN goal_name TEXT NOT NULL DEFAULT ''",
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            "ALTER TABLE course_videos ADD COLUMN pdf_attachments_json TEXT NOT NULL DEFAULT '[]'",
          );
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE course_videos ADD COLUMN watched_fraction REAL NOT NULL DEFAULT 0.0',
          );
          await db.execute(
            'ALTER TABLE course_videos ADD COLUMN last_position_sec INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE courses (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            goal_name TEXT NOT NULL DEFAULT '',
            playlist_url TEXT,
            playlist_id TEXT,
            created_at_ms INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE course_videos (
            id TEXT PRIMARY KEY,
            course_id TEXT NOT NULL,
            title TEXT NOT NULL,
            youtube_url TEXT NOT NULL,
            youtube_video_id TEXT NOT NULL,
            order_index INTEGER NOT NULL,
            duration_label TEXT DEFAULT '',
            channel_name TEXT DEFAULT '',
            is_completed INTEGER NOT NULL DEFAULT 0,
            notes TEXT DEFAULT '',
            understanding_rating INTEGER NOT NULL DEFAULT 0,
            last_updated_ms INTEGER NOT NULL DEFAULT 0,
            watched_fraction REAL NOT NULL DEFAULT 0.0,
            last_position_sec INTEGER NOT NULL DEFAULT 0,
            pdf_attachments_json TEXT NOT NULL DEFAULT '[]',
            FOREIGN KEY (course_id) REFERENCES courses (id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE textbooks (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            subject TEXT NOT NULL,
            file_path TEXT NOT NULL,
            file_name TEXT NOT NULL,
            total_pages INTEGER NOT NULL DEFAULT 1,
            current_page INTEGER NOT NULL DEFAULT 1,
            notes TEXT DEFAULT '',
            added_at_ms INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE study_tasks (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            course_id TEXT,
            priority INTEGER NOT NULL DEFAULT 1,
            is_done INTEGER NOT NULL DEFAULT 0,
            due_label TEXT NOT NULL DEFAULT 'Today',
            created_at_ms INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE study_alarms (
            id TEXT PRIMARY KEY,
            hour INTEGER NOT NULL,
            minute INTEGER NOT NULL,
            label TEXT NOT NULL,
            days_json TEXT NOT NULL,
            enabled INTEGER NOT NULL DEFAULT 1
          )
        ''');

        await db.execute('''
          CREATE TABLE focus_sessions (
            id TEXT PRIMARY KEY,
            minutes INTEGER NOT NULL,
            course_title TEXT NOT NULL,
            completed_at_ms INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }
}
