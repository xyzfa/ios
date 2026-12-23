import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:reloop_mobile/config/api_config.dart';

import '../models/pesanan.dart';
import 'session.dart';

Uint8List _compressPaymentProof(Uint8List capturedBytes) {
  final decodedImage = img.decodeImage(capturedBytes);
  if (decodedImage == null) {
    throw Exception('Foto bukti tidak dapat dibaca. Silakan ambil ulang.');
  }
  final normalizedImage = img.bakeOrientation(decodedImage);
  return img.encodeJpg(
    normalizedImage.width > 1280
        ? img.copyResize(normalizedImage, width: 1280)
        : normalizedImage,
    quality: 70,
  );
}

class PesananService {
  static Future<List<Pesanan>> fetchPesanan() async {
    final body = await _get(ApiConfig.pesanan);
    return _pesananFromBody(body)
        .where((pesanan) =>
            !pesanan.sudahSelesai && pesanan.status != 'ditolak')
        .toList();
  }

  static Future<List<Pesanan>> fetchRiwayatPesanan() async {
    final bodies = await Future.wait([
      _get(ApiConfig.riwayatPesanan),
      _get(ApiConfig.pesanan),
    ]);
    final history = _pesananFromBody(bodies[0]);
    final rejected = _pesananFromBody(bodies[1]).where(
      (pesanan) => pesanan.status == 'ditolak',
    );
    final byId = {for (final pesanan in history) pesanan.id: pesanan};
    for (final pesanan in rejected) {
      byId.putIfAbsent(pesanan.id, () => pesanan);
    }
    final orders = byId.values.toList()
      ..sort(
        (a, b) => (b.dibuatPada ?? DateTime(2000)).compareTo(
          a.dibuatPada ?? DateTime(2000),
        ),
      );
    return orders;
  }

  static Future<List<Pesanan>> fetchPesananMasuk() async {
    final body = await _get(ApiConfig.pesananMasuk);
    return _pesananFromBody(body);
  }

