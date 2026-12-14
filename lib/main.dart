import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/splash_screen.dart';
import 'services/app_update_service.dart';
import 'services/database_service.dart';
import 'services/supabase_config.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';
import 'widgets/app_update_dialog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  // Inisialisasi Supabase SDK
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  } catch (e) {
    debugPrint('[Main] Supabase initialize warning: $e');
  }

  runApp(const KasirRestoranApp());
}

class KasirRestoranApp extends StatefulWidget {
  const KasirRestoranApp({super.key});

  @override
  State<KasirRestoranApp> createState() => _KasirRestoranAppState();
}

class _KasirRestoranAppState extends State<KasirRestoranApp> with WidgetsBindingObserver {
  late final DatabaseService _db;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<AuthState>? _authSub;
  bool _showSplash = true;
  bool _checkedStartupUpdate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _db = DatabaseService();
    _db.addListener(_onDbChange);

    // Dengarkan perubahan sesi autentikasi Supabase (misal return dari Google OAuth Browser)
    _listenSupabaseAuth();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Ketika aplikasi dibuka kembali / kembali ke fokus, sesuaikan data dengan Supabase Cloud
      _db.initSupabase();
    }
  }

  void _listenSupabaseAuth() {
    try {
      if (!SupabaseService().isInitialized) return;
      _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        final session = data.session;
        if (session != null && session.user.id.isNotEmpty) {
          final user = session.user;
          final email = user.email ?? '';
          final meta = user.userMetadata ?? {};
          final name = (meta['full_name'] ?? meta['name'] ?? email.split('@').first).toString();
          final photo = (meta['avatar_url'] ?? meta['picture'])?.toString();

          _db.loginWithGoogleSupabase(
            googleUid: user.id,
            googleEmail: email,
            displayName: name,
            photoUrl: photo,
          );
        }
      });
    } catch (e) {
      debugPrint('[KasirRestoranApp] Auth listener error: $e');
    }
  }

  void _onDbChange() {
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSub?.cancel();
    _db.removeListener(_onDbChange);
    _db.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppLocalization.setLanguage(_db.appLanguage);
    final themeMode = _db.appThemeMode == 'dark'
        ? ThemeMode.dark
        : (_db.appThemeMode == 'light' ? ThemeMode.light : ThemeMode.system);
    final locale = Locale(_db.appLanguage);

    final lightTheme = AppTheme.buildLightTheme(primary: _db.activePrimaryColor);
    final darkTheme = AppTheme.buildDarkTheme(primary: _db.activePrimaryColor);

    if (_showSplash) {
      return MaterialApp(
        title: 'Rasantara',
        debugShowCheckedModeBanner: false,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: themeMode,
        locale: locale,
        home: SplashScreen(
          db: _db,
          onFinish: () {
            setState(() => _showSplash = false);
            _checkAppUpdateOnStartup();
          },
        ),
      );
    }

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Rasantara',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      locale: locale,
      home: _db.currentUser == null
          ? LoginScreen(
              db: _db,
              onLoginSuccess: () => setState(() {}),
            )
          : MainNavigationScreen(
              key: ValueKey('main-nav-${_db.appLanguage}'),
              db: _db,
              onLogout: () => setState(() {}),
            ),
    );
  }

  Future<void> _checkAppUpdateOnStartup() async {
    if (_checkedStartupUpdate) return;
    _checkedStartupUpdate = true;
    try {
      final result = await AppUpdateService.checkForUpdate();
      if (!result.hasUpdate) return;
      await Future.delayed(const Duration(milliseconds: 500));
      final ctx = _navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        await AppUpdateDialog.show(ctx, result: result);
      }
    } catch (e) {
      debugPrint('[KasirRestoranApp] Startup update check error: $e');
    }
  }
}
