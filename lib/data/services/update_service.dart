import 'dart:convert';
import 'package:http/http.dart' as http;
import 'native_bridge_service.dart';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    this.releaseNotes = '',
    this.mandatory = false,
  });

  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String releaseNotes;
  final bool mandatory;
}

class UpdateService {
  UpdateService({
    required NativeBridgeService nativeBridge,
    http.Client? client,
  })  : _native = nativeBridge,
        _client = client ?? http.Client();

  static const defaultGithubOwner = 'ParuchuriTarun';
  static const defaultGithubRepo = 'Skill-Ora';
  static const defaultGithubReleasesApiUrl =
      'https://api.github.com/repos/$defaultGithubOwner/$defaultGithubRepo/releases/latest';
  static const defaultGithubReleasesFallbackUrl =
      'https://api.github.com/repos/$defaultGithubOwner/$defaultGithubRepo/releases?per_page=5';
  static const defaultGithubReleasesPageUrl =
      'https://github.com/$defaultGithubOwner/$defaultGithubRepo/releases';

  static const Map<String, String> _githubHeaders = {
    'Accept': 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    'User-Agent': 'SkillOra-Updater/1.0',
  };

  final NativeBridgeService _native;
  final http.Client _client;

  NativeBridgeService get native => _native;

  Future<String> getManifestUrl() async => defaultGithubReleasesApiUrl;

  Future<Map<String, dynamic>> getInstalledVersion() =>
      _native.getAppVersionInfo();

  /// Checks GitHub Releases (or [overrideUrl]) and returns [AppUpdateInfo] if a newer release exists.
  Future<AppUpdateInfo?> checkForUpdate({String? overrideUrl}) async {
    final urlStr = (overrideUrl ?? defaultGithubReleasesApiUrl).trim();
    if (urlStr.isEmpty) return null;

    final uri = Uri.tryParse(urlStr);
    if (uri == null || !uri.hasScheme) {
      throw const FormatException('Invalid GitHub Releases URL.');
    }

    final installed = await _native.getAppVersionInfo();
    final currentCode = (installed['versionCode'] as int?) ?? 1;
    final currentName = (installed['versionName'] as String?) ?? '1.0.0';

    var res = await _client
        .get(uri, headers: _githubHeaders)
        .timeout(const Duration(seconds: 12));

    // If /releases/latest returns 404 (e.g., no non-prerelease release yet),
    // check recent releases list once before concluding none exist.
    if (res.statusCode == 404 && urlStr == defaultGithubReleasesApiUrl) {
      res = await _client
          .get(
            Uri.parse(defaultGithubReleasesFallbackUrl),
            headers: _githubHeaders,
          )
          .timeout(const Duration(seconds: 12));
    }

    if (res.statusCode == 404) {
      return null;
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Update check failed (HTTP ${res.statusCode}).');
    }

    return parseUpdateManifest(
      res.body,
      currentVersionCode: currentCode,
      currentVersionName: currentName,
    );
  }

  /// Prompts the user on app launch whenever a newer GitHub Release is found.
  Future<bool> shouldAutoShowPopup(AppUpdateInfo info) async => true;

  Future<void> markPopupShown(AppUpdateInfo info) async {}