  static List<Pesanan> _pesananFromBody(Map<String, dynamic> body) {
    final data = _itemsFromResponse(body['data'] ?? body['pesanan']);
    if (data == null) {
      throw Exception('Format data pesanan dari server tidak valid.');
    }
    return data
        .whereType<Map>()
        .map((item) => Pesanan.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> terimaPesanan(int id) =>
      _postAction(ApiConfig.terimaPesanan(id));

  static Future<void> tolakPesanan(int id, String alasanPenolakan) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }
    final response = await http
        .post(
          Uri.parse(ApiConfig.tolakPesanan(id)),
          headers: _headers(token: token, json: true),
          body: jsonEncode({'alasan_penolakan': alasanPenolakan}),
        )
        .timeout(const Duration(seconds: 20));
    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(body['message']?.toString() ?? 'Gagal menolak pesanan.');
    }
  }

  static Future<void> tandaiSiapCod(int id) =>
      _postAction(ApiConfig.siapCodPesanan(id));

  static Future<void> batalkanPesanan(int id) =>
      _postAction(ApiConfig.batalkanPesanan(id));

  static Future<void> batalkanJadwalCod(int id) =>
      _postAction(ApiConfig.batalkanJadwalCod(id));

  static Future<void> konfirmasiSelesai(int id) =>
      _postAction(ApiConfig.konfirmasiSelesaiPesanan(id));

  static Future<void> konfirmasiPembayaranCod(int id) =>
      _postAction(ApiConfig.konfirmasiPembayaranPesanan(id));

  static Future<Map<String, dynamic>> uploadBuktiPembayaran(
    int pesananId,
    XFile image,
  ) async {
    var token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }
    final capturedBytes = await image.readAsBytes();
    // Web camera output is already JPEG; keep modest captures as-is to avoid
    // blocking Chrome while decoding and re-encoding the same image.
    final uploadBytes = kIsWeb && capturedBytes.lengthInBytes <= 1500 * 1024
        ? capturedBytes
        : await compute(_compressPaymentProof, capturedBytes);

    Future<http.Response> send(String accessToken) async {
      final request =
          http.MultipartRequest(
              'POST',
              Uri.parse(ApiConfig.buktiPembayaranPesanan(pesananId)),
            )
            ..headers.addAll(_headers(token: accessToken))
            ..files.add(
              http.MultipartFile.fromBytes(
                'bukti_pembayaran',
                uploadBytes,
                // camera_web gives XFile a blob URL on Chrome. Its name may not
                // have an extension, so PHP can fail to recognize it as an image.
                filename: 'bukti-pembayaran.jpg',
                contentType: MediaType('image', 'jpeg'),
              ),
            );
      final streamed = await request.send().timeout(
        const Duration(seconds: 45),
      );
      return http.Response.fromStream(streamed);
    }

    var response = await send(token);
    if (response.statusCode == 401 && await Session.refreshToken()) {
      token = Session.token;
      if (token != null && token.isNotEmpty) response = await send(token);
    }

    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errors = body['errors'];
      final validationMessage = errors is Map
          ? errors.values
                .whereType<List>()
                .expand((messages) => messages)
                .map((message) => message.toString())
                .join('\n')
          : '';
      throw Exception(
        validationMessage.isNotEmpty
            ? validationMessage
            : body['message']?.toString() ??
                  'Gagal mengunggah bukti pembayaran (HTTP ${response.statusCode}).',
      );
    }

    final data = body['data'];
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  static Future<Map<String, dynamic>?> fetchUlasan(int id) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }
    final response = await http
        .get(
          Uri.parse(ApiConfig.ulasanPesanan(id)),
          headers: _headers(token: token),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 404) return null;
    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(body['message']?.toString() ?? 'Gagal memuat ulasan.');
    }
    final data = body['data'];
    return data is Map ? Map<String, dynamic>.from(data) : null;
  }

  static Future<void> kirimUlasan({
    required int pesananId,
    required int rating,
    String komentar = '',
    bool sembunyikanNama = false,
  }) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }
    final response = await http
        .post(
          Uri.parse(ApiConfig.ulasanPesanan(pesananId)),
          headers: _headers(token: token, json: true),
          body: jsonEncode({
            'rating': rating,
            'komentar': komentar,
            'sembunyikan_nama': sembunyikanNama,
          }),
        )
        .timeout(const Duration(seconds: 20));
    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(body['message']?.toString() ?? 'Gagal mengirim ulasan.');
    }
  }

  static Future<void> perbaruiUlasan({
    required int pesananId,
    required int rating,
    String komentar = '',
    bool sembunyikanNama = false,
  }) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }
    final response = await http
        .patch(
          Uri.parse(ApiConfig.ulasanPesanan(pesananId)),
          headers: _headers(token: token, json: true),
          body: jsonEncode({
            'rating': rating,
            'komentar': komentar,
            'sembunyikan_nama': sembunyikanNama,
          }),
        )
        .timeout(const Duration(seconds: 20));
    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ?? 'Gagal memperbarui ulasan.',
      );
    }
  }

  static Future<void> _postAction(String url) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }
    final response = await http
        .post(
          Uri.parse(url),
          headers: _headers(token: token),
        )
        .timeout(const Duration(seconds: 20));
    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'Gagal memperbarui pesanan (HTTP ${response.statusCode}).',
      );
    }
  }

  /// Membuat pesanan; harga, pembeli, dan penjual sebaiknya dihitung server
  /// berdasarkan produk dan user dari token autentikasi.
  static Future<Map<String, dynamic>> buatPesanan({
    required int produkId,
    required int quantity,
    required String metodePembayaran,
  }) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }

    final response = await http
        .post(
          Uri.parse(ApiConfig.pesanan),
          headers: _headers(token: token, json: true),
          body: jsonEncode({
            'produk_id': produkId,
            'quantity': quantity,
            'metode_serah_terima': 'cod_ketemuan',
            'metode_pembayaran': metodePembayaran,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'Gagal membuat pesanan (HTTP ${response.statusCode}).',
      );
    }
    return body;
  }

  static Future<Pesanan> fetchDetail(int id) async {
    final body = await _get(ApiConfig.pesananDetail(id));
    final data = body['data'];
    if (data is! Map) {
      throw Exception('Detail pesanan tidak ditemukan.');
    }
    final detail = Map<String, dynamic>.from(data);
    if (detail['jadwal_cod'] == null && detail['jadwalCod'] == null) {
      try {
        detail['jadwal_cod'] = await fetchJadwalCod(id);
      } catch (_) {
        // Detail pesanan tetap dapat dibuka jika belum ada jadwal COD.
      }
    }
    if (detail['pelacakan_gps'] == null && detail['pelacakan'] == null) {
      try {
        detail['pelacakan_gps'] = await fetchPelacakan(id);
      } catch (_) {
        // Detail pesanan tetap dapat dibuka jika belum ada data lokasi.
      }
    }
    return Pesanan.fromJson(detail);
  }

  static Future<Map<String, dynamic>?> fetchJadwalCod(int pesananId) async {
    final body = await _get(ApiConfig.jadwalCod(pesananId));
    final data = body['data'] ?? body['jadwal_cod'];
    if (data is Map) {
      return {
        ...Map<String, dynamic>.from(data),
        if (body['status_pesanan'] != null)
          'status_pesanan': body['status_pesanan'],
      };
    }
    if (data is List) {
      final schedules = data.whereType<Map>().map(Map<String, dynamic>.from);
      final list = schedules.toList();
      final active = list.where((item) => item['status_jadwal'] == 'aktif');
      if (active.isNotEmpty) return active.first;
      return list.isEmpty ? null : list.first;
    }
    return null;
  }

  static Future<void> simpanJadwalCod({
    required int pesananId,
    required String tanggal,
    required String waktu,
    required String namaTitik,
    required double latitude,
    required double longitude,
    String catatan = '',
  }) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }
    final response = await http
        .post(
          Uri.parse(ApiConfig.jadwalCod(pesananId)),
          headers: _headers(token: token, json: true),
          body: jsonEncode({
            'tanggal': tanggal,
            'waktu': waktu,
            'nama_titik': namaTitik,
            'latitude': latitude,
            'longitude': longitude,
            'catatan': catatan,
          }),
        )
        .timeout(const Duration(seconds: 20));
    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'Gagal menyimpan jadwal COD (HTTP ${response.statusCode}).',
      );
    }
  }

  static Future<Map<String, dynamic>?> fetchPelacakan(int pesananId) async {
    final body = await _get(ApiConfig.pelacakanPesanan(pesananId));
    final data = body['data'] ?? body['pelacakan'];
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is List) {
      return {
        'locations': data
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(),
        if (body['status_pesanan'] != null)
          'status_pesanan': body['status_pesanan'],
      };
    }
    return {
      'locations': <Map<String, dynamic>>[],
      if (body['status_pesanan'] != null)
        'status_pesanan': body['status_pesanan'],
    };
  }

  static Future<void> kirimLokasi({
    required int pesananId,
    required double latitude,
    required double longitude,
  }) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }
    final response = await http
        .put(
          Uri.parse(ApiConfig.pelacakanPesanan(pesananId)),
          headers: _headers(token: token, json: true),
          body: jsonEncode({'latitude': latitude, 'longitude': longitude}),
        )
        .timeout(const Duration(seconds: 20));
    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'Gagal mengirim lokasi (HTTP ${response.statusCode}).',
      );
    }
  }

  static Future<Map<String, dynamic>> _get(String url) async {
    final token = Session.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan login kembali.');
    }

    var response = await _getWithToken(url, token);
    if (response.statusCode == 401 && await Session.refreshToken()) {
      response = await _getWithToken(url, Session.token!);
    }

    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401) {
        throw Exception('Sesi login berakhir. Silakan login kembali.');
      }
      throw Exception(
        body['message']?.toString() ??
            'Gagal memuat pesanan (HTTP ${response.statusCode}).',
      );
    }
    return body;
  }

  static Future<http.Response> _getWithToken(String url, String token) => http
      .get(
        Uri.parse(url),
        headers: _headers(token: token),
      )
      .timeout(const Duration(seconds: 15));

  static Map<String, String> _headers({String? token, bool json = false}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
    if (ApiConfig.target == 'ngrok') 'ngrok-skip-browser-warning': 'true',
  };

  static List<dynamic>? _itemsFromResponse(Object? value) {
    if (value is List) return value;
    if (value is Map) {
      final map = Map<String, dynamic>.from(value);
      if (map['data'] is List) return map['data'] as List<dynamic>;
      if (map['pesanan'] is List) return map['pesanan'] as List<dynamic>;
    }
    return null;
  }

  static Map<String, dynamic> _decodeBody(String responseBody) {
    if (responseBody.trim().isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(responseBody);
      return decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
    } on FormatException {
      return <String, dynamic>{};
    }
  }
}
