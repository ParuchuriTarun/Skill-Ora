import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class ParsedYouTubeVideo {
  const ParsedYouTubeVideo({
    required this.videoId,
    required this.title,
    required this.url,
    this.durationLabel = '',
    this.channelName = '',
  });

  final String videoId;
  final String title;
  final String url;
  final String durationLabel;
  final String channelName;
}

class ParsedYouTubePlaylist {
  const ParsedYouTubePlaylist({
    required this.playlistId,
    required this.title,
    required this.videos,
  });

  final String playlistId;
  final String title;
  final List<ParsedYouTubeVideo> videos;
}

class YouTubeService {
  YouTubeService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, ({Uri uri, DateTime fetchedAt})> _streamCache = {};
  final Map<String, Future<Uri?>> _inFlightStreams = {};

  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Mobile Safari/537.36',
    'Accept-Language': 'en-US,en;q=0.9',
  };

  /// Extracts a YouTube playlist ID from a URL or raw playlist ID string.
  static String? extractPlaylistId(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('list')) {
      final list = uri.queryParameters['list']?.trim();
      if (list != null && list.isNotEmpty) return list;
    }

    final match = RegExp(r'[?&]list=([a-zA-Z0-9_-]+)').firstMatch(trimmed);
    if (match != null) return match.group(1);

    if (RegExp(r'^(PL|UU|FL|OLAK5uy_|RD)[a-zA-Z0-9_-]{8,}$').hasMatch(trimmed)) {
      return trimmed;
    }
    return null;
  }

  /// Extracts a single YouTube video ID from watch, youtu.be, shorts, live, or embed URLs.
  static String? extractVideoId(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    if (RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(trimmed)) {
      return trimmed;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }

    if (host.contains('youtube.com') || host.contains('youtube-nocookie.com')) {
      if (uri.queryParameters.containsKey('v')) {
        return uri.queryParameters['v'];
      }
      if (uri.pathSegments.length >= 2) {
        final first = uri.pathSegments[0];
        if (first == 'shorts' || first == 'embed' || first == 'live' || first == 'v') {
          return uri.pathSegments[1];
        }
      }
    }
    return null;
  }

  /// Fetches metadata for a single YouTube video via oEmbed (no API key required).
  Future<ParsedYouTubeVideo> fetchSingleVideo(String urlOrId, {String? fallbackTitle}) async {
    final videoId = extractVideoId(urlOrId);
    if (videoId == null || videoId.isEmpty) {
      throw const FormatException('Could not recognize a valid YouTube video URL.');
    }

    final canonicalUrl = 'https://www.youtube.com/watch?v=$videoId';
    try {
      final oembedUri = Uri.parse(
        'https://www.youtube.com/oembed?url=${Uri.encodeComponent(canonicalUrl)}&format=json',
      );
      final res = await _client.get(oembedUri, headers: _headers).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final title = (data['title'] as String?)?.trim();
        final author = (data['author_name'] as String?)?.trim() ?? '';
        return ParsedYouTubeVideo(
          videoId: videoId,
          title: (title != null && title.isNotEmpty)
              ? title
              : (fallbackTitle ?? 'YouTube Video ($videoId)'),
          url: canonicalUrl,
          channelName: author,
        );
      }
    } catch (_) {
      // Fallback below when offline or oEmbed unavailable
    }

    return ParsedYouTubeVideo(
      videoId: videoId,
      title: (fallbackTitle != null && fallbackTitle.trim().isNotEmpty)
          ? fallbackTitle.trim()
          : 'Video ($videoId)',
      url: canonicalUrl,
    );
  }

  /// Resolves a direct playable muxed MP4 / HLS stream URL via [YoutubeExplode],
  /// caching results and racing multiple reliable clients in parallel so videos
  /// load quickly without waiting on sequential timeouts.
  Future<Uri?> resolveDirectVideoStreamUrl(String videoId) async {
    if (videoId.isEmpty) return null;

    final cached = _streamCache[videoId];
    if (cached != null && _isCachedStreamValid(cached)) {
      return cached.uri;
    }
    _streamCache.remove(videoId);

    final existing = _inFlightStreams[videoId];
    if (existing != null) return existing;

    final future = _resolveStreamParallel(videoId).then((uri) {
      if (uri != null) {
        _streamCache[videoId] = (uri: uri, fetchedAt: DateTime.now());
      }
      _inFlightStreams.remove(videoId);
      return uri;
    }, onError: (_) {
      _inFlightStreams.remove(videoId);
      return null;
    });

    _inFlightStreams[videoId] = future;
    return future;
  }

  /// Warms the stream URL cache silently in the background.
  void prefetchVideoStream(String videoId) {
    if (videoId.isEmpty) return;
    final cached = _streamCache[videoId];
    if (cached != null && _isCachedStreamValid(cached)) return;
    unawaited(resolveDirectVideoStreamUrl(videoId));
  }

  bool _isCachedStreamValid(({Uri uri, DateTime fetchedAt}) cached) {
    if (DateTime.now().difference(cached.fetchedAt) >
        const Duration(minutes: 40)) {
      return false;
    }
    final expStr = cached.uri.queryParameters['expire'];
    if (expStr != null) {
      final expSec = int.tryParse(expStr);
      if (expSec != null) {
        final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        if (expSec - nowSec < 120) return false;
      }
    }
    return true;
  }

  Future<Uri?> _resolveStreamParallel(String videoId) async {
    final yt = YoutubeExplode();
    final completer = Completer<Uri?>();
    final clientGroups = <List<YoutubeApiClient>>[
      [YoutubeApiClient.androidSdkless],
      [YoutubeApiClient.androidVr],
      [YoutubeApiClient.ios],
      [YoutubeApiClient.safari],
    ];

    var remaining = clientGroups.length;
    for (final clients in clientGroups) {
      () async {
        try {
          final manifest = await yt.videos.streamsClient
              .getManifest(
                videoId,
                ytClients: clients,
                requireWatchPage: false,
              )
              .timeout(const Duration(seconds: 4));
          Uri? resolved;
          if (manifest.muxed.isNotEmpty) {
            resolved = manifest.muxed.bestQuality.url;
          } else if (manifest.hls.isNotEmpty) {
            resolved = manifest.hls.first.url;
          }
          if (resolved != null &&
              await _verifyReachableStream(resolved) &&
              !completer.isCompleted) {
            completer.complete(resolved);
          }
        } catch (_) {
          // Ignore single-client failure; WebView player handles fallback quickly.
        } finally {
          remaining--;
          if (remaining == 0) {
            if (!completer.isCompleted) completer.complete(null);
            yt.close();
          }
        }
      }();
    }

    return completer.future;
  }

  Future<bool> _verifyReachableStream(Uri uri) async {
    try {
      final res = await _client
          .head(uri, headers: _headers)
          .timeout(const Duration(seconds: 3));
      return res.statusCode == 200 || res.statusCode == 206;
    } catch (_) {
      return false;
    }
  }

  /// Checks whether a YouTube video permits third-party `/embed/` playback.
  /// Many university/lecture channels set `"playableInEmbed":false`, in which
  /// case `/embed/` displays "Playback on other websites has been disabled".
  Future<bool> isVideoEmbeddable(String videoId) async {
    if (videoId.isEmpty) return true;
    try {
      final res = await _client
          .get(
            Uri.parse('https://www.youtube.com/watch?v=$videoId'),
            headers: const {
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36',
              'Accept-Language': 'en-US,en;q=0.9',
            },
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        return parsePlayableInEmbed(res.body);
      }
    } catch (_) {
      // Fall back to embed-first when check cannot complete.
    }
    return true;
  }

  /// Exposed for unit testing.
  static bool parsePlayableInEmbed(String watchHtml) {
    if (watchHtml.contains('"playableInEmbed":false') ||
        watchHtml.contains('"playableInEmbed": false')) {
      return false;
    }
    return true;
  }

  /// Fetches all videos in a YouTube playlist in exact playlist order.
  Future<ParsedYouTubePlaylist> fetchPlaylist(String urlOrId) async {
    final playlistId = extractPlaylistId(urlOrId);
    if (playlistId == null || playlistId.isEmpty) {
      throw const FormatException('Could not find a YouTube playlist ID in that link.');
    }

    // 1. Primary: parse ytInitialData from playlist page (preserves full playlist & exact order)
    try {
      final pageUri = Uri.parse('https://www.youtube.com/playlist?list=$playlistId');
      final res = await _client.get(pageUri, headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36',
        'Accept-Language': 'en-US,en;q=0.9',
      }).timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final parsed = parsePlaylistHtml(playlistId, res.body);
        if (parsed != null && parsed.videos.isNotEmpty) {
          return parsed;
        }
      }
    } catch (_) {
      // Fall through to RSS feed
    }

    // 2. Fallback: public YouTube Atom XML feed
    final feedUri = Uri.parse('https://www.youtube.com/feeds/videos.xml?playlist_id=$playlistId');
    final feedRes = await _client.get(feedUri, headers: _headers).timeout(const Duration(seconds: 12));
    if (feedRes.statusCode == 200) {
      final parsedFeed = parsePlaylistRss(playlistId, feedRes.body);
      if (parsedFeed.videos.isNotEmpty) {
        return parsedFeed;
      }
    }

    throw Exception('Unable to load playlist videos. Check the playlist link and internet connection.');
  }

  /// Exposed for unit testing.
  static ParsedYouTubePlaylist? parsePlaylistHtml(String playlistId, String html) {
    final jsonStr = _extractYtInitialDataJson(html);
    if (jsonStr == null) return null;

    final root = jsonDecode(jsonStr);
    String playlistTitle = 'YouTube Playlist';
    if (root is Map<String, dynamic>) {
      final meta = root['metadata'];
      if (meta is Map<String, dynamic>) {
        final renderer = meta['playlistMetadataRenderer'];
        if (renderer is Map<String, dynamic> && renderer['title'] is String) {
          playlistTitle = (renderer['title'] as String).trim();
        }
      }
      if (playlistTitle == 'YouTube Playlist') {
        final header = root['header'];
        if (header is Map<String, dynamic>) {
          final hRenderer = header['playlistHeaderRenderer'];
          if (hRenderer is Map<String, dynamic>) {
            final t = _readYouTubeText(hRenderer['title']);
            if (t.isNotEmpty) playlistTitle = t;
          }
        }
      }
    }

    final videos = <ParsedYouTubeVideo>[];
    final seenIds = <String>{};

    void walk(dynamic node) {
      if (node is Map<String, dynamic>) {
        if (node.containsKey('playlistVideoRenderer')) {
          final r = node['playlistVideoRenderer'];
          if (r is Map<String, dynamic>) {
            final vid = r['videoId']?.toString() ?? '';
            if (vid.isNotEmpty && seenIds.add(vid)) {
              final title = _readYouTubeText(r['title']);
              final duration = _readYouTubeText(r['lengthText']);
              final channel = _readYouTubeText(r['shortBylineText']);
              videos.add(
                ParsedYouTubeVideo(
                  videoId: vid,
                  title: title.isEmpty ? 'Lesson ${videos.length + 1}' : title,
                  url: 'https://www.youtube.com/watch?v=$vid&list=$playlistId',
                  durationLabel: duration,
                  channelName: channel,
                ),
              );
            }
          }
        }
        for (final value in node.values) {
          walk(value);
        }
      } else if (node is List) {
        for (final item in node) {
          walk(item);
        }
      }
    }

    walk(root);
    if (videos.isEmpty) return null;

    return ParsedYouTubePlaylist(
      playlistId: playlistId,
      title: playlistTitle,
      videos: videos,
    );
  }

  /// Exposed for unit testing.
  static ParsedYouTubePlaylist parsePlaylistRss(String playlistId, String xmlBody) {
    final doc = XmlDocument.parse(xmlBody);
    final feed = doc.rootElement;
    final title = feed.getElement('title')?.innerText.trim() ?? 'YouTube Playlist';
    final videos = <ParsedYouTubeVideo>[];

    for (final entry in feed.findElements('entry')) {
      final vid = entry.findAllElements('videoId', namespace: '*').firstOrNull?.innerText.trim() ?? '';
      final vTitle = entry.getElement('title')?.innerText.trim() ?? '';
      final author = entry.getElement('author')?.getElement('name')?.innerText.trim() ?? '';
      if (vid.isNotEmpty) {
        videos.add(
          ParsedYouTubeVideo(
            videoId: vid,
            title: vTitle.isEmpty ? 'Video ${videos.length + 1}' : vTitle,
            url: 'https://www.youtube.com/watch?v=$vid&list=$playlistId',
            channelName: author,
          ),
        );
      }
    }

    return ParsedYouTubePlaylist(
      playlistId: playlistId,
      title: title,
      videos: videos,
    );
  }

  static String? _extractYtInitialDataJson(String html) {
    const markers = ['var ytInitialData = ', 'window["ytInitialData"] = ', 'ytInitialData = '];
    int start = -1;
    for (final marker in markers) {
      final idx = html.indexOf(marker);
      if (idx != -1) {
        start = idx + marker.length;
        break;
      }
    }
    if (start == -1) return null;

    while (start < html.length && html[start] != '{') {
      start++;
    }
    if (start >= html.length) return null;

    int depth = 0;
    bool inString = false;
    bool escaped = false;
    for (int i = start; i < html.length; i++) {
      final ch = html[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == r'\' && inString) {
        escaped = true;
        continue;
      }
      if (ch == '"') {
        inString = !inString;
        continue;
      }
      if (!inString) {
        if (ch == '{') {
          depth++;
        } else if (ch == '}') {
          depth--;
          if (depth == 0) {
            return html.substring(start, i + 1);
          }
        }
      }
    }
    return null;
  }

  static String _readYouTubeText(dynamic obj) {
    if (obj == null) return '';
    if (obj is String) return obj.trim();
    if (obj is Map<String, dynamic>) {
      if (obj['simpleText'] is String) {
        return (obj['simpleText'] as String).trim();
      }
      if (obj['runs'] is List) {
        return (obj['runs'] as List)
            .whereType<Map<String, dynamic>>()
            .map((r) => r['text']?.toString() ?? '')
            .join()
            .trim();
      }
    }
    return '';
  }
}
