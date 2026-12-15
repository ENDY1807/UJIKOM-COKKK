import 'package:flutter/widgets.dart';

enum MenuCategory {
  semua('Semua'),
  paket('Paket Spesial'),
  makanan('Makanan'),
  minuman('Minuman'),
  addon('Camilan & Add-On');

  final String label;
  const MenuCategory(this.label);

  String get dbValue {
    switch (this) {
      case MenuCategory.semua:
        return 'Semua';
      case MenuCategory.makanan:
        return 'Makanan';
      case MenuCategory.paket:
        return 'Paket';
      case MenuCategory.minuman:
        return 'Minuman';
      case MenuCategory.addon:
        return 'Addon';
    }
  }

  String localizedLabel(bool isEnglish) {
    if (!isEnglish) return label;
    switch (this) {
      case MenuCategory.semua:
        return 'All';
      case MenuCategory.paket:
        return 'Special Combos';
      case MenuCategory.makanan:
        return 'Food';
      case MenuCategory.minuman:
        return 'Drinks';
      case MenuCategory.addon:
        return 'Snacks & Extras';
    }
  }

  static MenuCategory fromString(String val) {
    final v = val.trim().toLowerCase();
    if (v.contains('paket')) return MenuCategory.paket;
    if (v.contains('minum') || v.contains('drink') || v.contains('beverage')) return MenuCategory.minuman;
    if (v.contains('addon') || v.contains('add-on') || v.contains('snack') || v.contains('camilan') || v.contains('ekstra')) return MenuCategory.addon;
    if (v.contains('makan') || v == 'food') return MenuCategory.makanan;
    if (v == 'semua' || v == 'all') return MenuCategory.semua;
    return MenuCategory.values.firstWhere(
      (c) => c != MenuCategory.semua && (c.label.toLowerCase() == v || c.name.toLowerCase() == v || c.dbValue.toLowerCase() == v),
      orElse: () => MenuCategory.makanan,
    );
  }
}

enum MenuStatus {
  tersedia('Tersedia'),
  habis('Habis');

  final String label;
  const MenuStatus(this.label);

  String localizedLabel(bool isEnglish) {
    if (!isEnglish) return label;
    switch (this) {
      case MenuStatus.tersedia:
        return 'Available';
      case MenuStatus.habis:
        return 'Sold Out';
    }
  }

  static MenuStatus fromString(String val) {
    return MenuStatus.values.firstWhere(
      (s) => s.label.toLowerCase() == val.trim().toLowerCase(),
      orElse: () => MenuStatus.tersedia,
    );
  }
}

class MenuModel {
  final int idMasakan;
  final String namaMasakan;
  final MenuCategory kategori;
  final int harga;
  final MenuStatus status;
  final String deskripsi;
  final String gambarUrl;

  MenuModel({
    required this.idMasakan,
    required this.namaMasakan,
    required this.kategori,
    required this.harga,
    this.status = MenuStatus.tersedia,
    this.deskripsi = '',
    this.gambarUrl = '',
  });

  bool get isTersedia => status == MenuStatus.tersedia;

  MenuModel copyWith({
    int? idMasakan,
    String? namaMasakan,
    MenuCategory? kategori,
    int? harga,
    MenuStatus? status,
    String? deskripsi,
    String? gambarUrl,
  }) {
    return MenuModel(
      idMasakan: idMasakan ?? this.idMasakan,
      namaMasakan: namaMasakan ?? this.namaMasakan,
      kategori: kategori ?? this.kategori,
      harga: harga ?? this.harga,
      status: status ?? this.status,
      deskripsi: deskripsi ?? this.deskripsi,
      gambarUrl: gambarUrl ?? this.gambarUrl,
    );
  }

  static int _parsePrice(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    if (val is num) return val.round();
    return double.tryParse(val.toString())?.round() ?? 0;
  }

