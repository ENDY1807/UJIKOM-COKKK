import 'package:url_launcher/url_launcher.dart';

class ApkInstallerPlatform {
  static bool get isAndroid => false;

  static Future<Map<String, dynamic>> getAppVersion() async {
    return {'versionName': '1.0.0', 'versionCode': 1};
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
