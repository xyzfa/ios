import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'session.dart';

class AiHelpService {
  const AiHelpService({this.client});

  final http.Client? client;

  Future<String> sendMessage(List<Map<String, String>> messages) async {
    var token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }

    Future<http.Response> send(String bearerToken) {
      final uri = Uri.parse(ApiConfig.aiHelpChat);
      final headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $bearerToken',
      };
      final body = jsonEncode({
        'messages': messages
            .skip(messages.length > 12 ? messages.length - 12 : 0)
            .toList(),
      });
      final request = client == null
          ? http.post(uri, headers: headers, body: body)
          : client!.post(uri, headers: headers, body: body);
      return request.timeout(const Duration(seconds: 35));
    }

    var response = await send(token);
    if (response.statusCode == 401 && await Session.refreshToken()) {
      token = Session.token;
      if (token != null && token.isNotEmpty) {
        response = await send(token);
      }
    }

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) body = Map<String, dynamic>.from(decoded);
    } on FormatException {
      body = {};
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'AI Reloop belum dapat menjawab. Silakan coba lagi.',
      );
    }

    final data = body['data'];
    final reply = data is Map ? data['reply']?.toString().trim() : null;
    if (reply == null || reply.isEmpty) {
      throw Exception('AI Reloop mengirim jawaban kosong. Coba lagi.');
    }
    return reply;
  }
}
