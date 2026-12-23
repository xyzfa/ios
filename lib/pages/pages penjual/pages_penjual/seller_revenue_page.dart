import 'package:flutter/material.dart';

import '../../../services/seller_revenue_service.dart';
import '../../../theme/reloop_theme.dart';

class SellerRevenuePage extends StatefulWidget {
  const SellerRevenuePage({super.key});

  @override
  State<SellerRevenuePage> createState() => _SellerRevenuePageState();
}

class _SellerRevenuePageState extends State<SellerRevenuePage> {
  late Future<Map<String, dynamic>> _revenue;

  @override
  void initState() {
    super.initState();
    _revenue = SellerRevenueService.fetch();
  }

  Future<void> _reload() async {
    final next = SellerRevenueService.fetch();
    setState(() => _revenue = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      title: const Text('Pendapatan', style: TextStyle(fontFamily: 'Poppins')),
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _revenue,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _reload,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final data = snapshot.data ?? const <String, dynamic>{};
        final history = (data['riwayat'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _RevenueSummary(
                      label: 'Minggu ini',
                      amount: _asNum(data['pendapatan_minggu_ini']),
                      icon: Icons.date_range_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _RevenueSummary(
                      label: 'Bulan ini',
                      amount: _asNum(data['pendapatan_bulan_ini']),
                      icon: Icons.calendar_month_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _CompletedSalesSummary(
                amount: _asNum(data['total_penjualan_selesai']),
              ),
              const SizedBox(height: 24),
              const Text(
                'Penjualan selesai',
                style: TextStyle(
                  color: darkGreen,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              if (history.isEmpty)
                const _EmptyRevenue()
              else
                ...history.map((item) => _RevenueHistoryTile(item: item)),
            ],
          ),
        );
      },
    ),
  );
}

class _RevenueSummary extends StatelessWidget {
  const _RevenueSummary({
    required this.label,
    required this.amount,
    required this.icon,
  });

  final String label;
  final num amount;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE9E8E3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: reloopGreen, size: 20),
        const SizedBox(height: 10),
        Text(
          label,
          style: const TextStyle(color: Colors.black54, fontSize: 12),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _rupiah(amount),
            style: const TextStyle(
              color: darkGreen,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _CompletedSalesSummary extends StatelessWidget {
  const _CompletedSalesSummary({required this.amount});

  final num amount;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFE8F6EF),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFCDE7D8)),
    ),
    child: Row(
      children: [
        const Icon(Icons.storefront_outlined, color: reloopGreen, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total penjualan selesai',
                style: TextStyle(
                  color: darkGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _rupiah(amount),
                style: const TextStyle(
                  color: darkGreen,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Termasuk tunai dan QRIS yang dibayar langsung ke penjual. '
                'Angka ini total penjualan anda.',
                style: TextStyle(color: Colors.black54, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _RevenueHistoryTile extends StatelessWidget {
  const _RevenueHistoryTile({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(item['completed_at']?.toString() ?? '')
        ?.toLocal();
    final dateLabel = date == null
        ? 'Tanggal tidak tersedia'
        : '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year} '
              '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
    final quantity = (item['quantity'] as num?)?.toInt() ?? 1;
    final paymentMethod = switch (item['metode_pembayaran']?.toString()) {
      'qris' => 'QRIS',
      'tunai' => 'Tunai',
      _ => 'Metode tidak diketahui',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE9E8E3)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFE7F7F0),
            child: Icon(Icons.check, color: reloopGreen, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['nama_produk']?.toString() ?? 'Produk',
                  style: const TextStyle(
                    color: darkGreen,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$quantity barang · ${item['nama_pembeli'] ?? 'Pembeli'} · $paymentMethod',
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
                Text(
                  dateLabel,
                  style: const TextStyle(color: Colors.black45, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '+${_rupiah(_asNum(item['total_harga']))}',
            style: const TextStyle(
              color: reloopGreen,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRevenue extends StatelessWidget {
  const _EmptyRevenue();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFE9E8E3)),
    ),
    child: const Column(
      children: [
        Icon(Icons.receipt_long_outlined, color: reloopGreen, size: 34),
        SizedBox(height: 9),
        Text('Belum ada penjualan yang selesai.'),
      ],
    ),
  );
}

num _asNum(Object? value) => value is num ? value : num.tryParse('$value') ?? 0;

String _rupiah(num value) {
  final digits = value.round().toString();
  return 'Rp${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
