import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:reloop_mobile/config/api_config.dart';

import 'session.dart';

class ChatService {
  static Future<List<Map<String, dynamic>>> fetchPercakapan() async {
    final response = await _request('GET', ApiConfig.percakapan);
    final data = response['data'];
    if (data is! List) return [];
    return data.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  static Future<Map<String, dynamic>> mulaiDariPesanan(int pesananId) async {
    final data = await _request('POST', ApiConfig.mulaiChatPesanan(pesananId));
    final message = data['data'];
    if (message is! Map) throw Exception('Percakapan tidak dapat dibuka.');
    return Map<String, dynamic>.from(message);
  }

  static Future<Map<String, dynamic>> mulaiDariProduk(int produkId) async {
    final data = await _request('POST', ApiConfig.chatProduk(produkId));
    final message = data['data'];
    if (message is! Map) throw Exception('Percakapan tidak dapat dibuka.');
    return Map<String, dynamic>.from(message);
  }

  static Future<List<Map<String, dynamic>>> fetchPesan(int messageId) async {
    final response = await _request(
      'GET',
      ApiConfig.detailPercakapan(messageId),
    );
    final data = response['data'];
    if (data is! List) return [];
    return data.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  static Future<Map<String, dynamic>> kirimPesan(
    int messageId,
    String message,
  ) async {
    final data = await _request(
      'POST',
      ApiConfig.kirimPesanPercakapan(messageId),
      body: {'isi_pesan': message},
    );
    final sentMessage = data['data'];
    if (sentMessage is! Map) throw Exception('Pesan gagal dikirim.');
    return Map<String, dynamic>.from(sentMessage);
  }

  static Future<Map<String, dynamic>> _request(
    String method,
    String url, {
    Map<String, dynamic>? body,
  }) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }
    final headers = {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
      if (ApiConfig.target == 'ngrok')
        'ngrok-skip-browser-warning': 'true',
      if (body != null) 'Content-Type': 'application/json',
    };
    final uri = Uri.parse(url);
    final response = switch (method) {
      'POST' =>
        await (body == null
                ? http.post(uri, headers: headers)
                : http.post(uri, headers: headers, body: jsonEncode(body)))
            .timeout(const Duration(seconds: 20)),
      _ =>
        await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 15)),
    };
    Map<String, dynamic> decoded = {};
    try {
      final raw = jsonDecode(response.body);
      if (raw is Map) decoded = Map<String, dynamic>.from(raw);
    } on FormatException {
      decoded = {};
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ??
            'Gagal mengakses chat (HTTP ${response.statusCode}).',
      );
    }
    return decoded;
  }
}
