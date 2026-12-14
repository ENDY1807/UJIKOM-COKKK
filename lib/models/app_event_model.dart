import 'package:flutter/material.dart';

enum EventDiscountType {
  percent('percent', 'Persen (%)'),
  fixed('fixed', 'Nominal (Rp)');

  final String key;
  final String label;
  const EventDiscountType(this.key, this.label);

  static EventDiscountType fromKey(String? key) {
    return EventDiscountType.values.firstWhere(
      (e) => e.key == key,
      orElse: () => EventDiscountType.percent,
    );
  }
}

class AppEventModel {
  final String id;
  final String name;
  final String themeKey;
  final String primaryColorHex;
  final String accentColorHex;
  final String bannerTitle;
  final String bannerSubtitle;
  final String? logoData; // Base64 data URI atau URL gambar dari Supabase
  final EventDiscountType discountType;
  final int discountValue;
  final int minOrder;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isActive;

  const AppEventModel({
    required this.id,
    required this.name,
    required this.themeKey,
    required this.primaryColorHex,
    required this.accentColorHex,
    required this.bannerTitle,
    required this.bannerSubtitle,
    this.logoData,
    this.discountType = EventDiscountType.percent,
    this.discountValue = 0,
    this.minOrder = 0,
    this.startDate,
    this.endDate,
    this.isActive = false,
  });

  Color get primaryColor => _parseHexColor(primaryColorHex, const Color(0xFFEA580C));
  Color get accentColor => _parseHexColor(accentColorHex, const Color(0xFFC2410C));

  bool get hasDiscount => discountValue > 0;

  /// Cek apakah event aktif secara manual atau berada dalam rentang tanggal jadwal.
  bool isCurrentlyActive([DateTime? now]) {
    if (isActive) return true;
    if (startDate != null && endDate != null) {
      final today = now ?? DateTime.now();
      final d = DateTime(today.year, today.month, today.day);
      final s = DateTime(startDate!.year, startDate!.month, startDate!.day);
      final e = DateTime(endDate!.year, endDate!.month, endDate!.day);
      return !d.isBefore(s) && !d.isAfter(e);
    }
    return false;
  }

  int calculateDiscount(int subtotal) {
    if (discountValue <= 0 || subtotal <= 0) return 0;
    if (minOrder > 0 && subtotal < minOrder) return 0;
    if (discountType == EventDiscountType.percent) {
      final pct = discountValue.clamp(0, 100);
      return ((subtotal * pct) / 100).round().clamp(0, subtotal);
    }
    return discountValue.clamp(0, subtotal);
  }

  AppEventModel copyWith({
    String? id,
    String? name,
    String? themeKey,
    String? primaryColorHex,
    String? accentColorHex,
    String? bannerTitle,
    String? bannerSubtitle,
    String? logoData,
    bool clearLogoData = false,
    EventDiscountType? discountType,
    int? discountValue,
    int? minOrder,
    DateTime? startDate,
    DateTime? endDate,
    bool clearDates = false,
    bool? isActive,
  }) {
    return AppEventModel(
      id: id ?? this.id,
      name: name ?? this.name,
      themeKey: themeKey ?? this.themeKey,
      primaryColorHex: primaryColorHex ?? this.primaryColorHex,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      bannerTitle: bannerTitle ?? this.bannerTitle,
      bannerSubtitle: bannerSubtitle ?? this.bannerSubtitle,
      logoData: clearLogoData ? null : (logoData ?? this.logoData),
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      minOrder: minOrder ?? this.minOrder,
      startDate: clearDates ? null : (startDate ?? this.startDate),
      endDate: clearDates ? null : (endDate ?? this.endDate),
      isActive: isActive ?? this.isActive,
    );
  }

