import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'secure_preferences.dart';

class Session {
  static String? token;
  static Map<String, dynamic> user = {};
  static Future<bool>? _refreshing;
  static final ValueNotifier<bool> isAuthenticated = ValueNotifier(false);
  static const _tokenKey = 'reloop_session_token';
  static const _userKey = 'reloop_session_user';
  static int? _lastRefreshStatusCode;

  static Future<void> simpan(
    String tokenBaru,
    Map<String, dynamic> userBaru,
  ) async {
    token = tokenBaru;
    user = Map<String, dynamic>.from(userBaru);
    isAuthenticated.value = true;
    await _persist();
  }

  // menggabungkan data baru dari server ke data user yang sudah ada
  static void perbarui(Map<String, dynamic> data) {
    user = {...user, ...data};
    unawaited(
      _persist().catchError((Object error, StackTrace stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'sesi',
            context: ErrorDescription('saat menyimpan data sesi'),
          ),
        );
      }),
    );
  }

  static Future<void> hapus() async {
    token = null;
    user = {};
    isAuthenticated.value = false;
    _lastRefreshStatusCode = null;
    await SecurePreferences.remove(_tokenKey);
    await SecurePreferences.remove(_userKey);
  }

  static Future<bool> pulihkan() async {
    final savedToken = await SecurePreferences.getString(_tokenKey);
    final savedUser = await SecurePreferences.getString(_userKey);
    if (savedToken == null || savedToken.isEmpty || savedUser == null) {
      return false;
    }

    Object? decodedUser;
    try {
      decodedUser = jsonDecode(savedUser);
    } on FormatException {
      await hapus();
      return false;
    }
    if (decodedUser is! Map) {
      await hapus();
      return false;
    }

    token = savedToken;
    user = Map<String, dynamic>.from(decodedUser);
    isAuthenticated.value = true;

    try {
      var response = await _fetchCurrentUser(savedToken);
      if (response.statusCode == 401) {
        if (!await refreshToken()) {
          if (_lastRefreshStatusCode == 401) {
            await hapus();
            return false;
          }
          return true;
        }
        final refreshedToken = token;
        if (refreshedToken == null || refreshedToken.isEmpty) return true;
        response = await _fetchCurrentUser(refreshedToken);
      }

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body is Map && body['data'] is Map) {
          final data = Map<String, dynamic>.from(body['data'] as Map);
          final serverUser = data['user'];
          if (serverUser is Map) {
            user = Map<String, dynamic>.from(serverUser);
            final activeMode = data['active_mode']?.toString();
            if (activeMode == 'pembeli' || activeMode == 'penjual') {
              user['active_mode'] = activeMode;
            }
            await _persist();
          }
        }
        return true;
      }

      if (response.statusCode == 401) {
        await hapus();
        return false;
      }
      return true;
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'sesi',
          context: ErrorDescription('saat memulihkan sesi dari API'),
        ),
      );
      return true;
    }
  }

  static Future<http.Response> _fetchCurrentUser(String currentToken) {
    return http
        .get(
          Uri.parse(ApiConfig.me),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $currentToken',
          },
        )
        .timeout(const Duration(seconds: 15));
  }

  static Future<void> _persist() async {
    final currentToken = token;
    if (currentToken == null || currentToken.isEmpty) return;
    await SecurePreferences.setString(_tokenKey, currentToken);
    await SecurePreferences.setString(_userKey, jsonEncode(user));
  }

  static Future<bool> refreshToken() async {
    final ongoing = _refreshing;
    if (ongoing != null) return ongoing;

    final currentToken = token;
    if (currentToken == null || currentToken.isEmpty) return false;

    final refresh = _requestTokenRefresh(currentToken);
    _refreshing = refresh;
    try {
      return await refresh;
    } finally {
      _refreshing = null;
    }
  }

  static Future<bool> _requestTokenRefresh(String currentToken) async {
    _lastRefreshStatusCode = null;
    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.refreshToken),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $currentToken',
            },
          )
          .timeout(const Duration(seconds: 15));
      _lastRefreshStatusCode = response.statusCode;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return false;
      final data = decoded['data'];
      final refreshedToken = data is Map ? data['token']?.toString() : null;
      if (refreshedToken == null || refreshedToken.isEmpty) return false;
      token = refreshedToken;
      await _persist();
      return true;
    } catch (_) {
      return false;
    }
  }

  static String get nama => user['nama']?.toString() ?? '';
  static String get nim => user['nim']?.toString() ?? '';
  static String get email => user['email']?.toString() ?? '';
  static String? get fotoProfilUrl {
    final path = user['foto_profil']?.toString();
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    return '${ApiConfig.baseUrl}/storage-image/$path';
  }
}
