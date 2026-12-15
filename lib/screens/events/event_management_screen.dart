import 'package:flutter/material.dart';
import '../../models/app_release_model.dart';
import '../../services/app_update_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_update_dialog.dart';

class EventManagementScreen extends StatefulWidget {
  final dynamic db;

  const EventManagementScreen({super.key, this.db});

  @override
  State<EventManagementScreen> createState() => _EventManagementScreenState();
}

class _EventManagementScreenState extends State<EventManagementScreen> {
  String _currentVersionName = '1.0.0';
  int _currentVersionCode = 1;
  bool _isCheckingUpdate = false;
  AppReleaseModel? _latestGitHubRelease;
  bool _hasUpdate = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentAndLatest();
  }

  Future<void> _loadCurrentAndLatest() async {
    setState(() => _isCheckingUpdate = true);
    try {
      final res = await AppUpdateService.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _currentVersionName = res.currentVersionName;
        _currentVersionCode = res.currentVersionCode;
        _latestGitHubRelease = res.latestRelease;
        _hasUpdate = res.hasUpdate;
      });
    } catch (_) {
      final ver = await AppUpdateService.getCurrentVersion();
      if (!mounted) return;
      setState(() {
        _currentVersionName = (ver['versionName'] ?? '1.0.0').toString();
        _currentVersionCode = int.tryParse((ver['versionCode'] ?? 1).toString()) ?? 1;
      });
    } finally {
      if (mounted) setState(() => _isCheckingUpdate = false);
    }
  }

  Future<void> _checkForUpdate({bool openDialogIfLatest = false}) async {
    setState(() => _isCheckingUpdate = true);
    try {
      final res = await AppUpdateService.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _currentVersionName = res.currentVersionName;
        _currentVersionCode = res.currentVersionCode;
        _latestGitHubRelease = res.latestRelease;
        _hasUpdate = res.hasUpdate;
      });
      if (res.hasUpdate || openDialogIfLatest) {
        if (res.hasUpdate) {
          await AppUpdateDialog.show(context, result: res);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Aplikasi sudah versi terbaru (${res.platformLabel} • v${res.currentVersionName} build ${res.currentVersionCode}).',
            ),
            backgroundColor: AppTheme.statusGreen,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memeriksa pembaruan dari GitHub: $e'),
          backgroundColor: AppTheme.statusRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isCheckingUpdate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final platformLabel = AppUpdateService.devicePlatformLabel;
    final platformKey = AppUpdateService.devicePlatformKey;

    IconData platformIcon = Icons.devices_rounded;
    if (platformKey == 'android') platformIcon = Icons.android_rounded;
    if (platformKey == 'windows') platformIcon = Icons.desktop_windows_rounded;
    if (platformKey == 'macos') platformIcon = Icons.laptop_mac_rounded;
    if (platformKey == 'web') platformIcon = Icons.language_rounded;

    return Scaffold(
      backgroundColor: context.surfaceBg,
      appBar: AppBar(
        title: Text(context.t('Versi & Pembaruan', 'Version & Updates')),
      ),
      body: RefreshIndicator(
        onRefresh: () => _checkForUpdate(),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.orangePrimary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(platformIcon, color: AppTheme.orangePrimary, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Perangkat Terdeteksi: $platformLabel',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: context.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Versi terpasang: v$_currentVersionName (Build $_currentVersionCode)',
                                style: TextStyle(fontSize: 13, color: context.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Sistem otomatis mengambil rilis terbaru dari GitHub Releases sesuai jenis perangkat Anda ($platformLabel).',
                      style: TextStyle(fontSize: 12, color: context.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _isCheckingUpdate ? null : () => _checkForUpdate(),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(_isCheckingUpdate ? 'Memeriksa GitHub...' : 'Cek Update Otomatis'),
                        ),
                        if (_hasUpdate && _latestGitHubRelease != null)
                          OutlinedButton.icon(
                            onPressed: () => AppUpdateDialog.show(
                              context,
                              result: AppUpdateCheckResult(
                                currentVersionName: _currentVersionName,
                                currentVersionCode: _currentVersionCode,
                                platformKey: platformKey,
                                platformLabel: platformLabel,
                                latestRelease: _latestGitHubRelease,
                                hasUpdate: true,
                              ),
                            ),
                            icon: const Icon(Icons.system_update_rounded, size: 18),
                            label: Text('Update ke Build ${_latestGitHubRelease!.versionCode}'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_latestGitHubRelease != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _hasUpdate ? Icons.new_releases_rounded : Icons.verified_rounded,
                            color: _hasUpdate ? AppTheme.orangePrimary : AppTheme.statusGreen,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _hasUpdate
                                  ? 'Build Baru Tersedia di GitHub!'
                                  : 'Aplikasi Anda Sudah Paling Baru',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Rilis GitHub: v${_latestGitHubRelease!.versionName} (Build ${_latestGitHubRelease!.versionCode})',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                      if (_latestGitHubRelease!.releaseNotes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          _latestGitHubRelease!.releaseNotes,
                          style: TextStyle(fontSize: 12, color: context.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
