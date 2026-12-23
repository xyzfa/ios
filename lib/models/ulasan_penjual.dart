import 'produk.dart';

class UlasanPenjual {
  final int id;
  final int rating;
  final String namaPembeli;
  final String? namaProduk;
  final bool sembunyikanNama;
  final String? komentar;
  final DateTime? dibuatPada;

  const UlasanPenjual({
    required this.id,
    required this.rating,
    required this.namaPembeli,
    required this.namaProduk,
    required this.sembunyikanNama,
    required this.komentar,
    required this.dibuatPada,
  });

  factory UlasanPenjual.fromJson(Map<String, dynamic> json) {
    final buyer = _asMap(json['pembeli']);
    final order = _asMap(json['pesanan']);
    final product = _asMap(
      json['produk'] ?? order['produk'] ?? order['detail_produk'],
    );
    final hideName = _asBool(
      json['sembunyikan_nama'] ??
          json['sembunyikan_username'] ??
          json['is_anonymous'] ??
          json['anonymous'] ??
          json['anonim'] ??
          buyer['sembunyikan_nama'],
    );
    return UlasanPenjual(
      id: _asInt(json['ulasan_id']),
      rating: _asInt(json['rating']),
      namaPembeli: hideName
          ? 'Pembeli Anonim'
          : buyer['nama']?.toString() ?? 'Pembeli Reloop',
      namaProduk:
          (product['nama_barang'] ??
                  product['nama'] ??
                  json['nama_produk'] ??
                  json['product_name'])
              ?.toString(),
      sembunyikanNama: hideName,
      komentar: json['komentar']?.toString(),
      dibuatPada: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  static int _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;

  static bool _asBool(Object? value) =>
      value == true ||
      value == 1 ||
      const {'1', 'true', 'yes', 'on'}.contains(
        value?.toString().trim().toLowerCase(),
      );

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }
}

class UlasanPenjualPageData {
  final String namaPenjual;
  final double? ratingRataRata;
  final int jumlahUlasan;
  final int jumlahProduk;
  final List<UlasanPenjual> ulasan;
  final List<Produk> produk;
  final int halamanSaatIni;
  final int halamanTerakhir;
  final int halamanProdukSaatIni;
  final int halamanProdukTerakhir;

  const UlasanPenjualPageData({
    required this.namaPenjual,
    required this.ratingRataRata,
    required this.jumlahUlasan,
    required this.jumlahProduk,
    required this.ulasan,
    required this.produk,
    required this.halamanSaatIni,
    required this.halamanTerakhir,
    required this.halamanProdukSaatIni,
    required this.halamanProdukTerakhir,
  });

  factory UlasanPenjualPageData.fromJson(Map<String, dynamic> json) {
    final seller = UlasanPenjual._asMap(json['penjual']);
    final paginator = UlasanPenjual._asMap(json['ulasan']);
    final productPaginator = UlasanPenjual._asMap(json['produk']);
    final rawReviews = paginator['data'];
    final rawProducts = productPaginator['data'];

    return UlasanPenjualPageData(
      namaPenjual: seller['nama']?.toString() ?? 'Penjual Reloop',
      ratingRataRata: _asDouble(json['rating_rata_rata']),
      jumlahUlasan: _asInt(json['jumlah_ulasan']),
      jumlahProduk: _asInt(json['jumlah_produk']),
      ulasan: rawReviews is List
          ? rawReviews
                .whereType<Map>()
                .map(
                  (review) =>
                      UlasanPenjual.fromJson(Map<String, dynamic>.from(review)),
                )
                .toList()
          : const [],
      produk: rawProducts is List
          ? rawProducts
                .whereType<Map>()
                .map(
                  (product) =>
                      Produk.fromJson(Map<String, dynamic>.from(product)),
                )
                .toList()
          : const [],
      halamanSaatIni: _asInt(paginator['current_page'], fallback: 1),
      halamanTerakhir: _asInt(paginator['last_page'], fallback: 1),
      halamanProdukSaatIni: _asInt(
        productPaginator['current_page'],
        fallback: 1,
      ),
      halamanProdukTerakhir: _asInt(productPaginator['last_page'], fallback: 1),
    );
  }

  static int _asInt(Object? value, {int fallback = 0}) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? fallback;

  static double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}
