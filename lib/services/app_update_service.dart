import '../models/app_release_model.dart';
import 'apk_installer.dart';
import 'supabase_service.dart';

class AppUpdateCheckResult {
  final String currentVersionName;
  final int currentVersionCode;
  final AppReleaseModel? latestRelease;
  final bool hasUpdate;

  const AppUpdateCheckResult({
    required this.currentVersionName,
    required this.currentVersionCode,
    required this.latestRelease,
    required this.hasUpdate,
  });
}

class AppUpdateService {
  static Future<Map<String, dynamic>> getCurrentVersion() {
    return ApkInstallerPlatform.getAppVersion();
  }

  static Future<AppUpdateCheckResult> checkForUpdate() async {
    final current = await getCurrentVersion();
    final currentName = (current['versionName'] ?? '1.0.0').toString();
    final currentCode = int.tryParse((current['versionCode'] ?? 1).toString()) ?? 1;

    final latest = await SupabaseService().fetchLatestAppRelease();
    final hasUpdate = latest != null && latest.versionCode > currentCode && latest.apkUrl.isNotEmpty;

    return AppUpdateCheckResult(
      currentVersionName: currentName,
      currentVersionCode: currentCode,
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
