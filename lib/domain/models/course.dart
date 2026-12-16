import 'dart:convert';

class VideoPdfAttachment {
  const VideoPdfAttachment({
    required this.id,
    required this.title,
    required this.filePath,
    this.pageCount = 1,
    required this.createdAtMs,
  });

  final String id;
  final String title;
  final String filePath;
  final int pageCount;
  final int createdAtMs;

  VideoPdfAttachment copyWith({
    String? id,
    String? title,
    String? filePath,
    int? pageCount,
    int? createdAtMs,
  }) {
    return VideoPdfAttachment(
      id: id ?? this.id,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      pageCount: pageCount ?? this.pageCount,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'filePath': filePath,
        'pageCount': pageCount,
        'createdAtMs': createdAtMs,
      };

  factory VideoPdfAttachment.fromMap(Map<String, dynamic> map) {
    return VideoPdfAttachment(
      id: (map['id'] as String?) ?? '',
      title: (map['title'] as String?) ?? 'Notes PDF',
      filePath: (map['filePath'] as String?) ?? '',
      pageCount: (map['pageCount'] as int?) ?? 1,
      createdAtMs: (map['createdAtMs'] as int?) ?? 0,
    );
  }
}

class Course {
  const Course({
    required this.id,
    required this.title,
    required this.category,
    this.goalName = '',
    this.playlistUrl,
    this.playlistId,
    required this.createdAtMs,
    this.videos = const [],
  });

  final String id;
  final String title;
  final String category;
  final String goalName;
  final String? playlistUrl;
  final String? playlistId;
  final int createdAtMs;
  final List<CourseVideo> videos;

  int get completedCount => videos.where((v) => v.isCompleted).length;

  double get progress =>
      videos.isEmpty ? 0.0 : completedCount / videos.length;

  double get averageUnderstanding {
    final rated = videos.where((v) => v.understandingRating > 0).toList();
    if (rated.isEmpty) return 0.0;
    final sum = rated.fold<int>(0, (acc, v) => acc + v.understandingRating);
    return sum / rated.length;
  }

  Course copyWith({
    String? id,
    String? title,
    String? category,
    String? goalName,
    String? playlistUrl,
    String? playlistId,
    int? createdAtMs,
    List<CourseVideo>? videos,
  }) {
    return Course(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      goalName: goalName ?? this.goalName,
      playlistUrl: playlistUrl ?? this.playlistUrl,
      playlistId: playlistId ?? this.playlistId,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      videos: videos ?? this.videos,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'goal_name': goalName,
        'playlist_url': playlistUrl,
        'playlist_id': playlistId,
        'created_at_ms': createdAtMs,
      };

  factory Course.fromMap(
    Map<String, dynamic> map, {
    List<CourseVideo> videos = const [],
  }) {
    return Course(
      id: map['id'] as String,
      title: map['title'] as String,
      category: (map['category'] as String?) ?? 'General',
      goalName: (map['goal_name'] as String?) ?? '',
      playlistUrl: map['playlist_url'] as String?,
      playlistId: map['playlist_id'] as String?,
      createdAtMs: (map['created_at_ms'] as int?) ?? 0,
      videos: videos,
    );
  }
}

class CourseVideo {
  const CourseVideo({
    required this.id,
    required this.courseId,
    required this.title,
    required this.youtubeUrl,
    required this.youtubeVideoId,
    required this.orderIndex,
    this.durationLabel = '',
    this.channelName = '',
    this.isCompleted = false,
    this.notes = '',
    this.understandingRating = 0,
    this.lastUpdatedMs = 0,
    this.watchedFraction = 0.0,
    this.lastPositionSec = 0,
    this.pdfAttachments = const [],
  });

  static const double completionWatchThreshold = 0.80;