  factory AppEventModel.fromMap(Map<String, dynamic> map) {
    return AppEventModel(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? 'Event').toString(),
      themeKey: (map['theme_key'] ?? 'default').toString(),
      primaryColorHex: (map['primary_color_hex'] ?? '#EA580C').toString(),
      accentColorHex: (map['accent_color_hex'] ?? '#C2410C').toString(),
      bannerTitle: (map['banner_title'] ?? '').toString(),
      bannerSubtitle: (map['banner_subtitle'] ?? '').toString(),
      logoData: map['logo_data']?.toString(),
      discountType: EventDiscountType.fromKey(map['discount_type']?.toString()),
      discountValue: int.tryParse((map['discount_value'] ?? 0).toString()) ?? 0,
      minOrder: int.tryParse((map['min_order'] ?? 0).toString()) ?? 0,
      startDate: map['start_date'] != null ? DateTime.tryParse(map['start_date'].toString()) : null,
      endDate: map['end_date'] != null ? DateTime.tryParse(map['end_date'].toString()) : null,
      isActive: map['is_active'] == true || map['is_active'] == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'theme_key': themeKey,
      'primary_color_hex': primaryColorHex,
      'accent_color_hex': accentColorHex,
      'banner_title': bannerTitle,
      'banner_subtitle': bannerSubtitle,
      'logo_data': logoData,
      'discount_type': discountType.key,
      'discount_value': discountValue,
      'min_order': minOrder,
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'is_active': isActive,
    };
  }

  static Color _parseHexColor(String hex, Color fallback) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      if (val != null) return Color(val);
    } else if (clean.length == 8) {
      final val = int.tryParse(clean, radix: 16);
      if (val != null) return Color(val);
    }
    return fallback;
  }

  static List<AppEventModel> defaultPresets() => [
        const AppEventModel(
          id: 'default',
          name: 'Normal (Default Rasantara)',
          themeKey: 'default',
          primaryColorHex: '#EA580C',
          accentColorHex: '#C2410C',
          bannerTitle: 'Rasantara Restoran',
          bannerSubtitle: 'Cita rasa Nusantara terbaik setiap hari',
          discountType: EventDiscountType.percent,
          discountValue: 0,
          minOrder: 0,
          isActive: false,
        ),
        AppEventModel(
          id: 'natal',
          name: 'Natal & Akhir Tahun',
          themeKey: 'natal',
          primaryColorHex: '#B91C1C',
          accentColorHex: '#15803D',
          bannerTitle: 'Selamat Natal & Tahun Baru',
          bannerSubtitle: 'Rayakan kehangatan Natal bersama hidangan spesial Rasantara',
          discountType: EventDiscountType.percent,
          discountValue: 15,
          minOrder: 50000,
          startDate: DateTime(DateTime.now().year, 12, 20),
          endDate: DateTime(DateTime.now().year, 12, 26),
          isActive: false,
        ),
        const AppEventModel(
          id: 'ramadhan',
          name: 'Ramadhan Berkah',
          themeKey: 'ramadhan',
          primaryColorHex: '#15803D',
          accentColorHex: '#D97706',
          bannerTitle: 'Marhaban Ya Ramadhan',
          bannerSubtitle: 'Promo spesial berbuka puasa & sahur bersama keluarga',
          discountType: EventDiscountType.percent,
          discountValue: 15,
          minOrder: 50000,
          isActive: false,
        ),
        AppEventModel(
          id: 'tahun_baru',
          name: 'Tahun Baru',
          themeKey: 'tahun_baru',
          primaryColorHex: '#1D4ED8',
          accentColorHex: '#D97706',
          bannerTitle: 'Selamat Tahun Baru',
          bannerSubtitle: 'Awali tahun baru dengan sajian spesial & promo meriah',
          discountType: EventDiscountType.percent,
          discountValue: 10,
          minOrder: 0,
          startDate: DateTime(DateTime.now().year, 12, 31),
          endDate: DateTime(DateTime.now().year + 1, 1, 2),
          isActive: false,
        ),
        AppEventModel(
          id: 'kemerdekaan',
          name: 'HUT Kemerdekaan RI',
          themeKey: 'kemerdekaan',
          primaryColorHex: '#DC2626',
          accentColorHex: '#991B1B',
          bannerTitle: 'Dirgahayu Republik Indonesia',
          bannerSubtitle: 'Semarak kemerdekaan dengan diskon kuliner Nusantara',
          discountType: EventDiscountType.percent,
          discountValue: 17,
          minOrder: 45000,
          startDate: DateTime(DateTime.now().year, 8, 15),
          endDate: DateTime(DateTime.now().year, 8, 18),
          isActive: false,
        ),
      ];
}
