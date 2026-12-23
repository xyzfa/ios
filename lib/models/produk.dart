import 'package:reloop_mobile/config/api_config.dart';

class Produk {
  final int id;
  final int? kategoriId;
  final String? kategoriLainnya;
  final String nama;
  final double harga;
  final int quantity;
  final String kondisi;
  final String deskripsi;
  final String? ukuran;
  final String? bahan;
  final int? penjualId;
  final String? namaPenjual;
  final String? gambarUrl;
  final bool qrisTersedia;
  final bool tunaiTersedia;

  const Produk({
    required this.id,
    this.kategoriId,
    this.kategoriLainnya,
    required this.nama,
    required this.harga,
    required this.quantity,
    required this.kondisi,
    required this.deskripsi,
    this.ukuran,
    this.bahan,
    this.penjualId,
    this.namaPenjual,
    this.gambarUrl,
    this.qrisTersedia = false,
    this.tunaiTersedia = true,
  });

  factory Produk.fromJson(Map<String, dynamic> json) {
    // gambar_produk adalah hasil relasi gambarProduk di Laravel
    final rawImages = json['gambar_produk'] ?? json['gambarProduk'];
    final gambarList = rawImages is List ? rawImages : const <dynamic>[];

    String? urlGambar;
    if (gambarList.isNotEmpty) {
      final imageMaps = gambarList
          .whereType<Map>()
          .map((image) => Map<String, dynamic>.from(image))
          .toList();
      if (imageMaps.isNotEmpty) {
        final primary = imageMaps.where((g) {
          final value = g['is_primary'];
          return value == true || value == 1 || value?.toString() == '1';
        });
        final image = primary.isNotEmpty ? primary.first : imageMaps.first;
        urlGambar = _buildUrl(
          (image['gambar_url'] ?? image['url'])?.toString(),
        );
      }
    }

    final penjual = json['penjual'] as Map<String, dynamic>?;

    return Produk(
      id: json['produk_id'] as int,
      kategoriId: int.tryParse(json['kategori_id']?.toString() ?? ''),
      kategoriLainnya: json['kategori_lainnya']?.toString(),
      nama: json['nama_barang']?.toString() ?? '',
      // harga dikirim sebagai string desimal, misalnya "35000.00"
      harga: double.tryParse(json['harga'].toString()) ?? 0,
      quantity:
          int.tryParse(
            (json['quantity'] ?? json['stok'] ?? json['jumlah_stok'])
                    ?.toString() ??
                '',
          ) ??
          1,
      kondisi: json['kondisi']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString() ?? '',
      ukuran: json['ukuran'] as String?,
      bahan: json['bahan'] as String?,
      penjualId: int.tryParse(
        (json['penjual_id'] ?? penjual?['id'])?.toString() ?? '',
      ),
      namaPenjual: penjual?['nama'] as String?,
      gambarUrl: urlGambar,
      qrisTersedia:
          json['qris_tersedia'] == true ||
          json['qris_tersedia'] == 1 ||
          json['qris_tersedia']?.toString() == '1' ||
          json['qris_tersedia']?.toString().toLowerCase() == 'true',
      tunaiTersedia: json['tunai_tersedia'] == null
          ? true
          : json['tunai_tersedia'] == true ||
                json['tunai_tersedia'] == 1 ||
                json['tunai_tersedia']?.toString() == '1' ||
                json['tunai_tersedia']?.toString().toLowerCase() == 'true',
    );
  }

  static String? _buildUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    return ApiConfig.storageImageUrl(path);
  }
}

// format harga: 35000 -> "Rp 35.000"
String formatRupiah(double value) {
  final digits = value.round().toString();
  final buf = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }

  return 'Rp $buf';
}