  final String id;
  final String courseId;
  final String title;
  final String youtubeUrl;
  final String youtubeVideoId;
  final int orderIndex;
  final String durationLabel;
  final String channelName;
  final bool isCompleted;
  final String notes;
  final int understandingRating; // 0 = unrated, 1..5 = clarity level
  final int lastUpdatedMs;
  final double watchedFraction; // 0.0 .. 1.0 verified playback progress
  final int lastPositionSec;
  final List<VideoPdfAttachment> pdfAttachments;

  int get watchedPercent => (watchedFraction.clamp(0.0, 1.0) * 100).round();

  bool get hasWatchedEnough =>
      isCompleted || watchedFraction >= completionWatchThreshold;

  String get thumbnailUrl => youtubeVideoId.isEmpty
      ? ''
      : 'https://i.ytimg.com/vi/$youtubeVideoId/hqdefault.jpg';

  CourseVideo copyWith({
    String? id,
    String? courseId,
    String? title,
    String? youtubeUrl,
    String? youtubeVideoId,
    int? orderIndex,
    String? durationLabel,
    String? channelName,
    bool? isCompleted,
    String? notes,
    int? understandingRating,
    int? lastUpdatedMs,
    double? watchedFraction,
    int? lastPositionSec,
    List<VideoPdfAttachment>? pdfAttachments,
  }) {
    return CourseVideo(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      youtubeVideoId: youtubeVideoId ?? this.youtubeVideoId,
      orderIndex: orderIndex ?? this.orderIndex,
      durationLabel: durationLabel ?? this.durationLabel,
      channelName: channelName ?? this.channelName,
      isCompleted: isCompleted ?? this.isCompleted,
      notes: notes ?? this.notes,
      understandingRating: understandingRating ?? this.understandingRating,
      lastUpdatedMs: lastUpdatedMs ?? this.lastUpdatedMs,
      watchedFraction: watchedFraction ?? this.watchedFraction,
      lastPositionSec: lastPositionSec ?? this.lastPositionSec,
      pdfAttachments: pdfAttachments ?? this.pdfAttachments,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'course_id': courseId,
        'title': title,
        'youtube_url': youtubeUrl,
        'youtube_video_id': youtubeVideoId,
        'order_index': orderIndex,
        'duration_label': durationLabel,
        'channel_name': channelName,
        'is_completed': isCompleted ? 1 : 0,
        'notes': notes,
        'understanding_rating': understandingRating,
        'last_updated_ms': lastUpdatedMs,
        'watched_fraction': watchedFraction.clamp(0.0, 1.0),
        'last_position_sec': lastPositionSec,
        'pdf_attachments_json':
            jsonEncode(pdfAttachments.map((e) => e.toMap()).toList()),
      };

  factory CourseVideo.fromMap(Map<String, dynamic> map) {
    final rawPdfs = map['pdf_attachments_json'] as String?;
    var parsedPdfs = <VideoPdfAttachment>[];
    if (rawPdfs != null && rawPdfs.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPdfs) as List<dynamic>;
        parsedPdfs = decoded
            .whereType<Map<String, dynamic>>()
            .map(VideoPdfAttachment.fromMap)
            .where((a) => a.filePath.isNotEmpty)
            .toList(growable: false);
      } catch (_) {}
    }

    return CourseVideo(
      id: map['id'] as String,
      courseId: map['course_id'] as String,
      title: map['title'] as String,
      youtubeUrl: map['youtube_url'] as String,
      youtubeVideoId: (map['youtube_video_id'] as String?) ?? '',
      orderIndex: (map['order_index'] as int?) ?? 0,
      durationLabel: (map['duration_label'] as String?) ?? '',
      channelName: (map['channel_name'] as String?) ?? '',
      isCompleted: ((map['is_completed'] as int?) ?? 0) == 1,
      notes: (map['notes'] as String?) ?? '',
      understandingRating: (map['understanding_rating'] as int?) ?? 0,
      lastUpdatedMs: (map['last_updated_ms'] as int?) ?? 0,
      watchedFraction:
          ((map['watched_fraction'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      lastPositionSec: (map['last_position_sec'] as int?) ?? 0,
      pdfAttachments: parsedPdfs,
    );
  }
}
