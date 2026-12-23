import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'session.dart';

class NotifikasiService {
  static Future<List<Map<String, dynamic>>> fetch() async {
    final response = await _request('GET', ApiConfig.notifikasi);
    final data = response['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Future<void> tandaiDibaca(int id) async {
    await _request('PATCH', ApiConfig.tandaiNotifikasiDibaca(id));
  }

  static Future<void> tandaiSemuaDibaca() async {
    await _request('PATCH', ApiConfig.tandaiSemuaNotifikasiDibaca);
  }

  static Future<Map<String, dynamic>> _request(
    String method,
    String url,
  ) async {
    var token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }

    Future<http.Response> send(String accessToken) {
      final headers = {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
        if (ApiConfig.target == 'ngrok')
          'ngrok-skip-browser-warning': 'true',
      };
      final uri = Uri.parse(url);
      return (method == 'PATCH'
              ? http.patch(uri, headers: headers)
              : http.get(uri, headers: headers))
          .timeout(const Duration(seconds: 15));
    }

    var response = await send(token);
    if (response.statusCode == 401 && await Session.refreshToken()) {
      token = Session.token;
      if (token != null && token.isNotEmpty) response = await send(token);
    }

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) body = Map<String, dynamic>.from(decoded);
    } on FormatException {
      // Pesan error di bawah tetap memberi keterangan HTTP jika respons kosong.
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'Gagal memuat notifikasi (HTTP ${response.statusCode}).',
      );
    }
    return body;
  }
}