  /// Membangun widget gambar menu, mendukung gambar lokal (assets/) dan cloud (http/https).
  static Widget buildImage(
    String url, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
    Widget Function(BuildContext, Widget, ImageChunkEvent?)? loadingBuilder,
  }) {
    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: errorBuilder,
      );
    }
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder,
      loadingBuilder: loadingBuilder,
    );
  }

  static String defaultImageForMenu(String name, MenuCategory cat) {
    final n = name.toLowerCase();
    if (n.contains('bebek')) {
      return 'assets/images/menus/bebek_goreng.jpg';
    }
    if (n.contains('alpukat')) {
      return 'assets/images/alpukat_kocok.png';
    }
    if (n.contains('rendang')) {
      return 'assets/images/menus/rendang.jpg';
    }
    if (n.contains('betutu')) {
      return 'assets/images/menus/ayam_betutu.jpg';
    }
    if (n.contains('taliwang') || n.contains('ayam')) {
      return 'assets/images/menus/ayam_taliwang.jpg';
    }
    if (n.contains('liwet')) {
      return 'assets/images/menus/nasi_liwet.jpg';
    }
    if (n.contains('rawon')) {
      return 'assets/images/menus/rawon.jpg';
    }
    if (n.contains('gudeg')) {
      return 'assets/images/menus/gudeg.jpg';
    }
    if (n.contains('sate')) {
      return 'assets/images/menus/sate_ayam.jpg';
    }
    if (n.contains('soto')) {
      return 'assets/images/menus/soto_banjar.jpg';
    }
    if (n.contains('pempek')) {
      return 'assets/images/menus/pempek.jpg';
    }
    if (n.contains('gado')) {
      return 'assets/images/menus/gado_gado.jpg';
    }
    if (n.contains('nasi goreng')) {
      return 'assets/images/menus/nasi_goreng.jpg';
    }
    if (n.contains('mie')) {
      return 'assets/images/menus/mie_goreng.jpg';
    }
    if (n.contains('bakso')) {
      return 'assets/images/menus/bakso.jpg';
    }
    if (n.contains('cendol')) {
      return 'assets/images/menus/es_cendol.jpg';
    }
    if (n.contains('teler')) {
      return 'assets/images/menus/es_teler.jpg';
    }
    if (n.contains('jahe') || n.contains('wedang')) {
      return 'assets/images/menus/wedang_jahe.jpg';
    }
    if (n.contains('kuwut')) {
      return 'assets/images/menus/es_kuwut.jpg';
    }
    if (n.contains('teh')) {
      return 'assets/images/menus/es_teh.jpg';
    }
    if (n.contains('kopi susu') || n.contains('gula aren')) {
      return 'assets/images/menus/es_kopi_susu.jpg';
    }
    if (n.contains('kopi')) {
      return 'assets/images/menus/kopi_tubruk.jpg';
    }
    if (n.contains('kelapa')) {
      return 'assets/images/menus/es_kelapa_muda.jpg';
    }
    if (n.contains('pisang')) {
      return 'assets/images/menus/pisang_goreng.jpg';
    }
    if (n.contains('tahu')) {
      return 'assets/images/menus/tahu_gejrot.jpg';
    }
    if (n.contains('tempe')) {
      return 'assets/images/menus/tempe_mendoan.jpg';
    }
    if (n.contains('kerupuk')) {
      return 'assets/images/menus/kerupuk_udang.jpg';
    }
    if (n.contains('rantang') || n.contains('tumpeng')) {
      return 'assets/images/menus/paket_tumpeng.jpg';
    }

    switch (cat) {
      case MenuCategory.minuman:
        return 'assets/images/menus/es_teh.jpg';
      case MenuCategory.paket:
        return 'assets/images/menus/paket_nasi_campur.jpg';
      case MenuCategory.addon:
        return 'assets/images/menus/tempe_mendoan.jpg';
      case MenuCategory.makanan:
      case MenuCategory.semua:
        return 'assets/images/menus/rendang.jpg';
    }
  }

  factory MenuModel.fromMap(Map<String, dynamic> map) {
    final cat = MenuCategory.fromString(map['kategori']?.toString() ?? 'Makanan');
    final nama = map['nama_masakan'] ?? '';
    var img = (map['gambar_url']?.toString() ?? '').trim();
    if (img.isEmpty || img.contains('images.unsplash.com')) {
      img = defaultImageForMenu(nama, cat);
    }

    return MenuModel(
      idMasakan: map['id_masakan'] is int
          ? map['id_masakan'] as int
          : int.tryParse('${map['id_masakan']}') ?? 0,
      namaMasakan: nama,
      kategori: cat,
      harga: _parsePrice(map['harga']),
      status: MenuStatus.fromString(map['status_masakan']?.toString() ?? map['status']?.toString() ?? 'Tersedia'),
      deskripsi: map['deskripsi'] ?? '',
      gambarUrl: img,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (idMasakan > 0) 'id_masakan': idMasakan,
      'nama_masakan': namaMasakan,
      'kategori': kategori.dbValue,
      'harga': harga,
      'status_masakan': status.label,
      'deskripsi': deskripsi,
      if (gambarUrl.isNotEmpty) 'gambar_url': gambarUrl,
    };
  }
}
