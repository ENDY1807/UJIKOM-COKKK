import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/app_release_model.dart';
import 'apk_installer.dart';
import 'supabase_service.dart';

class AppUpdateCheckResult {
  final String currentVersionName;
  final int currentVersionCode;
  final String platformKey;
  final String platformLabel;
  final AppReleaseModel? latestRelease;
  final bool hasUpdate;

  const AppUpdateCheckResult({
    required this.currentVersionName,
    required this.currentVersionCode,
    required this.platformKey,
    required this.platformLabel,
    required this.latestRelease,
    required this.hasUpdate,
  });
}

class AppUpdateService {
  static const String _githubOwner = 'ENDY1807';
  static const String _githubRepo = 'UJIKOM-COKKK';
  static const String _manifestUrl =
      'https://github.com/$_githubOwner/$_githubRepo/releases/download/latest/version.json';
  static const String _githubApiReleaseUrl =
      'https://api.github.com/repos/$_githubOwner/$_githubRepo/releases/tags/latest';

  static String get devicePlatformKey => ApkInstallerPlatform.devicePlatformKey;
  static String get devicePlatformLabel => ApkInstallerPlatform.devicePlatformLabel;
  static bool get isAndroid => ApkInstallerPlatform.isAndroid;

  static Future<Map<String, dynamic>> getCurrentVersion() {
    return ApkInstallerPlatform.getAppVersion();
  }

  static Future<AppReleaseModel?> _fetchFromGitHub(String platformKey) async {
    // 1. Prioritaskan version.json dari GitHub Releases (tanpa limit API GitHub)
    try {
      final res = await http
          .get(Uri.parse('$_manifestUrl?t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final jsonMap = jsonDecode(res.body) as Map<String, dynamic>;
        final assets = (jsonMap['assets'] as Map?)?.cast<String, dynamic>() ?? {};
        final downloadUrl = (assets[platformKey] ?? '').toString();
        final vName = (jsonMap['versionName'] ?? '1.0.0').toString();
        final vCode = int.tryParse((jsonMap['versionCode'] ?? 1).toString()) ?? 1;
        final notes = (jsonMap['releaseNotes'] ?? '').toString();
        final publishedAt = DateTime.tryParse((jsonMap['publishedAt'] ?? '').toString()) ?? DateTime.now();

        if (downloadUrl.isNotEmpty) {
          return AppReleaseModel(
            id: vCode,
            versionName: vName,
            versionCode: vCode,
            apkUrl: downloadUrl,
            releaseNotes: notes,
            isMandatory: false,
            createdAt: publishedAt,
          );
        }
      }
    } catch (e) {
      debugPrint('[AppUpdateService] GitHub version.json error: $e');
    }

    // 2. Fallback: GitHub Releases REST API
    try {
      final res = await http
          .get(
            Uri.parse(_githubApiReleaseUrl),
            headers: {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final assets = (data['assets'] as List?) ?? [];
        String matchedUrl = '';
        DateTime updatedAt = DateTime.now();

        for (final a in assets) {
          final m = a as Map<String, dynamic>;
          final name = (m['name'] ?? '').toString().toLowerCase();
          final url = (m['browser_download_url'] ?? '').toString();
          if (platformKey == 'android' && name.endsWith('.apk')) {
            matchedUrl = url;
            updatedAt = DateTime.tryParse((m['updated_at'] ?? '').toString()) ?? updatedAt;
            break;
          } else if (platformKey == 'windows' && name.contains('windows') && name.endsWith('.zip')) {
            matchedUrl = url;
            updatedAt = DateTime.tryParse((m['updated_at'] ?? '').toString()) ?? updatedAt;
            break;
          } else if (platformKey == 'macos' && name.contains('macos') && name.endsWith('.zip')) {
            matchedUrl = url;
            updatedAt = DateTime.tryParse((m['updated_at'] ?? '').toString()) ?? updatedAt;
            break;
          }
        }

        if (matchedUrl.isNotEmpty) {
          final epochCode = updatedAt.millisecondsSinceEpoch ~/ 60000;
          return AppReleaseModel(
            id: epochCode,
            versionName: 'Latest Build',
            versionCode: epochCode,
            apkUrl: matchedUrl,
            releaseNotes: 'Rilis terbaru dari GitHub Actions ($devicePlatformLabel).',
            isMandatory: false,
            createdAt: updatedAt,
          );
        }
      }
    } catch (e) {
      debugPrint('[AppUpdateService] GitHub API fallback error: $e');
    }

    return null;
  }

  static Future<AppUpdateCheckResult> checkForUpdate() async {
    final current = await getCurrentVersion();
    final currentName = (current['versionName'] ?? '1.0.0').toString();
    final currentCode = int.tryParse((current['versionCode'] ?? 1).toString()) ?? 1;
    final platformKey = devicePlatformKey;
    final platformLabel = devicePlatformLabel;

    // Web selalu up-to-date dari hosting
    if (platformKey == 'web') {
      return AppUpdateCheckResult(
        currentVersionName: currentName,
        currentVersionCode: currentCode,
        platformKey: platformKey,
        platformLabel: platformLabel,
        latestRelease: null,
        hasUpdate: false,
      );
    }

    // Utamakan GitHub Releases otomatis; fallback ke Supabase tb_app_releases jika ada
    AppReleaseModel? latest = await _fetchFromGitHub(platformKey);
    latest ??= await SupabaseService().fetchLatestAppRelease();

    final hasUpdate =
        latest != null && latest.versionCode > currentCode && latest.apkUrl.isNotEmpty;

    return AppUpdateCheckResult(
      currentVersionName: currentName,
      currentVersionCode: currentCode,
      platformKey: platformKey,
      platformLabel: platformLabel,
      latestRelease: latest,
      hasUpdate: hasUpdate,
    );
  }

  static Future<String> downloadAndInstall({
    required String apkUrl,
    required void Function(double progress) onProgress,
  }) {
    return ApkInstallerPlatform.downloadAndInstallApk(
      url: apkUrl,
      onProgress: onProgress,
    );
  }
}
