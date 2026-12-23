import 'package:flutter/material.dart';
import 'package:reloop_mobile/config/api_config.dart';
import 'package:reloop_mobile/models/pesanan.dart';
import 'package:reloop_mobile/services/pesanan_service.dart';

import '../theme/reloop_theme.dart';
import 'login_page.dart' hide reloopGreen;
import 'order_detail.dart';
import '../widgets/order_status_badge.dart';

class PesananSayaPage extends StatefulWidget {
  const PesananSayaPage({super.key});

  @override
  State<PesananSayaPage> createState() => _PesananSayaPageState();
}

class _PesananSayaPageState extends State<PesananSayaPage> {
  late Future<List<Pesanan>> _pesananFuture;

  @override
  void initState() {
    super.initState();
    _pesananFuture = PesananService.fetchPesanan();
  }

  void _muatUlang() {
    setState(() {
      _pesananFuture = PesananService.fetchPesanan();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        title: const Text(
          'Pesanan Saya',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
      ),
      body: FutureBuilder<List<Pesanan>>(
        future: _pesananFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF00B074)),
            );
          }
          if (snapshot.hasError) {
            final errorMessage = snapshot.error.toString().replaceFirst(
              'Exception: ',
              '',
            );
            final sessionExpired = errorMessage.contains('Sesi login berakhir');
            return _buildMessage(
              message: errorMessage,
              actionLabel: sessionExpired ? 'Login kembali' : 'Coba lagi',
              onAction: sessionExpired
                  ? () => Navigator.of(context).pushAndRemoveUntil<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginPage(),
                      ),
                      (_) => false,
                    )
                  : _muatUlang,
            );
          }

          final pesanan = snapshot.data ?? [];
          if (pesanan.isEmpty) {
            return _buildMessage(message: 'Belum ada pesanan.');
          }

          return RefreshIndicator(
            color: const Color(0xFF00B074),
            onRefresh: () async {
              _muatUlang();
              await _pesananFuture;
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: pesanan.length,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (context, index) => _buildOrderCard(pesanan[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessage({
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.55,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  if (actionLabel != null) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: onAction,
                      child: Text(
                        actionLabel,
                        style: const TextStyle(color: Color(0xFF00B074)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderCard(Pesanan order) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: order.gambarUrl == null
                  ? _imagePlaceholder()
                  : Image.network(
                      order.gambarUrl!,
                      fit: BoxFit.cover,
                      headers: ApiConfig.imageRequestHeaders(order.gambarUrl!),
                      errorBuilder: (_, _, _) => _imagePlaceholder(),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        order.namaProduk,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusBadge(order),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatRupiah(order.totalHarga),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00B074),
                        ),
                      ),
                    ),
                    Text(
                      'x${order.quantity}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: Color(0xFF7A8580),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => OrderDetailPage(orderId: order.id),
                        ),
                      );
                      if (mounted) _muatUlang();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: reloopGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Lihat Detail',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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
    return Container(
      color: Colors.grey.shade100,
      child: const Icon(Icons.image_outlined, color: Colors.grey, size: 40),
    );
  }

  Widget _statusBadge(Pesanan order) {
    return OrderStatusBadge(order: order);
  }

  String formatRupiah(num price) {
    final roundedPrice = price.round();
    return 'Rp ${roundedPrice.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}';
  }
}
