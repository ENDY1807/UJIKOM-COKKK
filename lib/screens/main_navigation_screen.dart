import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/menu_model.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import 'dashboard/dashboard_screen.dart';
import 'order/order_entry_screen.dart';
import 'order/customer_order_flow_screen.dart';
import 'cashier/cashier_screen.dart';
import 'cashier/cashier_order_history_screen.dart';
import 'reference/menu_management_screen.dart';
import 'reports/report_screen.dart';
import 'users/user_management_screen.dart';
import 'subscription/subscription_screen.dart';
import 'profile/profile_screen.dart';
import 'profile/settings_screen.dart';
import 'events/event_management_screen.dart';

class NavDestinationItem {
  final String label;
  final IconData icon;
  final Widget screen;
  const NavDestinationItem({
    required this.label,
    required this.icon,
    required this.screen,
  });
}

class MainNavigationScreen extends StatefulWidget {
  final DatabaseService db;
  final VoidCallback onLogout;

  const MainNavigationScreen({
    super.key,
    required this.db,
    required this.onLogout,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentIndex = 0;
  UserRole? _lastRole;
  bool _isDesktopSidebarVisible = true;
  String? _selectedTableForOrder;
  MenuCategory? _selectedCategoryForOrder;
  String? _searchQueryForOrder;
  String? _autoApplyCouponForOrder;

  void _navigateToTab(
    int index, {
    MenuCategory? category,
    String? searchQuery,
    String? couponCode,
    String? tableNo,
    String? target,
  }) {
    final role = widget.db.currentUser?.role ?? UserRole.pelanggan;
    int targetIndex = index;
    if (target == 'order') {
      if (role == UserRole.waiter) {
        targetIndex = 1;
      } else if (role == UserRole.administrator) {
        targetIndex = 2;
      }
    } else if (target == 'cashier') {
      if (role == UserRole.kasir) {
        targetIndex = 1;
      } else if (role == UserRole.administrator) {
        targetIndex = 3;
      }
    }

    setState(() {
      _currentIndex = targetIndex;
      if (category != null) _selectedCategoryForOrder = category;
      if (searchQuery != null) _searchQueryForOrder = searchQuery;
      if (couponCode != null) _autoApplyCouponForOrder = couponCode;
      if (tableNo != null) _selectedTableForOrder = tableNo;
    });
  }

  List<NavDestinationItem> _getDestinationsForRole(UserRole role) {
    final list = <NavDestinationItem>[];

    // ── KHUSUS ROLE PELANGGAN ──
    // Pelanggan HANYA bisa mengakses Entri Order saja!
    // Tampilan awal mewajibkan Scan QR Meja terlebih dahulu baru bisa memesan hidangan.
    if (role == UserRole.pelanggan) {
      list.add(NavDestinationItem(
        label: context.t('Entri Order', 'Order Entry'),
        icon: Icons.restaurant_menu_rounded,
        screen: CustomerOrderFlowScreen(
          db: widget.db,
          initialTableNo: _selectedTableForOrder,
          onLogout: widget.onLogout,
        ),
      ));
      return list;
    }

    // ── ROLE KASIR ──
    // Kasir memiliki Dashboard untuk memantau denah meja (kosong vs terisi) & proses bayar!
    if (role == UserRole.kasir) {
      list.add(NavDestinationItem(
        label: context.t('Dashboard', 'Dashboard'),
        icon: Icons.dashboard_rounded,
        screen: DashboardScreen(db: widget.db, onNavigateToTab: _navigateToTab),
      ));
      list.add(NavDestinationItem(
        label: context.t('Entri Transaksi', 'Transactions'),
        icon: Icons.point_of_sale_rounded,
        screen: CashierScreen(
          key: ValueKey('cashier-$_selectedTableForOrder'),
          db: widget.db,
          initialTableNo: _selectedTableForOrder,
        ),
      ));
      list.add(NavDestinationItem(
        label: context.t('Riwayat Pesanan', 'Order History'),
        icon: Icons.history_rounded,
        screen: CashierOrderHistoryScreen(db: widget.db),
      ));
      list.add(NavDestinationItem(
        label: context.t('Laporan', 'Reports'),
        icon: Icons.analytics_outlined,
        screen: ReportScreen(db: widget.db),
      ));
      list.add(NavDestinationItem(
        label: context.t('Profil', 'Profile'),
        icon: Icons.person_outline_rounded,
        screen: ProfileScreen(
          db: widget.db,
          onLogout: widget.onLogout,
        ),
      ));
      return list;
    }

    // ── ROLE WAITER ──
    // Waiter memiliki Dashboard untuk visualisasi ketersediaan meja & pilih meja untuk order!
    if (role == UserRole.waiter) {
      list.add(NavDestinationItem(
        label: context.t('Dashboard', 'Dashboard'),
        icon: Icons.dashboard_rounded,
        screen: DashboardScreen(db: widget.db, onNavigateToTab: _navigateToTab),
      ));
      list.add(NavDestinationItem(
        label: context.t('Entri Order', 'Order Entry'),
        icon: Icons.restaurant_menu_rounded,
        screen: OrderEntryScreen(
          key: ValueKey('order-$_selectedTableForOrder-${_selectedCategoryForOrder?.name}-$_searchQueryForOrder-$_autoApplyCouponForOrder'),
          db: widget.db,
          initialTableNo: _selectedTableForOrder,
          initialCategory: _selectedCategoryForOrder,
          initialSearch: _searchQueryForOrder,
          initialCoupon: _autoApplyCouponForOrder,
          onNavigateToTab: _navigateToTab,
          onOrderSubmitted: () {
            setState(() {
              _selectedTableForOrder = null;
              _selectedCategoryForOrder = null;
              _searchQueryForOrder = null;
              _autoApplyCouponForOrder = null;
            });
          },
        ),
      ));
      list.add(NavDestinationItem(
        label: context.t('Riwayat Pesanan', 'Order History'),
        icon: Icons.history_rounded,
        screen: CashierOrderHistoryScreen(db: widget.db),
      ));
      list.add(NavDestinationItem(
        label: context.t('Laporan', 'Reports'),
        icon: Icons.analytics_outlined,
        screen: ReportScreen(db: widget.db),
      ));
      list.add(NavDestinationItem(
        label: context.t('Profil', 'Profile'),
        icon: Icons.person_outline_rounded,
        screen: ProfileScreen(
          db: widget.db,
          onLogout: widget.onLogout,
        ),
      ));
      return list;
    }

    // ── ROLE OWNER ──
    // Saat membuka aplikasi, Owner LANGSUNG terbuka menu Laporan!
    if (role == UserRole.owner) {
      list.add(NavDestinationItem(
        label: context.t('Laporan', 'Reports'),
        icon: Icons.analytics_outlined,
        screen: ReportScreen(db: widget.db),
      ));
      list.add(NavDestinationItem(
        label: context.t('Riwayat Pesanan', 'Order History'),
        icon: Icons.history_rounded,
        screen: CashierOrderHistoryScreen(db: widget.db),
      ));
      list.add(NavDestinationItem(
        label: context.t('Berlangganan', 'Subscriptions'),
        icon: Icons.card_membership_rounded,
        screen: SubscriptionScreen(db: widget.db),
      ));
      list.add(NavDestinationItem(
        label: context.t('Profil', 'Profile'),
        icon: Icons.person_outline_rounded,
        screen: ProfileScreen(
          db: widget.db,
          onLogout: widget.onLogout,
        ),
      ));
      return list;
    }

    // ── ROLE ADMINISTRATOR (Level 1 UKK 2134) ──
    list.add(NavDestinationItem(
      label: context.t('Dashboard', 'Dashboard'),
      icon: Icons.dashboard_rounded,
      screen: DashboardScreen(db: widget.db, onNavigateToTab: _navigateToTab),
    ));

    list.add(NavDestinationItem(
      label: context.t('Entri Referensi', 'References'),
      icon: Icons.inventory_2_outlined,
      screen: MenuManagementScreen(db: widget.db),
    ));

    list.add(NavDestinationItem(
      label: context.t('Entri Order', 'Order Entry'),
      icon: Icons.restaurant_menu_rounded,
      screen: OrderEntryScreen(
        key: ValueKey('order-$_selectedTableForOrder-${_selectedCategoryForOrder?.name}-$_searchQueryForOrder-$_autoApplyCouponForOrder'),
        db: widget.db,
        initialTableNo: _selectedTableForOrder,
        initialCategory: _selectedCategoryForOrder,
        initialSearch: _searchQueryForOrder,
        initialCoupon: _autoApplyCouponForOrder,
        onNavigateToTab: _navigateToTab,
        onOrderSubmitted: () {
          setState(() {
            _selectedTableForOrder = null;
            _selectedCategoryForOrder = null;
            _searchQueryForOrder = null;
            _autoApplyCouponForOrder = null;
          });
        },
      ),
    ));

    list.add(NavDestinationItem(
      label: context.t('Entri Transaksi', 'Transactions'),
      icon: Icons.point_of_sale_rounded,
      screen: CashierScreen(
        key: ValueKey('cashier-$_selectedTableForOrder'),
        db: widget.db,
        initialTableNo: _selectedTableForOrder,
      ),
    ));

    list.add(NavDestinationItem(
      label: context.t('Riwayat Pesanan', 'Order History'),
      icon: Icons.history_rounded,
      screen: CashierOrderHistoryScreen(db: widget.db),
    ));

    list.add(NavDestinationItem(
      label: context.t('Laporan', 'Reports'),
      icon: Icons.analytics_outlined,
      screen: ReportScreen(db: widget.db),
    ));

    list.add(NavDestinationItem(
      label: context.t('Registrasi User', 'Registration'),
      icon: Icons.people_outline,
      screen: UserManagementScreen(db: widget.db),
    ));

    list.add(NavDestinationItem(
      label: context.t('Berlangganan', 'Subscriptions'),
      icon: Icons.card_membership_rounded,
      screen: SubscriptionScreen(db: widget.db),
    ));

    list.add(NavDestinationItem(
      label: context.t('Update Aplikasi', 'App Update'),
      icon: Icons.system_update_rounded,
      screen: EventManagementScreen(db: widget.db),
    ));

    list.add(NavDestinationItem(
      label: context.t('Profil', 'Profile'),
      icon: Icons.person_outline_rounded,
      screen: ProfileScreen(
        db: widget.db,
        onLogout: widget.onLogout,
      ),
    ));

    return list;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = widget.db.currentUser;
    final role = currentUser?.role ?? UserRole.pelanggan;

    // Reset currentIndex ke 0 saat role berganti agar screen utama role langsung aktif
    if (_lastRole != role) {
      _lastRole = role;
      _currentIndex = 0;
    }

    final destinations = _getDestinationsForRole(role);

    // Guard index bounds
    if (_currentIndex >= destinations.length) {
      _currentIndex = 0;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (_scaffoldKey.currentState?.isDrawerOpen == true) {
              _scaffoldKey.currentState?.closeDrawer();
              return;
            }
            if (_currentIndex != 0) {
              setState(() => _currentIndex = 0);
              return;
            }
          },
          child: Scaffold(
            key: _scaffoldKey,
          drawer: role == UserRole.pelanggan ? null : _buildDrawer(currentUser, role, destinations),
          appBar: AppBar(
            backgroundColor: context.surfaceCard,
            elevation: 0.5,
            titleSpacing: role == UserRole.pelanggan ? 16 : 0,
            leading: role == UserRole.pelanggan
                ? null
                : IconButton(
                    icon: Icon(Icons.menu_rounded, color: context.textPrimary, size: 24),
                    tooltip: 'Menu Sidebar',
                    onPressed: () {
                      if (!isDesktop) {
                        if (_scaffoldKey.currentState?.isDrawerOpen == true) {
                          _scaffoldKey.currentState?.closeDrawer();
                        } else {
                          _scaffoldKey.currentState?.openDrawer();
                        }
                      } else {
                        setState(() {
                          _isDesktopSidebarVisible = !_isDesktopSidebarVisible;
                        });
                      }
                    },
                  ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFEA580C).withValues(alpha: 0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/Rasantara Cloche App Icon.png',
                    fit: BoxFit.contain,
                    errorBuilder: (c, e, s) => const Icon(Icons.restaurant_rounded, color: Color(0xFFEA580C), size: 18),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    role == UserRole.pelanggan ? 'Rasantara' : 'Rasantara',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -0.3, color: context.textPrimary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              if (role != UserRole.pelanggan)
                IconButton(
                  icon: const Icon(Icons.settings_outlined, color: AppTheme.textMuted, size: 20),
                  tooltip: 'Pengaturan Aplikasi',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SettingsScreen(db: widget.db)),
                    );
                  },
                ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626), size: 18),
                tooltip: 'Keluar dari Akun',
                onPressed: () => _confirmLogout(context),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: (isDesktop && role != UserRole.pelanggan)
              ? Row(
                  children: [
                    // Desktop Sidebar Navigation
                    if (_isDesktopSidebarVisible)
                      Container(
                        width: 220,
                        decoration: BoxDecoration(
                          color: context.surfaceCard,
                          border: Border(right: BorderSide(color: context.borderSubtle)),
                        ),
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          Expanded(
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              itemCount: destinations.length,
                              separatorBuilder: (context, index) => const SizedBox(height: 4),
                              itemBuilder: (context, index) {
                                final item = destinations[index];
                                final isSelected = _currentIndex == index;

                                return InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => setState(() => _currentIndex = index),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFFEA580C).withValues(alpha: 0.1)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          item.icon,
                                          size: 20,
                                          color: isSelected ? const Color(0xFFEA580C) : AppTheme.textMuted,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            item.label,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                              color: isSelected ? const Color(0xFFEA580C) : context.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: destinations[_currentIndex].screen,
                    ),
                  ],
                )
              : destinations[_currentIndex].screen,

          // ─── BOTTOM NAVBAR TAMPILAN MOBILE: KHUSUS STAFF ───
          bottomNavigationBar: (role != UserRole.pelanggan && !isDesktop)
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildFloatingOrderTracker(context, currentUser),
                    _buildCraftedBottomNav(context, currentUser, role, destinations),
                  ],
                )
              : null,
          ),
        );
      },
    );
  }

  /// Floating pill bar Pantau Pesanan (dinonaktifkan agar pantau pesanan spesifik per meja yang diklik)
  Widget _buildFloatingOrderTracker(BuildContext context, UserModel? currentUser) {
    return const SizedBox.shrink();
  }

  /// Navbar Mobile Human-Crafted (Anti-Slop Design):
  /// - Bersih, terstruktur kokoh di bagian bawah dengan hairline border 1px
  /// - Tombol PINDAI terintegrasi elegan di tengah tanpa bayangan neon atau orbs mengambang
  /// - Navigasi 100% fungsional, rasio sentuh ramah jari (accessible touch target)
  Widget _buildCraftedBottomNav(
    BuildContext context,
    UserModel? currentUser,
    UserRole role,
    List<NavDestinationItem> destinations,
  ) {

    // Tampilkan destinasi sesuai role yang aktif (maksimal 5 tab di mobile)
    final displayDestinations = destinations.length <= 5
        ? destinations
        : destinations.sublist(0, 5);

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceCard,
        border: Border(
          top: BorderSide(color: context.borderSubtle, width: 1.0),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: displayDestinations.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final isSelected = _currentIndex == idx;
              final shortLabel = item.label.split(' & ').first.split(' / ').first;

              return Expanded(
                child: _buildNavItem(
                  icon: item.icon,
                  activeIcon: item.icon,
                  label: shortLabel,
                  isSelected: isSelected,
                  onTap: () => setState(() => _currentIndex = idx),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    const activeColor = Color(0xFFEA580C);
    const inactiveColor = Color(0xFF64748B);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              decoration: BoxDecoration(
                color: isSelected
                    ? (context.isDarkMode
                        ? const Color(0xFF7C2D12).withValues(alpha: 0.4)
                        : const Color(0xFFFFF7ED))
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isSelected ? activeIcon : icon,
                size: 20,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(
    UserModel? currentUser,
    UserRole role,
    List<NavDestinationItem> destinations,
  ) {
    return Drawer(
      backgroundColor: context.surfaceCard,
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: context.isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFFFF7ED),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFEA580C).withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/Rasantara Cloche App Icon.png',
                    fit: BoxFit.contain,
                    errorBuilder: (c, e, s) => const Icon(Icons.restaurant_rounded, color: Color(0xFFEA580C), size: 26),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Rasantara',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: -0.4, color: context.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Autentik Cita Rasa Nusantara',
                        style: TextStyle(fontSize: 11, color: context.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEA580C).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFEA580C).withValues(alpha: 0.2)),
                        ),
                        child: Text(
                          role == UserRole.pelanggan && (currentUser?.username.isNotEmpty ?? false) && currentUser?.username != 'pelanggan'
                              ? '@${currentUser!.username}'
                              : role.label,
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFFEA580C)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: destinations.length,
              separatorBuilder: (context, index) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final item = destinations[index];
                final isSelected = _currentIndex == index;
                return ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  tileColor: isSelected ? const Color(0xFFEA580C).withValues(alpha: 0.1) : Colors.transparent,
                  leading: Icon(
                    item.icon,
                    color: isSelected ? const Color(0xFFEA580C) : AppTheme.textMuted,
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? const Color(0xFFEA580C) : context.textPrimary,
                    ),
                  ),
                  onTap: () {
                    setState(() => _currentIndex = index);
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
          ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            leading: const Icon(Icons.settings_outlined, color: AppTheme.textMuted),
            title: Text(context.t('Pengaturan Aplikasi', 'App Settings'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.textPrimary)),
            onTap: () {
              Navigator.of(context).pop();
              Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(db: widget.db)));
            },
          ),
          const Divider(color: AppTheme.borderSubtle),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFEE2E2),
                foregroundColor: const Color(0xFFDC2626),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626), size: 18),
              label: Text(
                context.t('Keluar dari Akun', 'Log Out'),
                style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                _confirmLogout(context);
              },
            ),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.logout_rounded, color: Color(0xFFDC2626), size: 22),
            const SizedBox(width: 8),
            Text(context.t('Konfirmasi Keluar', 'Confirm Logout'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          context.t(
            'Apakah Anda yakin ingin keluar dari sesi akun Rasantara?',
            'Are you sure you want to log out of your Rasantara session?',
          ),
          style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.t('Batal', 'Cancel'), style: const TextStyle(color: Color(0xFF64748B))),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.db.logout();
              widget.onLogout();
            },
            child: Text(context.t('Ya, Keluar', 'Yes, Log Out')),
          ),
        ],
      ),
    );
  }
}
