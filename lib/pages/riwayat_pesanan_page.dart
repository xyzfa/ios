import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../models/pesanan.dart';
import '../models/produk.dart';
import '../services/pesanan_service.dart';
import '../theme/reloop_theme.dart';
import 'order_detail.dart' show SellerReviewPage;
import 'riwayat_pesanan_detail_page.dart';
import 'ulasan_pesanan_page.dart';
import '../widgets/order_status_badge.dart';

class RiwayatPesananPage extends StatefulWidget {
  const RiwayatPesananPage({super.key});

  @override
  State<RiwayatPesananPage> createState() => _RiwayatPesananPageState();
}

class _RiwayatPesananPageState extends State<RiwayatPesananPage> {
  late Future<List<Pesanan>> _pesananFuture;

  @override
  void initState() {
    super.initState();
    _pesananFuture = PesananService.fetchRiwayatPesanan();
  }

  void _muatUlang() {
    setState(() => _pesananFuture = PesananService.fetchRiwayatPesanan());
  }

  Future<void> _bukaDetail(Pesanan pesanan) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RiwayatPesananDetailPage(orderId: pesanan.id),
      ),
    );
    if (mounted) _muatUlang();
  }

  Future<void> _beriUlasan(Pesanan pesanan) async {
    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => SellerReviewPage(
          orderId: pesanan.id,
          sellerName: pesanan.namaPenjual,
          productName: pesanan.namaProduk,
        ),
      ),
    );
    if (submitted == true && mounted) _muatUlang();
  }

  Future<void> _bukaUlasan(Pesanan pesanan) async {
    if (!pesanan.sudahDiulas) {
      await _beriUlasan(pesanan);
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => UlasanPesananPage(
          orderId: pesanan.id,
          sellerName: pesanan.namaPenjual,
          productName: pesanan.namaProduk,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        title: const Text(
          'Riwayat Pesanan',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
      ),
      body: FutureBuilder<List<Pesanan>>(
        future: _pesananFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: reloopGreen),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      snapshot.error?.toString().replaceFirst(
                            'Exception: ',
                            '',
                          ) ??
                          'Gagal memuat riwayat pesanan.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: darkGreen,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _muatUlang,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final historyOrders = snapshot.data ?? [];
          if (historyOrders.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 56,
                      color: reloopGreen,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada pesanan di riwayat.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontFamily: 'Poppins', color: darkGreen),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            itemCount: historyOrders.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final order = historyOrders[index];
              return _PesananSelesaiCard(
                pesanan: order,
                onDetail: () => _bukaDetail(order),
                onReview: () => _bukaUlasan(order),
              );
            },
          );
        },
      ),
    );
  }
}

class _PesananSelesaiCard extends StatelessWidget {
  final Pesanan pesanan;
  final VoidCallback onDetail;
  final VoidCallback onReview;

  const _PesananSelesaiCard({
    required this.pesanan,
    required this.onDetail,
    required this.onReview,
  });

  String _formatTanggal(DateTime? tanggal) {
    if (tanggal == null) return '-';
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final lokal = tanggal.toLocal();
    return '${lokal.day} ${bulan[lokal.month - 1]} ${lokal.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Text(
                    'Pesanan #${pesanan.id}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: darkGreen,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: OrderStatusBadge(order: pesanan),
              ),
            ],
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: pesanan.gambarUrl == null
                        ? _imagePlaceholder()
                        : Image.network(
                            pesanan.gambarUrl!,
                            fit: BoxFit.cover,
                            headers: ApiConfig.imageRequestHeaders(
                              pesanan.gambarUrl!,
                            ),
                            errorBuilder: (_, _, _) => _imagePlaceholder(),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pesanan.namaProduk,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: darkGreen,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${pesanan.quantity} produk · ${_formatTanggal(pesanan.dibuatPada)}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatRupiah(pesanan.totalHarga),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: reloopGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: onDetail,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: reloopGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Lihat Detail',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (pesanan.status == 'selesai' && !pesanan.sudahDiulas)
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: OutlinedButton.icon(
                      onPressed: onReview,
                      icon: const Icon(Icons.star_outline_rounded),
                      label: const Text('Beri Ulasan'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: reloopGreen,
                        side: const BorderSide(color: reloopGreen),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  )
                else if (pesanan.status == 'selesai' && pesanan.sudahDiulas)
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: OutlinedButton.icon(
                      onPressed: onReview,
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('Lihat Ulasan'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: reloopGreen,
                        side: const BorderSide(color: reloopGreen),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return const ColoredBox(
      color: Color(0xFFE8E5DF),
      child: Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: Color(0xFFB7AFA4),
        ),
      ),
    );
  }
}
