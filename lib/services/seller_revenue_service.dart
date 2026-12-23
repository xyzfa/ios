import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'session.dart';

class SellerRevenueService {
  static Future<Map<String, dynamic>> fetch() async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir. Silakan login kembali.');
    }

    final response = await http
        .get(
          Uri.parse(ApiConfig.pendapatanPenjual),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
            if (ApiConfig.target == 'ngrok')
              'ngrok-skip-browser-warning': 'true',
          },
        )
        .timeout(const Duration(seconds: 15));

    final decoded = jsonDecode(response.body);
    final body = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memuat ringkasan pendapatan.',
      );
    }

    final data = body['data'];
    if (data is! Map) {
      throw Exception('Format ringkasan pendapatan dari server tidak valid.');
    }
    return Map<String, dynamic>.from(data);
  }
}
