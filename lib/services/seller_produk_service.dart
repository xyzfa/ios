import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'session.dart';

class SellerProdukService {
  static final ValueNotifier<int> jumlahProdukAktif = ValueNotifier<int>(0);

  static Map<String, String> get _headers => {
    'Accept': 'application/json',
    'ngrok-skip-browser-warning': 'true',
    if (Session.token != null) 'Authorization': 'Bearer ${Session.token}',
  };

  static Future<List<Map<String, dynamic>>> fetchProdukSaya() async {
    final response = await http
        .get(Uri.parse(ApiConfig.produkPenjual), headers: _headers)
        .timeout(const Duration(seconds: 15));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(body['message']?.toString() ?? 'Gagal memuat produk.');
    }

    final items = (body['data'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    jumlahProdukAktif.value =
        (body['aktif_count'] as num?)?.toInt() ??
        items.where((item) => item['status_produk'] == 'aktif').length;
    return items;
  }

  static Future<Map<String, dynamic>> tambahProduk({
    required int kategoriId,
    required String namaBarang,
    required String kondisi,
    required double harga,
    required String deskripsi,
    required bool tunaiTersedia,
    required bool qrisTersedia,
    String? kategoriLainnya,
    String? ukuranPilihan,
    String? ukuranLainnya,
    String? bahanPilihan,
    String? bahanLainnya,
    required List<Uint8List> foto,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.produk))
      ..headers.addAll(_headers)
      ..fields.addAll({
        'kategori_id': kategoriId.toString(),
        'nama_barang': namaBarang,
        'kondisi': kondisi,
        'harga': harga.toString(),
        'deskripsi': deskripsi,
        'tunai_tersedia': tunaiTersedia ? '1' : '0',
        'qris_tersedia': qrisTersedia ? '1' : '0',
      });
    if (kategoriId == 5 &&
        kategoriLainnya != null &&
        kategoriLainnya.trim().isNotEmpty) {
      request.fields['kategori_lainnya'] = kategoriLainnya.trim();
    }
    if (kategoriId == 1) {
      if (ukuranPilihan != null) {
        request.fields['ukuran_pilihan'] = ukuranPilihan;
      }
      if (ukuranLainnya != null && ukuranLainnya.trim().isNotEmpty) {
        request.fields['ukuran_lainnya'] = ukuranLainnya.trim();
      }
      if (bahanPilihan != null) {
        request.fields['bahan_pilihan'] = bahanPilihan;
      }
      if (bahanLainnya != null && bahanLainnya.trim().isNotEmpty) {
        request.fields['bahan_lainnya'] = bahanLainnya.trim();
      }
    }

    for (var index = 0; index < foto.length; index++) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'gambar[$index]',
          foto[index],
          filename:
              'produk_${DateTime.now().millisecondsSinceEpoch}_$index.jpg',
        ),
      );
    }

    final streamed = await request.send().timeout(const Duration(seconds: 45));
    final response = await http.Response.fromStream(streamed);
    final decoded = jsonDecode(response.body);
    final body = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{};
    if (response.statusCode != 201 && response.statusCode != 200) {
      final errors = body['errors'];
      final detail = errors is Map
          ? errors.values
                .expand((value) => value is List ? value : [value])
                .join('\n')
          : null;
      throw Exception(
        detail?.toString().isNotEmpty == true
            ? detail
            : body['message']?.toString() ?? 'Gagal mengunggah produk.',
      );
    }
    return Map<String, dynamic>.from(body['data'] as Map? ?? const {});
  }

  static Future<void> hapusProduk(int id) async {
    final response = await http
        .delete(Uri.parse(ApiConfig.hapusProdukPenjual(id)), headers: _headers)
        .timeout(const Duration(seconds: 15));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(body['message']?.toString() ?? 'Gagal menghapus produk.');
    }
  }

  static Future<Map<String, dynamic>> perbaruiProduk({
    required int id,
    required int kategoriId,
    required String namaBarang,
    required String kondisi,
    required double harga,
    required String deskripsi,
    required bool tunaiTersedia,
    required bool qrisTersedia,
    String? kategoriLainnya,
    String? ukuranPilihan,
    String? ukuranLainnya,
    String? bahanPilihan,
    String? bahanLainnya,
    Uint8List? fotoPengganti,
  }) async {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse(ApiConfig.perbaruiProdukPenjual(id)),
          )
          ..headers.addAll(_headers)
          ..fields.addAll({
            '_method': 'PUT',
            'kategori_id': kategoriId.toString(),
            'nama_barang': namaBarang,
            'kondisi': kondisi,
            'harga': harga.toString(),
            'deskripsi': deskripsi,
            'tunai_tersedia': tunaiTersedia ? '1' : '0',
            'qris_tersedia': qrisTersedia ? '1' : '0',
            if (fotoPengganti != null) 'replace_gambar': '1',
          });

    if (kategoriId == 5 && kategoriLainnya != null) {
      request.fields['kategori_lainnya'] = kategoriLainnya.trim();
    }
    if (kategoriId == 1) {
      if (ukuranPilihan != null) {
        request.fields['ukuran_pilihan'] = ukuranPilihan;
      }
      if (ukuranLainnya != null && ukuranLainnya.trim().isNotEmpty) {
        request.fields['ukuran_lainnya'] = ukuranLainnya.trim();
      }
      if (bahanPilihan != null) {
        request.fields['bahan_pilihan'] = bahanPilihan;
      }
      if (bahanLainnya != null && bahanLainnya.trim().isNotEmpty) {
        request.fields['bahan_lainnya'] = bahanLainnya.trim();
      }
    }
    if (fotoPengganti != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'gambar[0]',
          fotoPengganti,
          filename: 'produk_${id}_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      );
    }

    final streamed = await request.send().timeout(const Duration(seconds: 45));
    final response = await http.Response.fromStream(streamed);
    final decoded = jsonDecode(response.body);
    final body = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errors = body['errors'];
      final detail = errors is Map
          ? errors.values
                .expand((value) => value is List ? value : [value])
                .join('\n')
          : null;
      throw Exception(
        detail?.toString().isNotEmpty == true
            ? detail
            : body['message']?.toString() ?? 'Gagal memperbarui produk.',
      );
    }

    final data = body['data'];
    if (data is! Map) {
      throw Exception('Respons pembaruan produk tidak valid.');
    }
    return Map<String, dynamic>.from(data);
  }
}
