import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../models/app_event_model.dart';
import '../../models/app_release_model.dart';
import '../../models/user_model.dart';
import '../../services/app_update_service.dart';
import '../../services/database_service.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/app_update_dialog.dart';

class EventManagementScreen extends StatefulWidget {
  final DatabaseService db;

  const EventManagementScreen({super.key, required this.db});

  @override
  State<EventManagementScreen> createState() => _EventManagementScreenState();
}

class _EventManagementScreenState extends State<EventManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _currencyFmt = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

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
    _tabController = TabController(length: 2, vsync: this);
    widget.db.addListener(_onDbChange);
    _loadVersionAndReleases();
  }

  void _onDbChange() {
    if (mounted) setState(() {});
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
    widget.db.removeListener(_onDbChange);
    _tabController.dispose();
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

  void _openEditEventDialog(AppEventModel event, {required bool isAdmin}) {
    final nameCtrl = TextEditingController(text: event.name);
    final titleCtrl = TextEditingController(text: event.bannerTitle);
    final subCtrl = TextEditingController(text: event.bannerSubtitle);
    final discCtrl = TextEditingController(text: event.discountValue.toString());
    final minCtrl = TextEditingController(text: event.minOrder.toString());
    String primaryHex = event.primaryColorHex;
    String accentHex = event.accentColorHex;
    String themeKey = event.themeKey;
    String? logoData = event.logoData;
    EventDiscountType discType = event.discountType;

    final colorPresets = <Map<String, String>>[
      {'label': 'Natal Merah', 'primary': '#B91C1C', 'accent': '#15803D', 'key': 'natal'},
      {'label': 'Ramadhan Hijau', 'primary': '#15803D', 'accent': '#D97706', 'key': 'ramadhan'},
      {'label': 'Tahun Baru Biru', 'primary': '#1D4ED8', 'accent': '#D97706', 'key': 'tahun_baru'},
      {'label': 'Merdeka', 'primary': '#DC2626', 'accent': '#991B1B', 'key': 'kemerdekaan'},
      {'label': 'Rasantara Oranye', 'primary': '#EA580C', 'accent': '#C2410C', 'key': 'default'},
    ];

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Uint8List? previewBytes;
          if (logoData != null && logoData!.startsWith('data:image')) {
            try {
              final idx = logoData!.indexOf(',');
              if (idx != -1) previewBytes = base64Decode(logoData!.substring(idx + 1));
            } catch (_) {}
          }

          return AlertDialog(
            title: Text(isAdmin ? 'Edit Event & Tema' : 'Atur Diskon ${event.name}'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isAdmin) ...[
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(labelText: 'Nama Event'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(labelText: 'Judul Banner Dashboard'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: subCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(labelText: 'Subjudul Banner Dashboard'),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Preset Warna Tema',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: colorPresets.map((p) {
                          final selected = primaryHex.toUpperCase() == p['primary'];
                          final c = Color(int.parse('FF${p['primary']!.replaceAll('#', '')}', radix: 16));
                          return ChoiceChip(
                            label: Text(p['label']!),
                            selected: selected,
                            avatar: CircleAvatar(backgroundColor: c, radius: 8),
                            onSelected: (_) {
                              setModalState(() {
                                primaryHex = p['primary']!;
                                accentHex = p['accent']!;
                                themeKey = p['key']!;
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Logo Aplikasi untuk Event Ini',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: previewBytes != null
                                ? Image.memory(previewBytes, width: 54, height: 54, fit: BoxFit.cover)
                                : Image.asset(
                                    'assets/images/Rasantara Cloche App Icon.png',
                                    width: 54,
                                    height: 54,
                                    fit: BoxFit.cover,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final picker = ImagePicker();
                                    final picked = await picker.pickImage(
                                      source: ImageSource.gallery,
                                      maxWidth: 512,
                                      maxHeight: 512,
                                      imageQuality: 85,
                                    );
                                    if (picked != null) {
                                      final bytes = await picked.readAsBytes();
                                      setModalState(() {
                                        logoData = 'data:image/png;base64,${base64Encode(bytes)}';
                                      });
                                    }
                                  },
                                  icon: const Icon(Icons.upload_rounded, size: 16),
                                  label: const Text('Ganti Logo'),
                                ),
                                if (logoData != null && logoData!.isNotEmpty)
                                  TextButton(
                                    onPressed: () => setModalState(() => logoData = null),
                                    child: const Text('Reset Default'),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                    ],
                    Text(
                      'Pengaturan Diskon Event (Admin & Owner)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textSecondary),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<EventDiscountType>(
                      initialValue: discType,
                      decoration: const InputDecoration(labelText: 'Tipe Diskon'),
                      items: EventDiscountType.values
                          .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => discType = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: discCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: discType == EventDiscountType.percent
                            ? 'Nilai Diskon (%)'
                            : 'Nominal Diskon (Rp)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: minCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Minimal Belanja (Rp, 0 jika tanpa minimal)',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final updated = event.copyWith(
                    name: isAdmin && nameCtrl.text.trim().isNotEmpty ? nameCtrl.text.trim() : event.name,
                    bannerTitle: isAdmin ? titleCtrl.text.trim() : event.bannerTitle,
                    bannerSubtitle: isAdmin ? subCtrl.text.trim() : event.bannerSubtitle,
                    primaryColorHex: isAdmin ? primaryHex : event.primaryColorHex,
                    accentColorHex: isAdmin ? accentHex : event.accentColorHex,
                    themeKey: isAdmin ? themeKey : event.themeKey,
                    logoData: isAdmin ? logoData : event.logoData,
                    clearLogoData: isAdmin && logoData == null,
                    discountType: discType,
                    discountValue: int.tryParse(discCtrl.text.trim()) ?? 0,
                    minOrder: int.tryParse(minCtrl.text.trim()) ?? 0,
                  );
                  await widget.db.saveAppEvent(updated);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Event "${updated.name}" berhasil disimpan.'),
                        backgroundColor: AppTheme.statusGreen,
                      ),
                    );
                  }
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.db.currentUser?.role ?? UserRole.pelanggan;
    final isAdmin = role.canManageEventTheme;
    final canManageDiscount = role.canManageEventDiscounts;
    final activeEv = widget.db.activeEvent;

    return Scaffold(
      backgroundColor: context.surfaceBg,
      body: Column(
        children: [
          Container(
            color: context.surfaceCard,
            child: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(icon: Icon(Icons.celebration_rounded, size: 18), text: 'Tema & Diskon Event'),
                Tab(icon: Icon(Icons.system_update_rounded, size: 18), text: 'Update Aplikasi'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // TAB 1: EVENT & DISKON
                ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            AppLogo(db: widget.db, size: 52, borderRadius: 12),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeEv != null ? 'Event Aktif: ${activeEv.name}' : 'Tema Normal (Default)',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: context.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    activeEv != null && activeEv.hasDiscount
                                        ? 'Diskon aktif: ${activeEv.discountType == EventDiscountType.percent ? '${activeEv.discountValue}%' : _currencyFmt.format(activeEv.discountValue)} (Min. ${_currencyFmt.format(activeEv.minOrder)})'
                                        : 'Tidak ada diskon event aktif saat ini.',
                                    style: TextStyle(fontSize: 12, color: context.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            if (isAdmin && activeEv != null)
                              OutlinedButton(
                                onPressed: () => widget.db.activateAppEvent('default'),
                                child: const Text('Reset'),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...widget.db.appEvents
                        .where((e) => e.id != 'default')
                        .map((ev) {
                      final isCurrentlyActive = activeEv?.id == ev.id;
                      final discText = ev.hasDiscount
                          ? (ev.discountType == EventDiscountType.percent
                              ? 'Diskon ${ev.discountValue}%'
                              : 'Potongan ${_currencyFmt.format(ev.discountValue)}')
                          : 'Tanpa Diskon';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isCurrentlyActive ? ev.primaryColor : context.borderSubtle,
                              width: isCurrentlyActive ? 2 : 1,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: ev.primaryColor.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        AppLogo.eventIconFor(ev.themeKey),
                                        color: ev.primaryColor,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            ev.name,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: context.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            '$discText • Min. ${_currencyFmt.format(ev.minOrder)}',
                                            style: TextStyle(fontSize: 12, color: context.textSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isCurrentlyActive)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: ev.primaryColor,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: const Text(
                                          'AKTIF',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                if (ev.bannerTitle.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Banner: ${ev.bannerTitle}',
                                    style: TextStyle(fontSize: 12, color: context.textSecondary),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (isAdmin)
                                      ElevatedButton.icon(
                                        onPressed: isCurrentlyActive
                                            ? () => widget.db.activateAppEvent('default')
                                            : () => widget.db.activateAppEvent(ev.id),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: isCurrentlyActive ? Colors.grey[700] : ev.primaryColor,
                                        ),
                                        icon: Icon(
                                          isCurrentlyActive ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                          size: 18,
                                        ),
                                        label: Text(isCurrentlyActive ? 'Nonaktifkan' : 'Aktifkan Tema'),
                                      ),
                                    if (canManageDiscount)
                                      OutlinedButton.icon(
                                        onPressed: () => _openEditEventDialog(ev, isAdmin: isAdmin),
                                        icon: const Icon(Icons.edit_rounded, size: 16),
                                        label: Text(isAdmin ? 'Edit Tema, Logo & Diskon' : 'Atur Diskon'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),

                // TAB 2: IN-APP UPDATE
                ListView(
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
                                  labelText: 'URL File APK (Supabase Storage / Direct Link)',
                                  hintText: 'https://.../app-release.apk',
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
