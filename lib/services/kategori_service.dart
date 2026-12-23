import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:reloop_mobile/config/api_config.dart';

import '../models/kategori.dart';

class KategoriService
{
  static Future<List<Kategori>> fetchKategori() async
  {
    final response = await http
        .get(
          Uri.parse(ApiConfig.kategori),
          headers: {
            'Accept': 'application/json',
            if (ApiConfig.target == 'ngrok')
              'ngrok-skip-browser-warning': 'true',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200)
      {
        throw Exception('Gagal memuat kategori. HTTP ${response.statusCode}');
      }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final list = body['data'] as List<dynamic>;

    final semua = list
        .map((e) => Kategori.fromJson(e as Map<String, dynamic>))
        .toList();

    // buang duplikat berdasarkan nama (tidak peka huruf besar/kecil)
    final unik = <String, Kategori>{};
    for (final k in semua) 
    {
      unik.putIfAbsent(k.nama.trim().toLowerCase(), () => k);
    }

    return unik.values.toList();
  }
}