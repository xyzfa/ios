import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:reloop_mobile/config/api_config.dart';

import 'session.dart';

class ProfileService {
  static Future<Map<String, dynamic>> uploadProfilePhoto(XFile image) async {
    return uploadProfilePhotoBytes(
      await image.readAsBytes(),
      filename: image.name,
    );
  }

  static Future<Map<String, dynamic>> uploadProfilePhotoBytes(
    Uint8List imageBytes, {
    String filename = 'foto-profil.jpg',
  }) async {
    final token = Session.token;
    if (token == null) throw Exception('Sesi berakhir. Silakan login kembali.');

    final request =
        http.MultipartRequest('POST', Uri.parse(ApiConfig.profilePhoto))
          ..headers['Accept'] = 'application/json'
          ..headers['Authorization'] = 'Bearer $token'
          ..files.add(
            http.MultipartFile.fromBytes(
              'foto_profil',
              imageBytes,
              filename: filename,
            ),
          );
    final streamed = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamed);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal mengunggah foto profil.',
      );
    }
    return body['data'] as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String? jenisKelamin,
    required String noHp,
    required String alamat,
  }) async {
    final token = Session.token;
    if (token == null) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }

    final response = await http
        .patch(
          Uri.parse(ApiConfig.profile),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'jenis_kelamin': jenisKelamin,
            'no_hp': noHp.isEmpty ? null : noHp,
            'alamat': alamat.isEmpty ? null : alamat,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      throw Exception(
        body['message']?.toString() ??
            'Gagal menyimpan profil (HTTP ${response.statusCode}).',
      );
    }

    return body['data'] as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> fetchMe() async {
    final token = Session.token;
    if (token == null) throw Exception('Sesi berakhir.');

    final response = await http
        .get(
          Uri.parse(ApiConfig.me),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Gagal memuat profil (HTTP ${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map || decoded['data'] is! Map) {
      throw const FormatException('Respons profil dari server tidak valid.');
    }

    final data = Map<String, dynamic>.from(decoded['data'] as Map);
    final user = data['user'];
    if (user is! Map) {
      throw const FormatException('Data pengguna dari server tidak valid.');
    }

    return {
      ...Map<String, dynamic>.from(user),
      if (data['active_mode'] != null)
        'active_mode': data['active_mode'].toString(),
    };
  }

  static Future<String> switchMode(String mode) async {
    final token = Session.token;
    if (token == null) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }

    final response = await http
        .post(
          Uri.parse(ApiConfig.switchMode),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'mode': mode}),
        )
        .timeout(const Duration(seconds: 15));

    final decoded = jsonDecode(response.body);
    final body = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
    if (response.statusCode != 200) {
      throw Exception(
        body['message']?.toString() ??
            'Gagal mengubah mode akun (HTTP ${response.statusCode}).',
      );
    }

    switch (body['active_mode']?.toString()) {
      case 'pembeli':
        return 'pembeli';
      case 'penjual':
        return 'penjual';
      default:
        throw const FormatException('Mode akun dari server tidak valid.');
    }
  }
}
