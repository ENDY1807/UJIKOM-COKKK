import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class ApkInstallerPlatform {
  static const _channel = MethodChannel('com.example.kasir_restoran/app_updater');

  static bool get isAndroid => Platform.isAndroid;

  static Future<Map<String, dynamic>> getAppVersion() async {
    if (!Platform.isAndroid) {
      return {'versionName': '1.0.0', 'versionCode': 1};
    }
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      if (res != null) return res;
    } catch (e) {
      debugPrint('[ApkInstaller] getAppVersion error: $e');
    }
    return {'versionName': '1.0.0', 'versionCode': 1};
  }

  static Future<String> downloadAndInstallApk({
    required String url,
    required void Function(double progress) onProgress,
  }) async {
    if (!Platform.isAndroid) {
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return 'OPENED_EXTERNAL';
    }

    final cacheDir = await _channel.invokeMethod<String>('getCacheDir');
    final targetDir = cacheDir ?? Directory.systemTemp.path;
    final apkFile = File('$targetDir/rasantara_update.apk');
    if (await apkFile.exists()) {
      await apkFile.delete();
    }

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Gagal mengunduh APK (HTTP ${response.statusCode})');
      }

      final totalBytes = response.contentLength ?? 0;
      int receivedBytes = 0;
      final sink = apkFile.openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes > 0) {
          onProgress((receivedBytes / totalBytes).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
      onProgress(1.0);
    } finally {
      client.close();
    }

    final installResult = await _channel.invokeMethod<String>(
      'installApk',
      {'filePath': apkFile.path},
    );
    return installResult ?? 'STARTED';
  }
}
