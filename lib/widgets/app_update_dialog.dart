import 'package:flutter/material.dart';
import '../models/app_release_model.dart';
import '../services/app_update_service.dart';
import '../theme/app_theme.dart';

class AppUpdateDialog extends StatefulWidget {
  final AppReleaseModel release;
  final String currentVersionName;
  final int currentVersionCode;
  final String platformLabel;

  const AppUpdateDialog({
    super.key,
    required this.release,
    required this.currentVersionName,
    required this.currentVersionCode,
    required this.platformLabel,
  });

  static Future<void> show(
    BuildContext context, {
    required AppUpdateCheckResult result,
  }) async {
    if (result.latestRelease == null) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: !result.latestRelease!.isMandatory,
      builder: (_) => AppUpdateDialog(
        release: result.latestRelease!,
        currentVersionName: result.currentVersionName,
        currentVersionCode: result.currentVersionCode,
        platformLabel: result.platformLabel,
      ),
    );
  }

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0;
  String? _statusMessage;
  String? _errorMessage;

  Future<void> _startUpdate() async {
    setState(() {
      _isDownloading = true;
      _progress = 0;
      _errorMessage = null;
      _statusMessage = 'Mengunduh pembaruan...';
    });

    try {
      final result = await AppUpdateService.downloadAndInstall(
        apkUrl: widget.release.apkUrl,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );

      if (!mounted) return;
      if (result == 'NEED_PERMISSION') {
        setState(() {
          _isDownloading = false;
          _statusMessage =
              'Izinkan "Install unknown apps" di pengaturan Android, lalu tekan Update lagi.';
        });
      } else if (result == 'OPENED_EXTERNAL') {
        setState(() {
          _isDownloading = false;
          _statusMessage = 'Tautan unduhan dibuka di browser.';
        });
      } else {
        setState(() {
          _isDownloading = false;
          _statusMessage = 'Installer Android dibuka. Ikuti instruksi di layar untuk menyelesaikan update.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _errorMessage = 'Gagal memperbarui aplikasi: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.system_update_rounded, color: primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pembaruan Tersedia',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${widget.platformLabel} • v${widget.currentVersionName} (${widget.currentVersionCode}) → v${widget.release.versionName} (${widget.release.versionCode})',
                  style: TextStyle(fontSize: 12, color: context.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.release.releaseNotes.isNotEmpty) ...[
            Text(
              'Catatan Rilis:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.surfaceBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.borderSubtle),
              ),
              child: Text(
                widget.release.releaseNotes,
                style: TextStyle(fontSize: 13, color: context.textPrimary, height: 1.4),
              ),
            ),
          ],
          if (_isDownloading) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: _progress > 0 ? _progress : null,
              borderRadius: BorderRadius.circular(6),
            ),
            const SizedBox(height: 8),
            Text(
              '${(_progress * 100).toStringAsFixed(0)}% • $_statusMessage',
              style: TextStyle(fontSize: 12, color: context.textSecondary),
            ),
          ],
          if (!_isDownloading && _statusMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _statusMessage!,
              style: const TextStyle(fontSize: 12, color: AppTheme.statusBlue),
            ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: const TextStyle(fontSize: 12, color: AppTheme.statusRed),
            ),
          ],
        ],
      ),
      actions: [
        if (!widget.release.isMandatory && !_isDownloading)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Nanti'),
          ),
        ElevatedButton.icon(
          onPressed: _isDownloading ? null : _startUpdate,
          icon: const Icon(Icons.download_rounded, size: 18),
          label: Text(_isDownloading ? 'Mengunduh...' : 'Update Sekarang'),
        ),
      ],
    );
  }
}
