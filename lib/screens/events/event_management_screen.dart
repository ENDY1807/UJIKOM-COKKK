import 'package:flutter/material.dart';
import '../../models/app_release_model.dart';
import '../../models/user_model.dart';
import '../../services/app_update_service.dart';
import '../../services/database_service.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_update_dialog.dart';

class EventManagementScreen extends StatefulWidget {
  final DatabaseService db;

  const EventManagementScreen({super.key, required this.db});

  @override
  State<EventManagementScreen> createState() => _EventManagementScreenState();
}

class _EventManagementScreenState extends State<EventManagementScreen> {
  String _currentVersionName = '1.0.0';
  int _currentVersionCode = 1;
  bool _isCheckingUpdate = false;
  List<AppReleaseModel> _releases = [];
  bool _isPublishingRelease = false;

  final _versionNameCtrl = TextEditingController();
  final _versionCodeCtrl = TextEditingController();
  final _apkUrlCtrl = TextEditingController();
  final _releaseNotesCtrl = TextEditingController();
  bool _isMandatory = false;

  @override
  void initState() {
    super.initState();
    _loadVersionAndReleases();
  }

  Future<void> _loadVersionAndReleases() async {
    final ver = await AppUpdateService.getCurrentVersion();
    final releases = await SupabaseService().fetchAppReleases();
    if (!mounted) return;
    setState(() {
      _currentVersionName = (ver['versionName'] ?? '1.0.0').toString();
      _currentVersionCode = int.tryParse((ver['versionCode'] ?? 1).toString()) ?? 1;
      _releases = releases;
      if (_versionCodeCtrl.text.isEmpty) {
        _versionCodeCtrl.text = '${_currentVersionCode + 1}';
      }
      if (_versionNameCtrl.text.isEmpty) {
        _versionNameCtrl.text = '1.0.${_currentVersionCode + 1}';
      }
    });
  }

  @override
  void dispose() {
    _versionNameCtrl.dispose();
    _versionCodeCtrl.dispose();
    _apkUrlCtrl.dispose();
    _releaseNotesCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkForUpdate() async {
    setState(() => _isCheckingUpdate = true);
    try {
      final res = await AppUpdateService.checkForUpdate();
      if (!mounted) return;
      if (res.hasUpdate) {
        await AppUpdateDialog.show(context, result: res);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Aplikasi sudah versi terbaru (v${res.currentVersionName} build ${res.currentVersionCode}).',
            ),
            backgroundColor: AppTheme.statusGreen,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memeriksa pembaruan: $e'),
          backgroundColor: AppTheme.statusRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isCheckingUpdate = false);
    }
  }

  Future<void> _publishRelease() async {
    final vName = _versionNameCtrl.text.trim();
    final vCode = int.tryParse(_versionCodeCtrl.text.trim());
    final apkUrl = _apkUrlCtrl.text.trim();
    if (vName.isEmpty || vCode == null || vCode <= 0 || apkUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi Versi, Build Code (> 0), dan URL APK.'),
          backgroundColor: AppTheme.statusRed,
        ),
      );
      return;
    }

    setState(() => _isPublishingRelease = true);
    final release = AppReleaseModel(
      id: 0,
      versionName: vName,
      versionCode: vCode,
      apkUrl: apkUrl,
      releaseNotes: _releaseNotesCtrl.text.trim(),
      isMandatory: _isMandatory,
      createdAt: DateTime.now(),
    );

    final ok = await SupabaseService().publishAppRelease(release);
    if (!mounted) return;
    setState(() => _isPublishingRelease = false);

    if (ok) {
      _apkUrlCtrl.clear();
      _releaseNotesCtrl.clear();
      await _loadVersionAndReleases();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Rilis v$vName ($vCode) berhasil dipublikasikan!'),
          backgroundColor: AppTheme.statusGreen,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan rilis ke Supabase. Pastikan tabel tb_app_releases sudah dibuat.'),
          backgroundColor: AppTheme.statusRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.db.currentUser?.role == UserRole.administrator;

    return Scaffold(
      backgroundColor: context.surfaceBg,
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.phone_android_rounded, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Versi Aplikasi Terpasang',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: context.textPrimary,
                              ),
                            ),
                            Text(
                              'v$_currentVersionName (Build $_currentVersionCode)',
                              style: TextStyle(fontSize: 13, color: context.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: _isCheckingUpdate ? null : _checkForUpdate,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(_isCheckingUpdate ? 'Memeriksa...' : 'Cek Pembaruan Sekarang'),
                  ),
                ],
              ),
            ),
          ),
          if (isAdmin) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Publikasikan Update APK Baru (Admin)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Perangkat mobile akan otomatis mendeteksi rilis baru dan mengunduh APK langsung dari dalam aplikasi.',
                      style: TextStyle(fontSize: 12, color: context.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _versionNameCtrl,
                            decoration: const InputDecoration(labelText: 'Version Name (mis. 1.0.2)'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _versionCodeCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Build Code (mis. 2)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _apkUrlCtrl,
                      decoration: const InputDecoration(
                        labelText: 'URL File APK (Supabase Storage / GitHub Release)',
                        hintText: 'https://.../Rasantara-Kasir-Restoran.apk',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _releaseNotesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Catatan Rilis'),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Wajib Update (Mandatory)'),
                      value: _isMandatory,
                      onChanged: (v) => setState(() => _isMandatory = v),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _isPublishingRelease ? null : _publishRelease,
                      icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                      label: Text(_isPublishingRelease ? 'Menyimpan...' : 'Publikasikan Rilis'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_releases.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Riwayat Rilis',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: context.textPrimary),
            ),
            const SizedBox(height: 8),
            ..._releases.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.android_rounded),
                      title: Text('v${r.versionName} (Build ${r.versionCode})'),
                      subtitle: Text(
                        r.releaseNotes.isNotEmpty ? r.releaseNotes : r.apkUrl,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
