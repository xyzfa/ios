import 'package:flutter_test/flutter_test.dart';
import 'package:reloop_mobile/models/produk.dart';
import 'package:reloop_mobile/models/pesanan.dart';

void main() {
  test('maps fashion attributes and QRIS availability from product API', () {
    final product = Produk.fromJson({
      'produk_id': 17,
      'kategori_id': '1',
      'nama_barang': 'Jaket preloved',
      'harga': '75000.00',
      'quantity': 1,
      'kondisi': 'sangat baik',
      'deskripsi': 'Jaket masih layak pakai.',
      'ukuran': 'M',
      'bahan': 'Denim',
      'qris_tersedia': true,
      'penjual': {'nama': 'Penjual Contoh'},
    });

    expect(product.id, 17);
    expect(product.kategoriId, 1);
    expect(product.ukuran, 'M');
    expect(product.bahan, 'Denim');
    expect(product.qrisTersedia, isTrue);
    expect(product.deskripsi, 'Jaket masih layak pakai.');
  });

  test('QRIS is unavailable when the API marks the product as cash-only', () {
    final product = Produk.fromJson({
      'produk_id': 18,
      'nama_barang': 'Buku',
      'harga': '25000',
      'kondisi': 'baik',
      'deskripsi': 'Buku bekas.',
      'qris_tersedia': false,
    });

    expect(product.qrisTersedia, isFalse);
  });

  test('maps the payment method on the seller order API response', () {
    final order = Pesanan.fromJson({
      'pesanan_id': 42,
      'status_pesanan': 'menunggu_konfirmasi',
      'quantity': 1,
      'harga_produk': '50000',
      'total_harga': '50000',
      'metode_pembayaran': 'qris',
      'produk': {'nama_barang': 'Jaket'},
      'penjual': {'nama': 'Penjual'},
      'pembeli': {'nama': 'Pembeli'},
    });

    expect(order.metodePembayaran, 'qris');
  });
}
