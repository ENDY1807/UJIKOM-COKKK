import 'package:url_launcher/url_launcher.dart';

class ApkInstallerPlatform {
  static const int compiledBuildNumber = int.fromEnvironment('APP_BUILD_NUMBER', defaultValue: 0);

  static bool get isAndroid => false;
  static String get devicePlatformKey => 'web';
  static String get devicePlatformLabel => 'Web Browser';

  static Future<Map<String, dynamic>> getAppVersion() async {
    return {
      'versionName': compiledBuildNumber > 0 ? '1.0.$compiledBuildNumber' : '1.0.0',
      'versionCode': compiledBuildNumber > 0 ? compiledBuildNumber : 1,
    };
  }

  static Future<String> downloadAndInstallApk({
    required String url,
    required void Function(double progress) onProgress,
  }) async {
    onProgress(1.0);
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    return 'OPENED_EXTERNAL';
  }
}
