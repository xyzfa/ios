import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../models/pesanan.dart';
import '../models/produk.dart';
import '../services/pesanan_service.dart';
import '../theme/reloop_theme.dart';

class RiwayatPesananDetailPage extends StatefulWidget {
  final int orderId;

  const RiwayatPesananDetailPage({super.key, required this.orderId});

  @override
  State<RiwayatPesananDetailPage> createState() =>
      _RiwayatPesananDetailPageState();
}

class _RiwayatPesananDetailPageState extends State<RiwayatPesananDetailPage> {
  late Future<Pesanan> _detailFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture = PesananService.fetchDetail(widget.orderId);
  }

  void _muatUlang() {
    setState(() => _detailFuture = PesananService.fetchDetail(widget.orderId));
  }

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
    return '${lokal.day} ${bulan[lokal.month - 1]} ${lokal.year}, '
        '${lokal.hour.toString().padLeft(2, '0')}:'
        '${lokal.minute.toString().padLeft(2, '0')}';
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
          'Rincian Pesanan',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
      ),
      body: FutureBuilder<Pesanan>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: reloopGreen),
            );
          }
          if (snapshot.hasError) {
            return _buildError(
              snapshot.error?.toString().replaceFirst('Exception: ', '') ??
                  'Gagal memuat detail pesanan.',
            );
          }

          final order = snapshot.data;
          if (order == null) {
            return _buildError('Detail pesanan tidak ditemukan.');
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              _buildStatusBanner(order),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  children: [
                    _buildProductCard(order),
                    const SizedBox(height: 14),
                    _buildSection(
                      icon: Icons.receipt_long_outlined,
                      title: 'Informasi Pesanan',
                      children: [
                        _infoRow('Nomor pesanan', '#${order.id}'),
                        _infoRow(
                          'Tanggal pesanan',
                          _formatTanggal(order.dibuatPada),
                        ),
                        _infoRow('Pembeli', order.namaPembeli),
                        _infoRow('Penjual', order.namaPenjual),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildSection(
                      icon: Icons.handshake_outlined,
                      title: 'Transaksi COD',
                      children: [
                        _infoRow('Status transaksi', order.statusLabel),
                        _infoRow('Metode pembayaran', _paymentMethod(order)),
                        if (order.jadwalCod != null) ...[
                          _infoRow(
                            'Lokasi pertemuan',
                            (order.jadwalCod!['nama_titik'] ??
                                    order.jadwalCod!['lokasi'] ??
                                    'Titik COD')
                                .toString(),
                          ),
                          _infoRow(
                            'Jadwal COD',
                            _formatSchedule(order.jadwalCod!),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildPaymentSummary(order),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: reloopGreen,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Poppins', color: darkGreen),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: _muatUlang, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBanner(Pesanan order) {
    final completed = order.sudahSelesai;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 18),
      color: completed ? reloopGreen : const Color(0xFF3C8D73),
      child: Row(
        children: [
          const Icon(Icons.receipt_outlined, color: Colors.white, size: 23),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.statusLabel,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${completed ? 'Selesai' : 'Diperbarui'}: '
                  '${_formatTanggal(order.diperbaruiPada ?? order.dibuatPada)}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: Color(0xFFE7FFF5),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.check_circle_outline, color: Colors.white, size: 23),
        ],
      ),
    );
  }

  Widget _buildProductCard(Pesanan order) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 92,
              height: 92,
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
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.namaProduk,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: darkGreen,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatRupiah(order.hargaProduk)}  ·  ${order.quantity} barang',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: Color(0xFF69766F),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  formatRupiah(order.totalHarga),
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
    );
  }

  Widget _buildPaymentSummary(Pesanan order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.payments_outlined, size: 19, color: reloopGreen),
              SizedBox(width: 9),
              Text(
                'Rincian Pembayaran',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: darkGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _infoRow('Total harga produk', formatRupiah(order.totalHarga)),
          const Divider(height: 22),
          _infoRow(
            'Total pembayaran',
            formatRupiah(order.totalHarga),
            emphasized: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: reloopGreen),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: darkGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0xFFE7ECE9)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08000000),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    );
  }

  Widget _imagePlaceholder() {
    return const ColoredBox(
      color: Color(0xFFE8F2EC),
      child: Center(
        child: Icon(Icons.recycling, color: reloopGreen, size: 30),
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool emphasized = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: Color(0xFF77827C),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
                color: emphasized ? reloopGreen : darkGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatSchedule(Map<String, dynamic> schedule) {
    final date = schedule['tanggal']?.toString();
    final time = schedule['waktu']?.toString();
    if (date == null || date.isEmpty) return '-';
    final parsedDate = DateTime.tryParse(date);
    final formattedDate = parsedDate == null
        ? date
        : '${parsedDate.day} ${_monthName(parsedDate.month)} ${parsedDate.year}';
    return time == null || time.isEmpty
        ? formattedDate
        : '$formattedDate, $time';
  }

  String _monthName(int month) {
    const months = [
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
    return months[month - 1];
  }

  String _paymentMethod(Pesanan order) {
    switch (order.metodePembayaran.toLowerCase()) {
      case 'tunai':
        return 'Tunai';
      case 'qris':
        return 'QRIS';
      default:
        return order.metodePembayaran.isEmpty ? '-' : order.metodePembayaran;
    }
  }
}
