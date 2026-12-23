import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:reloop_mobile/config/api_config.dart';

import '../models/ulasan_penjual.dart';

class UlasanPenjualService {
  static Future<UlasanPenjualPageData> fetchUlasan({
    required int penjualId,
    int halaman = 1,
    int halamanProduk = 1,
  }) async {
    final uri = Uri.parse(ApiConfig.ulasanPenjual(penjualId)).replace(
      queryParameters: {
        'page': halaman.toString(),
        'produk_page': halamanProduk.toString(),
      },
    );
    final response = await http
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
            'ngrok-skip-browser-warning': 'true',
          },
        )
        .timeout(const Duration(seconds: 15));

    final decoded = jsonDecode(response.body);
    final body = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{};
    if (response.statusCode != 200) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memuat ulasan penjual.',
      );
    }

    final data = body['data'];
    if (data is! Map) {
      throw const FormatException('Data ulasan penjual tidak valid.');
    }
    return UlasanPenjualPageData.fromJson(Map<String, dynamic>.from(data));
  }
}