  /// Parses a GitHub Releases API JSON object/list or a standard update manifest JSON.
  static AppUpdateInfo? parseUpdateManifest(
    String jsonBody, {
    required int currentVersionCode,
    required String currentVersionName,
  }) {
    final raw = jsonDecode(jsonBody);

    if (raw is List) {
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          if (item['draft'] == true) continue;
          final parsed = _parseSingleObject(
            item,
            currentVersionCode: currentVersionCode,
            currentVersionName: currentVersionName,
          );
          if (parsed != null) return parsed;
        }
      }
      return null;
    }

    if (raw is! Map<String, dynamic>) return null;
    return _parseSingleObject(
      raw,
      currentVersionCode: currentVersionCode,
      currentVersionName: currentVersionName,
    );
  }

  static AppUpdateInfo? _parseSingleObject(
    Map<String, dynamic> raw, {
    required int currentVersionCode,
    required String currentVersionName,
  }) {
    // 1. GitHub Releases API format
    if (raw.containsKey('tag_name') && raw['assets'] is List) {
      if (raw['draft'] == true) return null;

      final tag = raw['tag_name']?.toString() ?? '';
      final cleanVer = tag
          .trim()
          .replaceFirst(RegExp(r'^(release[-_]?|[vV])', caseSensitive: false), '')
          .trim();
      final displayVer = cleanVer.split('+').first.trim();
      final tagBuildCode = cleanVer.contains('+')
          ? int.tryParse(cleanVer.split('+').last.trim())
          : null;

      final assets = (raw['assets'] as List).whereType<Map<String, dynamic>>();
      String preferredApkUrl = '';
      String fallbackApkUrl = '';
      for (final a in assets) {
        final name = (a['name']?.toString() ?? '').toLowerCase();
        final url = (a['browser_download_url']?.toString() ?? '').trim();
        if (!name.endsWith('.apk') || url.isEmpty) continue;
        fallbackApkUrl = fallbackApkUrl.isEmpty ? url : fallbackApkUrl;
        if (!name.contains('debug') &&
            (name.contains('app-release') || name.contains('release'))) {
          preferredApkUrl = url;
          break;
        }
      }

      final apkUrl =
          preferredApkUrl.isNotEmpty ? preferredApkUrl : fallbackApkUrl;
      if (apkUrl.isEmpty || displayVer.isEmpty) return null;

      final newerByName = isNewerVersionName(cleanVer, currentVersionName);
      final sameNameNewerBuild = !newerByName &&
          !isNewerVersionName(currentVersionName, cleanVer) &&
          tagBuildCode != null &&
          tagBuildCode > currentVersionCode;

      if (!newerByName && !sameNameNewerBuild) return null;

      final body = raw['body']?.toString().trim() ?? '';
      final title = raw['name']?.toString().trim() ?? '';
      final notes = body.isNotEmpty
          ? body
          : (title.isNotEmpty
              ? title
              : 'A new Skill Ora update is ready to install.');

      return AppUpdateInfo(
        versionCode: tagBuildCode ?? (currentVersionCode + 1),
        versionName: displayVer,
        apkUrl: apkUrl,
        releaseNotes: notes,
        mandatory: false,
      );
    }

    // 2. Standard JSON manifest format
    final remoteCode = (raw['versionCode'] as num?)?.toInt() ?? 0;
    final remoteName = (raw['versionName']?.toString() ?? '').trim();
    final apkUrl = (raw['apkUrl']?.toString() ?? '').trim();
    if (apkUrl.isEmpty) return null;

    final newerByCode = remoteCode > currentVersionCode;
    final newerByName =
        remoteName.isNotEmpty && isNewerVersionName(remoteName, currentVersionName);

    if (!newerByCode && !newerByName) return null;

    return AppUpdateInfo(
      versionCode: remoteCode > 0 ? remoteCode : currentVersionCode + 1,
      versionName: remoteName.isEmpty ? 'v$remoteCode' : remoteName,
      apkUrl: apkUrl,
      releaseNotes:
          raw['releaseNotes']?.toString().trim() ?? 'Bug fixes and improvements.',
      mandatory: (raw['mandatory'] as bool?) ?? false,
    );
  }

  /// Compares semantic versions like "1.0.1" vs "1.0.0".
  static bool isNewerVersionName(String remote, String current) {
    List<int> parseParts(String v) {
      final core = v
          .split('+')
          .first
          .split('-')
          .first
          .replaceFirst(RegExp(r'^[vV]'), '');
      return core
          .split('.')
          .map((p) => int.tryParse(p.trim()) ?? 0)
          .toList();
    }

    final r = parseParts(remote);
    final c = parseParts(current);
    final len = r.length > c.length ? r.length : c.length;
    for (var i = 0; i < len; i++) {
      final rv = i < r.length ? r[i] : 0;
      final cv = i < c.length ? c[i] : 0;
      if (rv > cv) return true;
      if (rv < cv) return false;
    }
    return false;
  }
}
