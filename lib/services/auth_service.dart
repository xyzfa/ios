import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:reloop_mobile/config/api_config.dart';

class ApiResult 
{
  final bool ok;
  final String message;
  final Map<String, dynamic> body;

  const ApiResult({
    required this.ok,
    required this.message,
    this.body = const {},
  });
}

class AuthService 
{
  static Future<ApiResult> logout({required String token}) async {
    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.logout),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));

      final decoded = _decode(response.body);
      final ok = (response.statusCode >= 200 && response.statusCode < 300) ||
          response.statusCode == 401;

      return ApiResult(
        ok: ok,
        message: response.statusCode == 401
            ? 'Sesi sudah berakhir.'
            : ok
            ? (decoded['message']?.toString() ?? 'Logout berhasil.')
            : _pesanError(decoded, response.statusCode),
        body: decoded,
      );
    } catch (_) {
      return const ApiResult(
        ok: false,
        message: 'Tidak dapat menghubungi server untuk mengakhiri sesi.',
      );
    }
  }

  static Future<ApiResult> forgotPassword({required String email}) 
  {
    return _post(ApiConfig.forgotPassword, {'email': email});
  }

  static Future<ApiResult> verifyResetOtp({
    required String email,
    required String otp,
  }) {
    return _post(ApiConfig.forgotVerifyOtp, {'email': email, 'otp': otp});
  }

  static Future<ApiResult> resendResetOtp({required String email}) 
  {
    return _post(ApiConfig.forgotResendOtp, {'email': email});
  }

  static Future<ApiResult> resetPassword({
    required String resetToken,
    required String password,
    required String passwordConfirmation,
  }) {
    return _post(ApiConfig.forgotResetPassword, 
    {
      'reset_token': resetToken,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
  }

  static Future<ApiResult> _post(String url, Map<String, dynamic> body) async 
  {
    try {
      final response = await http
          .post(
            Uri.parse(url),
            headers: 
            {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));

      final decoded = _decode(response.body);
      final ok = response.statusCode >= 200 && response.statusCode < 300;

      return ApiResult(
        ok: ok,
        message: ok
            ? (decoded['message']?.toString() ?? 'Berhasil.')
            : _pesanError(decoded, response.statusCode),
        body: decoded,
      );
    } catch (_) 
    {
      return const ApiResult(
        ok: false,
        message: 'Gagal menghubungi server. Periksa koneksi.',
      );
    }
  }

  static Map<String, dynamic> _decode(String raw) 
  {
    try 
    {
      final parsed = jsonDecode(raw);
      return parsed is Map<String, dynamic> ? parsed : {};
    } catch (_) 
    {
      return {};
    }
  }

  // validasi Laravel mengirim { "errors": { "password": ["..."] } }
  static String _pesanError(Map<String, dynamic> body, int statusCode) 
  {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) 
      {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
        return first.toString();
      }
    return body['message']?.toString() ?? 'Terjadi kesalahan (HTTP $statusCode).';
  }
}