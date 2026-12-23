import 'package:reloop_mobile/config/api_config.dart';

class Pesanan {
  final int id;
  final String status;
  final String namaProduk;
  final String? gambarUrl;
  final String namaPenjual;
  final String namaPembeli;
  final int quantity;
  final double hargaProduk;
  final double totalHarga;
  final String metodePembayaran;
  final String? alasanPenolakan;
  final DateTime? dibuatPada;
  final DateTime? diperbaruiPada;
  final Map<String, dynamic>? jadwalCod;
  final Map<String, dynamic>? pelacakanGps;
  final bool pembeliSudahKonfirmasiSelesai;
  final bool penjualSudahKonfirmasiSelesai;
  final String? buktiPembayaranPath;
  final int? ratingUlasan;

  const Pesanan({
    required this.id,
    required this.status,
    required this.namaProduk,
    required this.gambarUrl,
    required this.namaPenjual,
    required this.namaPembeli,
    required this.quantity,
    required this.hargaProduk,
    required this.totalHarga,
    required this.metodePembayaran,
    required this.alasanPenolakan,
    required this.dibuatPada,
    required this.diperbaruiPada,
    required this.jadwalCod,
    required this.pelacakanGps,
    required this.pembeliSudahKonfirmasiSelesai,
    required this.penjualSudahKonfirmasiSelesai,
    required this.buktiPembayaranPath,
    required this.ratingUlasan,
  });

  factory Pesanan.fromJson(Map<String, dynamic> json) {
    final produk = _asMap(json['produk']);
    final seller = _asMap(json['penjual']);
    final buyer = _asMap(json['pembeli']);
    final review = _asMap(json['ulasan']);
    final images = produk['gambar_produk'] ?? produk['gambarProduk'];
    String? imageUrl;

    if (images is List && images.isNotEmpty) {
      final imageMaps = images.map(_asMap).toList();
      final primary = imageMaps.where((image) {
        final value = image['is_primary'];
        return value == true || value == 1 || value?.toString() == '1';
      });
      final image = primary.isNotEmpty ? primary.first : imageMaps.first;
      imageUrl = _buildImageUrl(image['gambar_url']?.toString());
    }

    final schedules = json['jadwal_cod'] ?? json['jadwalCod'];
    Map<String, dynamic>? schedule;
    if (schedules is Map) {
      schedule = _asMap(schedules);
    } else if (schedules is List && schedules.isNotEmpty) {
      final scheduleMaps = schedules.map(_asMap).toList();
      final active = scheduleMaps.where(
        (item) => item['status_jadwal'] == 'aktif',
      );
      schedule = active.isNotEmpty ? active.first : scheduleMaps.first;
    }

    final tracking = json['pelacakan_gps'] ?? json['pelacakan'];
    Map<String, dynamic>? trackingData;
    if (tracking is Map) {
      trackingData = _asMap(tracking);
    } else if (tracking is List && tracking.isNotEmpty) {
      trackingData = _asMap(tracking.last);
    }

    return Pesanan(
      id: _asInt(json['pesanan_id']),
      status: json['status_pesanan']?.toString() ?? '',
      namaProduk: produk['nama_barang']?.toString() ?? 'Produk',
      gambarUrl: imageUrl,
      namaPenjual: seller['nama']?.toString() ?? 'Penjual',
      namaPembeli: buyer['nama']?.toString() ?? 'Pembeli',
      quantity: _asInt(json['quantity'], fallback: 1),
      hargaProduk: _asDouble(json['harga_produk']),
      totalHarga: _asDouble(json['total_harga']),
      metodePembayaran: json['metode_pembayaran']?.toString() ?? '',
      alasanPenolakan: json['alasan_penolakan']?.toString(),
      dibuatPada: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      diperbaruiPada: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      jadwalCod: schedule,
      pelacakanGps: trackingData,
      pembeliSudahKonfirmasiSelesai: json['pembeli_selesai_at'] != null,
      penjualSudahKonfirmasiSelesai: json['penjual_selesai_at'] != null,
      buktiPembayaranPath: json['bukti_pembayaran_path']?.toString(),
      ratingUlasan: review.isEmpty ? null : _asInt(review['rating']),
    );
  }

  String get statusLabel {
    const labels = {
      'menunggu_konfirmasi': 'Menunggu Konfirmasi',
      'diterima': 'Diterima',
      'ditolak': 'Ditolak',
      'menunggu_jadwal': 'Menunggu Jadwal',
      'dijadwalkan': 'Dijadwalkan',
      'menuju_lokasi': 'Menuju Lokasi',
      'siap_cod': 'Siap COD',
      'bertemu': 'Bertemu',
      'pemeriksaan_barang': 'Pemeriksaan Barang',
      'menunggu_pembayaran': 'Menunggu Pembayaran',
      'selesai': 'Selesai',
      'dibatalkan': 'Dibatalkan',
      'bermasalah': 'Bermasalah',
    };
    return labels[status] ?? status.replaceAll('_', ' ');
  }

  bool get sudahSiapCod => const {
    'siap_cod',
    'bertemu',
    'pemeriksaan_barang',
    'menunggu_pembayaran',
    'selesai',
  }.contains(status);

  bool get sudahSelesai => status == 'selesai';

  bool get sudahDiulas => ratingUlasan != null;

  static int _asInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static double _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  static String? _buildImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    return ApiConfig.storageImageUrl(path);
  }
}
