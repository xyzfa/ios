import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:reloop_mobile/config/api_config.dart';

import '../models/produk.dart';

class ProdukService {
  static Future<Produk> fetchDetail(int id) async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.produk}/$id'),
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
        body['message']?.toString() ??
            'Gagal memuat detail produk. HTTP ${response.statusCode}',
      );
    }

    final data = body['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Data detail produk dari server tidak valid.');
    }
    return Produk.fromJson(data);
  }

  static Future<List<Produk>> fetchProduk({
    int? kategoriId,
    String? subKategori,
    String? search,
  }) async {
    final params = <String, String>{};
    if (kategoriId != null) params['kategori_id'] = kategoriId.toString();
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (subKategori != null && subKategori.isNotEmpty) {
      params['sub_kategori'] = subKategori;
    }

    final uri = Uri.parse(ApiConfig.produk)
        .replace(queryParameters: params.isEmpty ? null : params);

    final response = await http
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
            'ngrok-skip-browser-warning': 'true',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Gagal memuat produk. HTTP ${response.statusCode}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final paginator = body['data'] as Map<String, dynamic>;
    final list = paginator['data'] as List<dynamic>;

    return list.map((e) => Produk.fromJson(e as Map<String, dynamic>)).toList();
  }
}
