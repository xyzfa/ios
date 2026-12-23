import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:reloop_mobile/config/api_config.dart';

import 'session.dart';

class SearchHistoryService {
  static Future<List<Map<String, dynamic>>> fetch() async {
    final response = await _request('GET', ApiConfig.searchHistory);
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('Format riwayat pencarian tidak valid.');
    }
    return data.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  static Future<void> save(String query) async {
    await _request(
      'POST',
      ApiConfig.searchHistory,
      body: {'jenis_pencarian': 'teks', 'kata_kunci': query.trim()},
    );

    try {
      final history = await fetch();
      final normalizedQuery = query.trim().toLowerCase();
      final duplicateIds = _idsFor(
        history
            .where(
              (item) =>
                  item['jenis_pencarian'] == 'teks' &&
                  item['kata_kunci']?.toString().trim().toLowerCase() ==
                      normalizedQuery,
            )
            .skip(1)
            .toList(),
      );
      final olderTextSearchIds = _idsFor(
        history
            .where((item) => item['jenis_pencarian'] == 'teks')
            .skip(5)
            .toList(),
      );
      await Future.wait(
        {...duplicateIds, ...olderTextSearchIds}.map(delete),
      );
    } catch (error, stackTrace) {
      debugPrint(
        'Riwayat pencarian tersimpan, tetapi gagal merapikan data lama: '
        '$error\n$stackTrace',
      );
    }
  }

  static Future<void> clear() async {
    final history = await fetch();
    final ids = _idsFor(history);
    await Future.wait(ids.map(delete));
  }

  static List<int> _idsFor(List<Map<String, dynamic>> history) {
    return history.map((item) {
      final id = int.tryParse(item['riwayat_id']?.toString() ?? '');
      if (id == null) {
        throw const FormatException('ID riwayat pencarian tidak valid.');
      }
      return id;
    }).toList();
  }

  static Future<void> delete(int id) async {
    await _request('DELETE', ApiConfig.searchHistoryItem(id));
  }

  static Future<Map<String, dynamic>> _request(
    String method,
    String url, {
    Map<String, String>? body,
  }) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }

    final headers = {
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };
    final uri = Uri.parse(url);
    var response = await _send(method, uri, token, headers, body);
    if (response.statusCode == 401 && await Session.refreshToken()) {
      final refreshedToken = Session.token;
      if (refreshedToken != null && refreshedToken.isNotEmpty) {
        response = await _send(method, uri, refreshedToken, headers, body);
      }
    }

    Map<String, dynamic> decoded = {};
    try {
      final raw = jsonDecode(response.body);
      if (raw is Map) decoded = Map<String, dynamic>.from(raw);
    } on FormatException {
      throw const FormatException('Respons riwayat pencarian tidak valid.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ??
            'Riwayat pencarian gagal diperbarui (HTTP ${response.statusCode}).',
      );
    }
    return decoded;
  }

  static Future<http.Response> _send(
    String method,
    Uri uri,
    String token,
    Map<String, String> headers,
    Map<String, String>? body,
  ) {
    final authenticatedHeaders = {
      ...headers,
      'Authorization': 'Bearer $token',
    };
    return switch (method) {
      'POST' => http
          .post(uri, headers: authenticatedHeaders, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15)),
      'DELETE' => http
          .delete(uri, headers: authenticatedHeaders)
          .timeout(const Duration(seconds: 15)),
      _ => http
          .get(uri, headers: authenticatedHeaders)
          .timeout(const Duration(seconds: 15)),
    };
  }
}
