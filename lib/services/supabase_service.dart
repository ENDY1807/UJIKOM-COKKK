import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import '../models/menu_model.dart';
import '../models/table_model.dart';
import '../models/order_model.dart';
import '../models/transaction_model.dart';
import '../models/payment_method_model.dart';
import '../models/user_address_model.dart';
import '../models/app_event_model.dart';
import '../models/app_release_model.dart';
import 'supabase_config.dart';

/// Service untuk mengelola interaksi langsung dengan Supabase PostgreSQL & Auth.
/// Mendukung kompatibilitas penamaan tabel: 'user' / 'tb_user', 'masakan' / 'tb_masakan', dsb.
class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  bool get isInitialized {
    try {
      return Supabase.instance.isInitialized;
    } catch (_) {
      return false;
    }
  }

  SupabaseClient? get clientSafe {
    try {
      if (isInitialized) {
        return Supabase.instance.client;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  SupabaseClient get client => Supabase.instance.client;

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  // Nama tabel di database Supabase (Standar tabel Rasantara menggunakan prefix tb_)
  String _userTable = 'tb_user';
  String get userTableName => _userTable;
  String _menuTable = 'tb_masakan';
  String _orderTable = 'tb_order';
  String _detailOrderTable = 'tb_detail_order';
  String _transaksiTable = 'tb_transaksi';

  /// Inisialisasi client Supabase
  Future<bool> initialize() async {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
      _isConnected = await checkConnection();
      return _isConnected;
    } catch (e) {
      debugPrint('[SupabaseService] Init error: $e');
      _isConnected = false;
      return false;
    }
  }

  /// Cek koneksi ke database Supabase dan verifikasi tabel aktif
  Future<bool> checkConnection() async {
    try {
      final c = clientSafe;
      if (c == null) {
        _isConnected = false;
        return false;
      }

      // Deteksi tabel tb_user (fallback ke 'user' jika ada database lama)
      try {
        await c.from('tb_user').select('id_user').limit(1);
        _userTable = 'tb_user';
      } catch (_) {
        try {
          await c.from('user').select('id_user').limit(1);
          _userTable = 'user';
        } catch (_) {}
      }

      // Deteksi tabel tb_masakan (fallback ke 'masakan')
      try {
        await c.from('tb_masakan').select('id_masakan').limit(1);
        _menuTable = 'tb_masakan';
      } catch (_) {
        try {
          await c.from('masakan').select('id_masakan').limit(1);
          _menuTable = 'masakan';
        } catch (_) {}
      }

      // Deteksi tabel tb_order (fallback ke 'order')
      try {
        await c.from('tb_order').select('id_order').limit(1);
        _orderTable = 'tb_order';
      } catch (_) {
        try {
          await c.from('order').select('id_order').limit(1);
          _orderTable = 'order';
        } catch (_) {}
      }

      // Deteksi tb_detail_order (fallback ke 'detail_order')
      try {
        await c.from('tb_detail_order').select('id_detail_order').limit(1);
        _detailOrderTable = 'tb_detail_order';
      } catch (_) {
        try {
          await c.from('detail_order').select('id_detail_order').limit(1);
          _detailOrderTable = 'detail_order';
        } catch (_) {}
      }

      // Deteksi tb_transaksi (fallback ke 'transaksi')
      try {
        await c.from('tb_transaksi').select('id_transaksi').limit(1);
        _transaksiTable = 'tb_transaksi';
      } catch (_) {
        try {
          await c.from('transaksi').select('id_transaksi').limit(1);
          _transaksiTable = 'transaksi';
        } catch (_) {}
      }

      _isConnected = true;
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] Check connection failed: $e');
      _isConnected = false;
      return false;
    }
  }

  // ============================================================
  // GOOGLE OAUTH & GOOGLE SIGN-IN
  // ============================================================

  /// 1. Login menggunakan Supabase OAuth Browser Flow
  Future<bool> signInWithGoogleOAuth({String? customRedirect}) async {
    try {
      final defaultRedirect = kIsWeb
          ? null
          : (defaultTargetPlatform == TargetPlatform.android ||
                  defaultTargetPlatform == TargetPlatform.iOS
              ? SupabaseConfig.redirectUrl
              : 'http://localhost:3000');
      return await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: customRedirect ?? defaultRedirect,
      );
    } catch (e) {
      debugPrint('[SupabaseService] signInWithGoogleOAuth error: $e');
      rethrow;
    }
  }

  /// 2. Eksekusi Stored Procedure atau Upsert ke tabel user
  Future<UserModel?> loginWithGoogleRpc({
    required String googleUid,
    required String googleEmail,
    required String displayName,
    String? photoUrl,
  }) async {
    try {
      // Coba panggil RPC jika tersedia
      try {
        final res = await client.rpc('sp_google_login', params: {
          'p_google_uid': googleUid,
          'p_google_email': googleEmail,
          'p_display_name': displayName,
          'p_photo_url': photoUrl,
        });

        if (res != null) {
          if (res is List && res.isNotEmpty) {
            return UserModel.fromMap(res.first as Map<String, dynamic>);
          } else if (res is Map<String, dynamic>) {
            return UserModel.fromMap(res);
          }
        }
      } catch (_) {
        // RPC belum dipasang, gunakan direct query ke tabel user
      }

      return await _fallbackGoogleLogin(
        googleUid: googleUid,
        googleEmail: googleEmail,
        displayName: displayName,
        photoUrl: photoUrl,
      );
    } catch (e) {
      debugPrint('[SupabaseService] loginWithGoogleRpc error: $e');
      return null;
    }
  }

  Future<UserModel?> _fallbackGoogleLogin({
    required String googleUid,
    required String googleEmail,
    required String displayName,
    String? photoUrl,
  }) async {
    try {
      // 1. Cek user berdasarkan google_uid, google_email, atau username
      final cleanUsername = googleEmail.split('@').first.toLowerCase();
      final existing = await client
          .from(_userTable)
          .select('*')
          .or('google_email.eq.$googleEmail,google_uid.eq.$googleUid,username.eq.$cleanUsername')
          .maybeSingle();

      if (existing != null) {
        final existingId = existing['id_user'];
        // Tautkan data Google ke akun yang sudah ada (menjaga hak akses role yang ada)
        try {
          final updated = await client.from(_userTable).update({
            'google_uid': googleUid,
            'google_email': googleEmail,
            'google_photo': photoUrl,
            'auth_provider': 'both',
          }).eq('id_user', existingId).select('*').single();
          return UserModel.fromMap(updated);
        } catch (_) {
          try {
            final updated = await client.from(_userTable).update({
              'google_uid': googleUid,
              'google_email': googleEmail,
            }).eq('id_user', existingId).select('*').single();
            return UserModel.fromMap(updated);
          } catch (_) {
            return UserModel.fromMap(existing);
          }
        }
      }

      // 2. User baru: Daftarkan sebagai Pelanggan (id_level = 5) ke Supabase
      final newUserData = {
        'username': cleanUsername,
        'nama_user': displayName.isNotEmpty ? displayName : 'Pengguna Google',
        'password': 'google_oauth_verified',
        'id_level': 5,
        'google_email': googleEmail,
        'google_uid': googleUid,
        'google_photo': photoUrl,
        'auth_provider': 'google',
      };

      try {
        final inserted = await client
            .from(_userTable)
            .insert(newUserData)
            .select('*')
            .single();
        return UserModel.fromMap(inserted);
      } catch (insertErr) {
        debugPrint('[SupabaseService] Full insert error: $insertErr, attempting fallback insert');
        // Fallback 1: Coba dengan kolom standar tanpa foto & auth_provider
        final minimalData = <String, dynamic>{
          'username': cleanUsername,
          'nama_user': displayName.isNotEmpty ? displayName : 'Pengguna Google',
          'password': 'google_oauth_verified',
          'id_level': 5,
          'google_email': googleEmail,
          'google_uid': googleUid,
        };
        try {
          final inserted = await client.from(_userTable).insert(minimalData).select('*').single();
          return UserModel.fromMap(inserted);
        } catch (_) {
          // Fallback 2: Jika nama kolom email adalah 'email' bukan 'google_email'
          minimalData.remove('google_email');
          minimalData['email'] = googleEmail;
          try {
            final inserted = await client.from(_userTable).insert(minimalData).select('*').single();
            return UserModel.fromMap(inserted);
          } catch (_) {
            // Fallback 3: Kolom inti
            final coreData = <String, dynamic>{
              'username': cleanUsername,
              'nama_user': displayName.isNotEmpty ? displayName : 'Pengguna Google',
              'password': 'google_oauth_verified',
              'id_level': 5,
            };
            final inserted = await client.from(_userTable).insert(coreData).select('*').single();
            return UserModel.fromMap(inserted);
          }
        }
      }
    } catch (e) {
      debugPrint('[SupabaseService] _fallbackGoogleLogin error: $e');
      return null;
    }
  }

  // ============================================================
  // CRUD USERS (tabel user / tb_user)
  // ============================================================

  Future<List<UserModel>> fetchUsers() async {
    try {
      final res = await client.from(_userTable).select('*').order('id_user');
      return (res as List).map((map) => UserModel.fromMap(map)).toList();
    } catch (e) {
      debugPrint('[SupabaseService] fetchUsers error: $e');
      return [];
    }
  }

  Future<UserModel?> insertUser(UserModel user) async {
    try {
      final data = {
        'username': user.username,
        'password': user.password,
        'nama_user': user.namaUser,
        'id_level': user.role.id,
        'email': user.displayEmail,
        'phone_number': user.phoneNumber,
        'is_subscribed': user.isSubscribed,
        'is_configured': true,
      };
      try {
        final res = await client.from(_userTable).insert(data).select().single();
        final mapped = UserModel.fromMap(res);
        return mapped.copyWith(
          isSubscribed: user.isSubscribed || mapped.isSubscribed,
          phoneNumber: user.phoneNumber.isNotEmpty ? user.phoneNumber : mapped.phoneNumber,
        );
      } catch (_) {
        // Fallback jika nama kolom adalah google_email bukan email
        final dataGoogleEmail = {
          'username': user.username,
          'password': user.password,
          'nama_user': user.namaUser,
          'id_level': user.role.id,
          'google_email': user.displayEmail,
          'phone_number': user.phoneNumber,
          'is_subscribed': user.isSubscribed,
          'is_configured': true,
        };
        try {
          final res = await client.from(_userTable).insert(dataGoogleEmail).select().single();
          final mapped = UserModel.fromMap(res);
          return mapped.copyWith(
            isSubscribed: user.isSubscribed || mapped.isSubscribed,
            phoneNumber: user.phoneNumber.isNotEmpty ? user.phoneNumber : mapped.phoneNumber,
          );
        } catch (_) {
          // Fallback tanpa kolom email tapi tetap menyertakan data utama
          final coreData = {
            'username': user.username,
            'password': user.password,
            'nama_user': user.namaUser,
            'id_level': user.role.id,
            'is_subscribed': user.isSubscribed,
            'phone_number': user.phoneNumber,
          };
          try {
            final res = await client.from(_userTable).insert(coreData).select().single();
            final mapped = UserModel.fromMap(res);
            return mapped.copyWith(
              isSubscribed: user.isSubscribed || mapped.isSubscribed,
              phoneNumber: user.phoneNumber.isNotEmpty ? user.phoneNumber : mapped.phoneNumber,
            );
          } catch (_) {
            final basicData = {
              'username': user.username,
              'password': user.password,
              'nama_user': user.namaUser,
              'id_level': user.role.id,
            };
            final res = await client.from(_userTable).insert(basicData).select().single();
            final mapped = UserModel.fromMap(res);
            return mapped.copyWith(
              isSubscribed: user.isSubscribed,
              phoneNumber: user.phoneNumber,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('[SupabaseService] insertUser error: $e');
      return null;
    }
  }

  Future<bool> updateUser(UserModel user) async {
    try {
      final data = <String, dynamic>{
        'nama_user': user.namaUser,
        'username': user.username,
        'id_level': user.role.id,
        'phone_number': user.phoneNumber,
        'is_two_factor_enabled': user.isTwoFactorEnabled,
        'is_subscribed': user.isSubscribed,
      };
      if (user.password.isNotEmpty) {
        data['password'] = user.password;
      }
      if (user.fotoProfil != null && user.fotoProfil!.isNotEmpty) {
        data['foto_profil'] = user.fotoProfil;
      }
      await client.from(_userTable).update(data).eq('id_user', user.idUser);
      return true;
    } catch (e) {
      // Fallback jika kolom baru belum dimigrasi di server cloud
      try {
        final fallbackData = <String, dynamic>{
          'nama_user': user.namaUser,
          'id_level': user.role.id,
          'is_subscribed': user.isSubscribed,
        };
        if (user.password.isNotEmpty) fallbackData['password'] = user.password;
        await client.from(_userTable).update(fallbackData).eq('id_user', user.idUser);
        return true;
      } catch (fallbackErr) {
        try {
          final minimalData = <String, dynamic>{
            'nama_user': user.namaUser,
            'id_level': user.role.id,
          };
          if (user.password.isNotEmpty) minimalData['password'] = user.password;
          await client.from(_userTable).update(minimalData).eq('id_user', user.idUser);
          return true;
        } catch (_) {
          debugPrint('[SupabaseService] updateUser error: $fallbackErr');
          return false;
        }
      }
    }
  }

  Future<bool> updateUserSubscription(int idUser, bool isSubscribed) async {
    try {
      await client.from(_userTable).update({'is_subscribed': isSubscribed}).eq('id_user', idUser);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] updateUserSubscription error: $e');
      return false;
    }
  }

  Future<bool> deleteUser(int idUser) async {
    try {
      await client.from(_userTable).delete().eq('id_user', idUser);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] deleteUser error: $e');
      return false;
    }
  }

  // ============================================================
  // CRUD MENUS (tabel masakan / tb_masakan)
  // ============================================================

  Future<List<MenuModel>> fetchMenus() async {
    try {
      final res = await client.from(_menuTable).select('*').order('id_masakan');
      return (res as List).map((map) => MenuModel.fromMap(map)).toList();
    } catch (e) {
      debugPrint('[SupabaseService] fetchMenus error: $e');
      return [];
    }
  }

  Future<MenuModel?> insertMenu(MenuModel menu) async {
    try {
      final data = {
        'nama_masakan': menu.namaMasakan,
        'kategori': menu.kategori.dbValue,
        'harga': menu.harga,
        'status_masakan': menu.status.label,
        'deskripsi': menu.deskripsi,
        if (menu.gambarUrl.isNotEmpty) 'gambar_url': menu.gambarUrl,
      };
      final res = await client.from(_menuTable).insert(data).select().single();
      return MenuModel.fromMap(res);
    } catch (e) {
      debugPrint('[SupabaseService] insertMenu error: $e');
      return null;
    }
  }

  Future<bool> updateMenu(MenuModel menu) async {
    try {
      await client.from(_menuTable).update({
        'nama_masakan': menu.namaMasakan,
        'kategori': menu.kategori.dbValue,
        'harga': menu.harga,
        'status_masakan': menu.status.label,
        'deskripsi': menu.deskripsi,
        if (menu.gambarUrl.isNotEmpty) 'gambar_url': menu.gambarUrl,
      }).eq('id_masakan', menu.idMasakan);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] updateMenu error: $e');
      return false;
    }
  }

  Future<bool> deleteMenu(int idMasakan) async {
    try {
      await client.from(_menuTable).delete().eq('id_masakan', idMasakan);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] deleteMenu error: $e');
      return false;
    }
  }

  // ============================================================
  // TABLES (tb_meja / meja)
  // ============================================================

  Future<List<TableModel>> fetchTables() async {
    try {
      final res = await client.from('tb_meja').select('*').order('id_meja');
      return (res as List).map((map) => TableModel.fromMap(map)).toList();
    } catch (_) {
      try {
        final res = await client.from('meja').select('*').order('id_meja');
        return (res as List).map((map) => TableModel.fromMap(map)).toList();
      } catch (_) {
        return [];
      }
    }
  }

  Future<void> insertTable(TableModel table) async {
    try {
      await client.from('tb_meja').insert(table.toMap());
    } catch (_) {
      try {
        await client.from('meja').insert(table.toMap());
      } catch (_) {}
    }
  }

  Future<void> updateTable(TableModel table) async {
    try {
      await client.from('tb_meja').update(table.toMap()).eq('id_meja', table.idMeja);
    } catch (_) {
      try {
        await client.from('meja').update(table.toMap()).eq('id_meja', table.idMeja);
      } catch (_) {}
    }
  }

  Future<void> deleteTable(int idMeja) async {
    try {
      await client.from('tb_meja').delete().eq('id_meja', idMeja);
    } catch (_) {
      try {
        await client.from('meja').delete().eq('id_meja', idMeja);
      } catch (_) {}
    }
  }

  // ============================================================
  // CRUD ORDERS (order / tb_order & detail_order / tb_detail_order)
  // ============================================================

  Future<List<OrderModel>> fetchOrders(
    List<MenuModel> availableMenus,
    List<UserModel> availableUsers,
  ) async {
    try {
      final ordersRes = await client
          .from(_orderTable)
          .select('*')
          .order('id_order', ascending: false);

      // Ambil seluruh detail order dalam 1 batch query cepat (menghilangkan latensi N+1)
      List detailsRes = [];
      try {
        detailsRes = await client
            .from(_detailOrderTable)
            .select('*');
      } catch (de) {
        debugPrint('[SupabaseService] fetch detail_order batch error: $de');
      }

      final Map<int, List<dynamic>> detailsByOrder = {};
      for (final d in detailsRes) {
        final oId = d['id_order'] is int
            ? d['id_order'] as int
            : int.tryParse('${d['id_order']}') ?? 0;
        detailsByOrder.putIfAbsent(oId, () => []).add(d);
      }

      final List<OrderModel> result = [];
      for (final oMap in ordersRes as List) {
        final orderId = oMap['id_order'] is int
            ? oMap['id_order'] as int
            : int.tryParse('${oMap['id_order']}') ?? 0;

        List orderDetails = detailsByOrder[orderId] ?? [];
        if (orderDetails.isEmpty && detailsRes.isEmpty) {
          // Fallback jika batch query diblokir RLS atau gagal
          try {
            orderDetails = await client
                .from(_detailOrderTable)
                .select('*')
                .eq('id_order', orderId);
          } catch (_) {}
        }

        final items = <OrderItemModel>[];
        for (final dMap in orderDetails) {
          final idMasakan = dMap['id_masakan'] is int
              ? dMap['id_masakan'] as int
              : int.tryParse('${dMap['id_masakan']}') ?? 0;

          final menu = availableMenus.firstWhere(
            (m) => m.idMasakan == idMasakan,
            orElse: () => MenuModel(
              idMasakan: idMasakan,
              namaMasakan: 'Menu #$idMasakan',
              kategori: MenuCategory.makanan,
              harga: ((dMap['subtotal'] is num ? (dMap['subtotal'] as num).toInt() : int.tryParse('${dMap['subtotal']}') ?? 0)) ~/
                  ((dMap['jumlah'] is num ? (dMap['jumlah'] as num).toInt() : int.tryParse('${dMap['jumlah']}') ?? 1)),
            ),
          );
          items.add(OrderItemModel.fromMap(dMap, menu));
        }

        final idUser = oMap['id_user'] is int
            ? oMap['id_user'] as int
            : int.tryParse('${oMap['id_user']}') ?? 0;

        final user = availableUsers.firstWhere(
          (u) => u.idUser == idUser,
          orElse: () => UserModel(
            idUser: idUser,
            username: 'staff',
            password: '',
            namaUser: 'Staff Restoran',
            role: UserRole.waiter,
          ),
        );

        result.add(OrderModel.fromMap(
          oMap,
          fallbackUserName: user.namaUser,
          items: items,
        ));
      }
      return result;
    } catch (e) {
      debugPrint('[SupabaseService] fetchOrders error: $e');
      return [];
    }
  }

  Future<OrderModel?> insertOrder(OrderModel order) async {
    try {
      final orderDateStr = DateFormat('yyyy-MM-dd').format(order.tanggal);
      final Map<String, dynamic> orderMap = {
        'no_meja': order.noMeja,
        'tanggal': orderDateStr,
        'created_at': order.tanggal.toUtc().toIso8601String(),
        if (order.idUser > 0) 'id_user': order.idUser,
        'keterangan': order.namaPelanggan.isNotEmpty
            ? 'Pelanggan: ${order.namaPelanggan}${order.keterangan.isNotEmpty ? ' | ${order.keterangan}' : ''}'
            : order.keterangan,
        'status_order': order.status.label,
        'diskon_member': order.diskonMember,
      };

      dynamic insertedOrder;
      try {
        insertedOrder =
            await client.from(_orderTable).insert(orderMap).select().single();
      } catch (err) {
        // Fallback jika id_user tidak ada di database, hilangkan id_user agar foreign key tidak error
        debugPrint('[SupabaseService] insertOrder primary attempt failed: $err. Retrying with id_user null...');
        orderMap.remove('id_user');
        insertedOrder =
            await client.from(_orderTable).insert(orderMap).select().single();
      }

      final newOrderId = insertedOrder['id_order'] is int
          ? insertedOrder['id_order'] as int
          : int.tryParse('${insertedOrder['id_order']}') ?? 0;

      // Insert detail items
      if (order.items.isNotEmpty) {
        final details = order.items.map((item) => {
              'id_order': newOrderId,
              'id_masakan': item.menu.idMasakan,
              'jumlah': item.jumlah,
              'harga_satuan': item.menu.harga,
              'subtotal': item.subtotal,
              'keterangan': item.catatan,
              'status_detail_order': 'Menunggu',
            }).toList();

        await client.from(_detailOrderTable).insert(details);
      }

      DateTime finalDate = order.tanggal;
      if (insertedOrder != null && insertedOrder['created_at'] != null) {
        try {
          finalDate = DateTime.parse(insertedOrder['created_at'].toString()).toLocal();
        } catch (_) {}
      }

      return order.copyWith(idOrder: newOrderId, tanggal: finalDate);
    } catch (e) {
      debugPrint('[SupabaseService] insertOrder error: $e');
      return null;
    }
  }

  Future<bool> updateOrderStatus(int idOrder, OrderStatus status) async {
    try {
      await client
          .from(_orderTable)
          .update({'status_order': status.label})
          .eq('id_order', idOrder);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] updateOrderStatus error: $e');
      return false;
    }
  }

  Future<bool> updateOrderPaymentStatus(int idOrder, bool isPaid) async {
    try {
      await client
          .from(_orderTable)
          .update({'is_paid': isPaid})
          .eq('id_order', idOrder);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] updateOrderPaymentStatus error: $e');
      return false;
    }
  }

  /// Pindahkan pesanan aktif ke nomor meja baru
  Future<bool> updateOrderTable(int idOrder, String newTableNo) async {
    try {
      await client
          .from(_orderTable)
          .update({'no_meja': newTableNo})
          .eq('id_order', idOrder);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] updateOrderTable error: $e');
      return false;
    }
  }

  /// Tambahkan item hidangan baru ke pesanan aktif yang sudah ada di Supabase
  Future<bool> appendOrderDetails(int idOrder, List<OrderItemModel> newItems) async {
    try {
      if (newItems.isEmpty) return true;
      final details = newItems
          .map((item) => {
                'id_order': idOrder,
                'id_masakan': item.menu.idMasakan,
                'jumlah': item.jumlah,
                'harga_satuan': item.menu.harga,
                'subtotal': item.subtotal,
                'keterangan': item.catatan,
                'status_detail_order': 'Menunggu',
              })
          .toList();
      await client.from(_detailOrderTable).insert(details);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] appendOrderDetails error: $e');
      return false;
    }
  }

  Future<bool> deleteOrder(int idOrder) async {
    try {
      await client.from(_detailOrderTable).delete().eq('id_order', idOrder);
      await client.from(_orderTable).delete().eq('id_order', idOrder);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] deleteOrder error: $e');
      return false;
    }
  }

  // ============================================================
  // CRUD TRANSAKSI (transaksi / tb_transaksi)
  // ============================================================

  Future<List<TransactionModel>> fetchTransactions(
    List<OrderModel> orders,
    List<UserModel> users,
  ) async {
    try {
      dynamic res;
      try {
        res = await client
            .from(_transaksiTable)
            .select('*')
            .order('id_transaksi', ascending: false);
      } catch (e1) {
        final fallbackTbl = _transaksiTable == 'tb_transaksi' ? 'transaksi' : 'tb_transaksi';
        res = await client
            .from(fallbackTbl)
            .select('*')
            .order('id_transaksi', ascending: false);
        _transaksiTable = fallbackTbl;
      }

      final List<TransactionModel> result = [];
      for (final tMap in res as List) {
        final idOrder = tMap['id_order'] is int
            ? tMap['id_order'] as int
            : int.tryParse('${tMap['id_order']}') ?? 0;
        final idUser = tMap['id_user'] is int
            ? tMap['id_user'] as int
            : int.tryParse('${tMap['id_user']}') ?? 0;

        final order = orders.firstWhere(
          (o) => o.idOrder == idOrder,
          orElse: () => OrderModel(
            idOrder: idOrder,
            noMeja: 'Meja -',
            namaPelanggan: 'Pelanggan',
            tanggal: DateTime.now(),
            idUser: idUser,
            namaUser: 'Kasir',
            items: [],
          ),
        );

        final kasir = users.firstWhere(
          (u) => u.idUser == idUser,
          orElse: () => UserModel(
            idUser: idUser,
            username: 'kasir',
            password: '',
            namaUser: 'Kasir',
            role: UserRole.kasir,
          ),
        );

        result.add(TransactionModel.fromMap(
          tMap,
          order: order,
          fallbackKasirName: kasir.namaUser,
        ));
      }
      return result;
    } catch (e) {
      debugPrint('[SupabaseService] fetchTransactions error: $e');
      return [];
    }
  }

  Future<TransactionModel?> insertTransaction(TransactionModel trx) async {
    try {
      final trxDateStr = DateFormat('yyyy-MM-dd').format(trx.tanggal);
      final Map<String, dynamic> trxMap = {
        if (trx.idUser > 0) 'id_user': trx.idUser,
        'id_order': trx.order.idOrder,
        'tanggal': trxDateStr,
        'created_at': trx.tanggal.toUtc().toIso8601String(),
        'total_bayar': trx.totalBayar,
        'jumlah_bayar': trx.jumlahBayar,
        'kembalian': trx.kembalian,
        'metode_pembayaran': trx.metodePembayaran,
        'diskon_member': trx.diskonMember,
      };

      dynamic res;
      try {
        res = await client.from(_transaksiTable).insert(trxMap).select().single();
      } catch (err) {
        // Fallback: jika id_user tidak ada atau kolom jumlah_uang dipakai
        debugPrint('[SupabaseService] insertTransaction primary attempt failed: $err. Retrying with fallback...');
        trxMap.remove('id_user');
        try {
          res = await client.from(_transaksiTable).insert(trxMap).select().single();
        } catch (_) {
          trxMap['jumlah_uang'] = trx.jumlahBayar;
          res = await client.from(_transaksiTable).insert(trxMap).select().single();
        }
      }

      final newTrxId = res['id_transaksi'] is int
          ? res['id_transaksi'] as int
          : int.tryParse('${res['id_transaksi']}') ?? 0;

      // Update status order menjadi selesai
      await updateOrderStatus(trx.order.idOrder, OrderStatus.selesai);

      DateTime finalDate = trx.tanggal;
      if (res != null && res['created_at'] != null) {
        try {
          finalDate = DateTime.parse(res['created_at'].toString()).toLocal();
        } catch (_) {}
      }

      return TransactionModel(
        idTransaksi: newTrxId,
        idUser: trx.idUser,
        namaKasir: trx.namaKasir,
        order: trx.order,
        tanggal: finalDate,
        totalBayar: trx.totalBayar,
        jumlahBayar: trx.jumlahBayar,
        kembalian: trx.kembalian,
        metodePembayaran: trx.metodePembayaran,
        diskonMember: trx.diskonMember,
      );
    } catch (e) {
      debugPrint('[SupabaseService] insertTransaction error: $e');
      return null;
    }
  }

  // ============================================================
  // USER PAYMENT METHODS (tb_user_payment_methods)
  // ============================================================

  Future<List<ConnectedPaymentMethod>> fetchUserPaymentMethods(int idUser) async {
    try {
      final res = await client
          .from('tb_user_payment_methods')
          .select('*')
          .eq('id_user', idUser)
          .neq('id', 'CONFIG_DISCOUNT')
          .order('connected_at', ascending: false);
      return (res as List).map((map) => ConnectedPaymentMethod.fromMap(map)).toList();
    } catch (_) {
      return [];
    }
  }

  // ============================================================
  // SYSTEM CONFIG: MEMBER DISCOUNT (tb_user_payment_methods)
  // ============================================================

  /// Mengambil besaran persentase diskon member VIP dari cloud Supabase
  Future<int?> fetchMemberDiscountPercent() async {
    try {
      final res = await client
          .from('tb_user_payment_methods')
          .select('balance, account_number')
          .eq('id', 'CONFIG_DISCOUNT')
          .maybeSingle();

      if (res != null) {
        if (res['balance'] != null) {
          final val = int.tryParse(res['balance'].toString());
          if (val != null && val >= 0 && val <= 100) return val;
        }
        if (res['account_number'] != null) {
          final val = int.tryParse(res['account_number'].toString());
          if (val != null && val >= 0 && val <= 100) return val;
        }
      }
      return null;
    } catch (e) {
      debugPrint('[SupabaseService] fetchMemberDiscountPercent error: $e');
      return null;
    }
  }

  /// Menyimpan besaran persentase diskon member VIP ke cloud Supabase agar tersinkron ke semua perangkat (Owner & Admin)
  Future<bool> saveMemberDiscountPercent(int percent) async {
    try {
      final data = {
        'id': 'CONFIG_DISCOUNT',
        'id_user': 1,
        'provider': 'SYSTEM',
        'account_number': '$percent',
        'account_name': 'MEMBER_DISCOUNT_PERCENT',
        'balance': percent,
        'is_default': false,
        'connected_at': DateTime.now().toIso8601String(),
      };
      await client.from('tb_user_payment_methods').upsert(data);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] saveMemberDiscountPercent error: $e');
      return false;
    }
  }

  Future<bool> saveUserPaymentMethod(int idUser, ConnectedPaymentMethod method) async {
    try {
      await client.from('tb_user_payment_methods').upsert(method.toMap(idUser: idUser));
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] saveUserPaymentMethod error: $e');
      return false;
    }
  }

  Future<bool> deleteUserPaymentMethod(String id) async {
    try {
      await client.from('tb_user_payment_methods').delete().eq('id', id);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] deleteUserPaymentMethod error: $e');
      return false;
    }
  }

  Future<bool> updateUserPaymentMethodBalance(String id, int balance) async {
    try {
      await client.from('tb_user_payment_methods').update({'balance': balance}).eq('id', id);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] updateUserPaymentMethodBalance error: $e');
      return false;
    }
  }

  // ============================================================
  // PAYMENT MUTATIONS (tb_payment_mutasi)
  // ============================================================

  Future<List<PaymentMutation>> fetchPaymentMutations(int idUser, {String? paymentMethodId}) async {
    try {
      var query = client.from('tb_payment_mutasi').select('*').eq('id_user', idUser);
      if (paymentMethodId != null && paymentMethodId.isNotEmpty) {
        query = query.eq('id_payment_method', paymentMethodId);
      }
      final res = await query.order('created_at', ascending: false);
      return (res as List).map((map) => PaymentMutation.fromMap(map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> insertPaymentMutation(PaymentMutation mutasi) async {
    try {
      await client.from('tb_payment_mutasi').insert(mutasi.toMap());
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] insertPaymentMutation error: $e');
      return false;
    }
  }

  // ============================================================
  // USER ADDRESSES (tb_user_address / user_address)
  // ============================================================

  Future<List<UserAddressModel>> fetchUserAddresses(int idUser) async {
    if (!isInitialized) return [];
    try {
      final res = await client
          .from('tb_user_address')
          .select('*')
          .eq('id_user', idUser)
          .order('is_primary', ascending: false)
          .order('created_at', ascending: false);
      return (res as List).map((map) => UserAddressModel.fromMap(map)).toList();
    } catch (_) {
      try {
        final res = await client
            .from('user_address')
            .select('*')
            .eq('id_user', idUser)
            .order('is_primary', ascending: false)
            .order('created_at', ascending: false);
        return (res as List).map((map) => UserAddressModel.fromMap(map)).toList();
      } catch (e) {
        debugPrint('[SupabaseService] fetchUserAddresses error: $e');
        return [];
      }
    }
  }

  Future<UserAddressModel?> insertUserAddress(UserAddressModel address) async {
    if (!isInitialized) return null;
    try {
      final data = address.toMap();
      data.remove('id_alamat');
      final res = await client.from('tb_user_address').insert(data).select().single();
      return UserAddressModel.fromMap(res);
    } catch (_) {
      try {
        final data = address.toMap();
        data.remove('id_alamat');
        final res = await client.from('user_address').insert(data).select().single();
        return UserAddressModel.fromMap(res);
      } catch (e) {
        debugPrint('[SupabaseService] insertUserAddress error: $e');
        return null;
      }
    }
  }

  Future<bool> updateUserAddress(UserAddressModel address) async {
    if (!isInitialized) return false;
    try {
      final data = address.toMap();
      data.remove('id_alamat');
      await client.from('tb_user_address').update(data).eq('id_alamat', address.idAlamat);
      return true;
    } catch (_) {
      try {
        final data = address.toMap();
        data.remove('id_alamat');
        await client.from('user_address').update(data).eq('id_alamat', address.idAlamat);
        return true;
      } catch (e) {
        debugPrint('[SupabaseService] updateUserAddress error: $e');
        return false;
      }
    }
  }

  Future<bool> deleteUserAddress(int idAlamat) async {
    if (!isInitialized) return false;
    try {
      await client.from('tb_user_address').delete().eq('id_alamat', idAlamat);
      return true;
    } catch (_) {
      try {
        await client.from('user_address').delete().eq('id_alamat', idAlamat);
        return true;
      } catch (e) {
        debugPrint('[SupabaseService] deleteUserAddress error: $e');
        return false;
      }
    }
  }

  Future<bool> setPrimaryUserAddress(int idUser, int idAlamat) async {
    if (!isInitialized) return false;
    try {
      await client.from('tb_user_address').update({'is_primary': false}).eq('id_user', idUser);
      await client.from('tb_user_address').update({'is_primary': true}).eq('id_alamat', idAlamat);
      return true;
    } catch (_) {
      try {
        await client.from('user_address').update({'is_primary': false}).eq('id_user', idUser);
        await client.from('user_address').update({'is_primary': true}).eq('id_alamat', idAlamat);
        return true;
      } catch (e) {
        debugPrint('[SupabaseService] setPrimaryUserAddress error: $e');
        return false;
      }
    }
  }

  // ============================================================
  // EVENT TEMA DINAMIS & IN-APP RELEASE
  // ============================================================

  Future<List<AppEventModel>> fetchAppEvents() async {
    if (!isInitialized) return [];
    try {
      final rows = await client
          .from('tb_app_events')
          .select()
          .order('id', ascending: true);
      return (rows as List)
          .map((e) => AppEventModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      debugPrint('[SupabaseService] fetchAppEvents error: $e');
      return [];
    }
  }

  Future<bool> saveAppEvent(AppEventModel event) async {
    if (!isInitialized) return false;
    try {
      final data = event.toMap();
      data['updated_at'] = DateTime.now().toIso8601String();
      await client.from('tb_app_events').upsert(data);
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] saveAppEvent error: $e');
      return false;
    }
  }

  Future<bool> setActiveAppEvent(String? eventId) async {
    if (!isInitialized) return false;
    try {
      await client.from('tb_app_events').update({'is_active': false}).neq('id', '');
      if (eventId != null && eventId.isNotEmpty && eventId != 'default') {
        await client
            .from('tb_app_events')
            .update({
              'is_active': true,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', eventId);
      }
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] setActiveAppEvent error: $e');
      return false;
    }
  }

  Future<AppReleaseModel?> fetchLatestAppRelease() async {
    if (!isInitialized) return null;
    try {
      final row = await client
          .from('tb_app_releases')
          .select()
          .order('version_code', ascending: false)
          .limit(1)
          .maybeSingle();
      if (row == null) return null;
      return AppReleaseModel.fromMap(Map<String, dynamic>.from(row));
    } catch (e) {
      debugPrint('[SupabaseService] fetchLatestAppRelease error: $e');
      return null;
    }
  }

  Future<List<AppReleaseModel>> fetchAppReleases() async {
    if (!isInitialized) return [];
    try {
      final rows = await client
          .from('tb_app_releases')
          .select()
          .order('version_code', ascending: false);
      return (rows as List)
          .map((e) => AppReleaseModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      debugPrint('[SupabaseService] fetchAppReleases error: $e');
      return [];
    }
  }

  Future<bool> publishAppRelease(AppReleaseModel release) async {
    if (!isInitialized) return false;
    try {
      await client.from('tb_app_releases').insert(release.toMap());
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] publishAppRelease error: $e');
      return false;
    }
  }
}
