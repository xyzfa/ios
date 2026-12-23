import 'package:flutter/material.dart';
import 'package:reloop_mobile/config/api_config.dart';
import 'package:reloop_mobile/models/pesanan.dart';
import 'package:reloop_mobile/models/produk.dart';
import 'package:reloop_mobile/services/pesanan_service.dart';
import 'package:reloop_mobile/theme/reloop_theme.dart';

import 'pages penjual/pages_penjual/seller_cod_pages.dart';

class OrderDetailPage extends StatefulWidget {
  final int orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late Future<Pesanan> _detailFuture;
  bool _updating = false;
  bool _hasReview = false;
  bool _checkingReview = true;

  @override
  void initState() {
    super.initState();
    _detailFuture = PesananService.fetchDetail(widget.orderId);
    _checkReview();
  }

  void _muatUlang() {
    setState(() {
      _detailFuture = PesananService.fetchDetail(widget.orderId);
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
          'Rincian Pesanan',
          style: TextStyle(fontFamily: 'Poppins', color: Colors.white),
        ),
      ),
      body: FutureBuilder<Pesanan>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF00B074)),
            );
          }
          if (snapshot.hasError) {
            return _buildLoadError(
              snapshot.error.toString().replaceFirst('Exception: ', ''),
            );
          }
          final order = snapshot.data;
          if (order == null) {
            return _buildLoadError('Detail pesanan tidak ditemukan.');
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildProductCard(order),
              if (order.status == 'ditolak' &&
                  order.alasanPenolakan?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Pesanan ditolak. Alasan: ${order.alasanPenolakan!.trim()}',
                    style: const TextStyle(color: Color(0xFF9E2525)),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _buildStatusTimeline(order),
              const SizedBox(height: 16),
              _buildCodInfo(order),
              const SizedBox(height: 16),
              _buildTransactionSummary(order),
              const SizedBox(height: 16),
              _buildBuyerActions(order),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBuyerActions(Pesanan order) {
    if (order.sudahSelesai) {
      if (_checkingReview) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_hasReview) {
        return const ListTile(
          leading: Icon(Icons.verified, color: Color(0xFF00B074)),
          title: Text('Ulasan sudah dikirim'),
        );
      }
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _updating ? null : () => _beriUlasan(order),
          icon: const Icon(Icons.star_outline),
          style: FilledButton.styleFrom(
            backgroundColor: reloopGreen,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          label: const Text(
            'Beri Ulasan',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
    if (const {
      'dijadwalkan',
      'siap_cod',
      'menuju_lokasi',
      'bertemu',
      'pemeriksaan_barang',
      'menunggu_pembayaran',
    }.contains(order.status)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (order.status == 'dijadwalkan') ...[
            OutlinedButton.icon(
              onPressed: _updating ? null : () => _batalkanJadwal(order),
              icon: const Icon(Icons.cancel_outlined),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB42318),
                side: const BorderSide(color: Color(0xFFB42318)),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              label: const Text(
                'Batalkan Jadwal',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (order.pembeliSudahKonfirmasiSelesai && order.status != 'selesai')
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Konfirmasi tersimpan. Menunggu penjual menyelesaikan transaksi.',
              ),
            ),
          FilledButton(
            onPressed: _updating ? null : () => _bukaTrackingCod(order),
            style: FilledButton.styleFrom(
              backgroundColor: reloopGreen,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              order.status == 'siap_cod'
                  ? 'Lanjut ke Siap COD'
                  : 'Lihat Pelacakan COD',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  Future<void> _batalkanJadwal(Pesanan order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan jadwal COD?'),
        content: const Text(
          'Jadwalkan COD ulang dengan penjual setelah membatalkan jadwal ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB42318),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      setState(() => _updating = true);
      await PesananService.batalkanJadwalCod(order.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Jadwal dibatalkan. Silakan sepakati jadwal baru dengan penjual.',
          ),
        ),
      );
      _muatUlang();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _bukaTrackingCod(Pesanan order) async {
    try {
      setState(() => _updating = true);
      final schedule =
          order.jadwalCod ?? await PesananService.fetchJadwalCod(order.id);
      if (schedule == null) {
        throw Exception('Jadwal COD untuk pesanan ini belum tersedia.');
      }

      final dateValue = schedule['tanggal']?.toString() ?? '';
      final date =
          DateTime.tryParse(dateValue) ?? _parseScheduleDate(dateValue);
      if (date == null) {
        throw Exception('Tanggal jadwal COD tidak valid.');
      }
      final parts = (schedule['waktu']?.toString() ?? '10:00').split(':');
      if (!mounted) return;
      final appointment = CodAppointment(
        date: date,
        time: TimeOfDay(
          hour: int.tryParse(parts.first) ?? 10,
          minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
        ),
        location: (schedule['nama_titik'] ?? schedule['lokasi'] ?? 'Titik COD')
            .toString(),
        note: schedule['catatan']?.toString() ?? '',
        latitude: double.tryParse(schedule['latitude']?.toString() ?? '') ?? 0,
        longitude:
            double.tryParse(schedule['longitude']?.toString() ?? '') ?? 0,
      );
      final completed = order.status == 'dijadwalkan'
          ? await bukaPelacakanCod(
              context,
              orderId: order.id.toString(),
              destination: appointment.location,
              productName: order.namaProduk,
              price: formatRupiah(order.totalHarga),
              appointment: appointment,
              isSeller: false,
              paymentMethod: order.metodePembayaran,
              alreadyConfirmed: order.pembeliSudahKonfirmasiSelesai,
              hasPaymentProof: order.buktiPembayaranPath?.isNotEmpty == true,
              isReady: false,
              imageUrl: order.gambarUrl,
            )
          : await Navigator.push<bool>(
              context,
              MaterialPageRoute<bool>(
                builder: (_) => CodOrderDetailPage(
                  orderId: order.id.toString(),
                  productName: order.namaProduk,
                  price: formatRupiah(order.totalHarga),
                  imageUrl: order.gambarUrl,
                  quantity: order.quantity,
                  appointment: appointment,
                  paymentMethod: order.metodePembayaran,
                  alreadyConfirmed: order.pembeliSudahKonfirmasiSelesai,
                  hasPaymentProof:
                      order.buktiPembayaranPath?.isNotEmpty == true,
                ),
              ),
            );
      if (mounted) {
        _muatUlang();
        if (completed == true) _checkReview();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  DateTime? _parseScheduleDate(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return null;

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;

    return DateTime.tryParse(
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}',
    );
  }

  Future<void> _checkReview() async {
    try {
      final review = await PesananService.fetchUlasan(widget.orderId);
      if (mounted) setState(() => _hasReview = review != null);
    } catch (_) {
      // Detail pesanan tetap bisa dibuka jika pemeriksaan ulasan gagal.
    } finally {
      if (mounted) setState(() => _checkingReview = false);
    }
  }

  Future<void> _beriUlasan(Pesanan order) async {
    final sent = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => SellerReviewPage(
          orderId: order.id,
          sellerName: order.namaPenjual,
          productName: order.namaProduk,
        ),
      ),
    );
    if (sent == true && mounted) {
      await _checkReview();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger
        ..hideCurrentMaterialBanner()
        ..showMaterialBanner(
          MaterialBanner(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            leading: const CircleAvatar(
              radius: 16,
              backgroundColor: reloopGreen,
              child: Icon(Icons.check, color: Colors.white, size: 19),
            ),
            content: const Text(
              'Ulasan untuk penjual berhasil dikirim.',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: darkGreen,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            backgroundColor: const Color(0xFFE3F6F0),
            dividerColor: Colors.transparent,
            elevation: 2,
            actions: [
              TextButton(
                onPressed: messenger.hideCurrentMaterialBanner,
                child: const Text(
                  'Tutup',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: reloopGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (mounted) messenger.hideCurrentMaterialBanner();
      });
    }
  }

  Widget _buildLoadError(String message) {
    return Center(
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
            const SizedBox(height: 12),
            TextButton(
              onPressed: _muatUlang,
              child: const Text(
                'Coba lagi',
                style: TextStyle(color: Color(0xFF00B074)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(Pesanan order) {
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
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.namaProduk,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatRupiah(order.hargaProduk)} · ${order.quantity} barang',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00B074),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Penjual: ${order.namaPenjual}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge(order),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(Pesanan order) {
    final positive = order.sudahSiapCod || order.sudahSelesai;
    final readyCod = order.status == 'siap_cod';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: readyCod
            ? const Color(0xFFE0F2FE)
            : positive
            ? const Color(0xFFE6F7F1)
            : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        order.statusLabel,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: readyCod
              ? const Color(0xFF0284C7)
              : positive
              ? const Color(0xFF00B074)
              : const Color(0xFFD97706),
        ),
      ),
    );
  }

  Widget _buildStatusTimeline(Pesanan order) {
    final scheduleDone = const {
      'dijadwalkan',
      'menuju_lokasi',
      'siap_cod',
      'bertemu',
      'pemeriksaan_barang',
      'menunggu_pembayaran',
      'selesai',
    }.contains(order.status);
    final scheduleDoneBeforeCancellation =
        order.status == 'dibatalkan' && order.jadwalCod != null;
    final siapCodDone = scheduleDone || scheduleDoneBeforeCancellation;

    return _section(
      title: 'Status Pesanan',
      child: Column(
        children: [
          _buildTimelineItem(
            title: 'Menunggu Jadwal COD',
            date: _formatDateTime(order.dibuatPada),
            description: 'Menunggu jadwal pertemuan transaksi',
            isCompleted: true,
            isLast: false,
          ),
          _buildTimelineItem(
            title: 'Siap COD',
            date: order.jadwalCod?['tanggal'] == null
                ? '-'
                : _formatScheduleDate(order.jadwalCod!['tanggal'].toString()),
            description: siapCodDone
                ? 'Barang siap dibawa ke titik temu.'
                : 'Menunggu penjual membuat jadwal COD.',
            isCompleted: siapCodDone,
            isLast: false,
          ),
          _buildTimelineItem(
            title: 'Selesai',
            date: order.sudahSelesai || order.status == 'dibatalkan'
                ? _formatDateTime(order.diperbaruiPada)
                : '-',
            description: order.status == 'dibatalkan'
                ? 'Pesanan dibatalkan. Proses pesanan telah berakhir.'
                : order.sudahSelesai
                ? 'Konfirmasi setelah COD berhasil.'
                : 'Status saat ini: ${order.statusLabel}.',
            isCompleted: order.sudahSelesai || order.status == 'dibatalkan',
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required String title,
    required String date,
    required String description,
    required bool isCompleted,
    required bool isLast,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted ? const Color(0xFF00B074) : Colors.white,
                border: Border.all(
                  color: isCompleted
                      ? const Color(0xFF00B074)
                      : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: isCompleted
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 40,
                color: isCompleted
                    ? const Color(0xFF00B074)
                    : Colors.grey.shade200,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isCompleted
                        ? const Color(0xFF1F2937)
                        : Colors.grey.shade400,
                  ),
                ),
                if (date != '-')
                  Text(
                    date,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: Colors.grey.shade400,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: isCompleted
                        ? Colors.grey.shade600
                        : Colors.grey.shade400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCodInfo(Pesanan order) {
    final schedule = order.jadwalCod;
    final location = schedule?['nama_titik']?.toString();
    final date = schedule?['tanggal']?.toString();
    final time = schedule?['waktu']?.toString();
    final note = schedule?['catatan']?.toString().trim();
    final scheduleCancelled = schedule?['status_jadwal'] == 'dibatalkan';
    final hasSchedule = schedule != null && !scheduleCancelled;
    final tracking = order.pelacakanGps;
    final latitude = tracking?['latitude'] ?? tracking?['lat'];
    final longitude =
        tracking?['longitude'] ?? tracking?['lng'] ?? tracking?['lon'];

    return _section(
      title: 'Janji temu COD',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (scheduleCancelled) ...[
            const Text(
              'Jadwal COD sebelumnya dibatalkan. Pesanan tetap aktif dan menunggu penjual mengatur jadwal baru setelah berkoordinasi dengan Anda.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Color(0xFF1F2937),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 18,
                color: Color(0xFF00B074),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasSchedule && location?.isNotEmpty == true
                      ? location!
                      : 'Lokasi belum ditentukan',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: Color(0xFF00B074),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasSchedule
                      ? '${_formatScheduleDate(date)}${time == null ? '' : '\nPukul ${time.substring(0, time.length >= 5 ? 5 : time.length)} WIB'}'
                      : 'Jadwal pertemuan belum ditentukan.',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
            ],
          ),
          if (hasSchedule) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F7F1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Pastikan hadir di lokasi sesuai jadwal yang telah disepakati.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: Color(0xFF00B074),
                ),
              ),
            ),
            if (note?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Text(
                'Catatan penjual: $note',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: Color(0xFF1F2937),
                ),
              ),
            ],
          ],
          if (hasSchedule && latitude != null && longitude != null) ...[
            const SizedBox(height: 12),
            Text(
              'Lokasi terakhir penjual: $latitude, $longitude',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: Color(0xFF00B074),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransactionSummary(Pesanan order) {
    final payment = switch (order.metodePembayaran) {
      'tunai' => 'Tunai saat COD',
      'qris' => 'QRIS saat COD',
      _ => 'Tunai saat COD',
    };

    return _section(
      title: 'Ringkasan transaksi',
      child: Column(
        children: [
          _summaryRow('Pembayaran', payment),
          const SizedBox(height: 8),
          _summaryRow('Harga satuan', formatRupiah(order.hargaProduk)),
          const SizedBox(height: 8),
          _summaryRow('Jumlah barang', '${order.quantity} barang'),
          const SizedBox(height: 8),
          _summaryRow(
            order.sudahSelesai ? 'Total dibayar' : 'Total pembayaran',
            formatRupiah(order.totalHarga),
            emphasized: true,
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool emphasized = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            fontWeight: emphasized ? FontWeight.bold : FontWeight.normal,
            color: emphasized ? const Color(0xFF1F2937) : Colors.grey,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: emphasized ? 12 : 11,
              fontWeight: emphasized ? FontWeight.bold : FontWeight.normal,
              color: emphasized
                  ? const Color(0xFF00B074)
                  : const Color(0xFF1F2937),
            ),
          ),
        ),
      ],
    );
  }

  Widget _section({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: Colors.grey.shade100,
      child: const Icon(Icons.image, size: 48, color: Colors.grey),
    );
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) return '-';
    return '${_twoDigits(value.day)}-${_twoDigits(value.month)}-${value.year} '
        '${_twoDigits(value.hour)}:${_twoDigits(value.minute)}';
  }

  String _formatScheduleDate(String? value) {
    if (value == null || value.isEmpty) return 'Tanggal belum tersedia';
    final parsed = DateTime.tryParse(value);
    if (parsed != null) {
      return '${_twoDigits(parsed.day)}-${_twoDigits(parsed.month)}-${parsed.year}';
    }
    return value;
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}

class SellerReviewPage extends StatefulWidget {
  const SellerReviewPage({
    super.key,
    required this.orderId,
    required this.sellerName,
    required this.productName,
    this.initialRating = 0,
    this.initialComment = '',
    this.initialHideName = false,
    this.isEditing = false,
  });

  final int orderId;
  final String sellerName;
  final String productName;
  final int initialRating;
  final String initialComment;
  final bool initialHideName;
  final bool isEditing;

  @override
  State<SellerReviewPage> createState() => _SellerReviewPageState();
}

class _SellerReviewPageState extends State<SellerReviewPage> {
  final _commentController = TextEditingController();
  int _rating = 0;
  bool _saving = false;
  bool _hideName = false;

  @override
  void initState() {
    super.initState();
    _rating = widget.initialRating;
    _commentController.text = widget.initialComment;
    _hideName = widget.initialHideName;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0 || _saving) return;
    setState(() => _saving = true);
    try {
      if (widget.isEditing) {
        await PesananService.perbaruiUlasan(
          pesananId: widget.orderId,
          rating: _rating,
          komentar: _commentController.text.trim(),
          sembunyikanNama: _hideName,
        );
      } else {
        await PesananService.kirimUlasan(
          pesananId: widget.orderId,
          rating: _rating,
          komentar: _commentController.text.trim(),
          sembunyikanNama: _hideName,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F8F7),
    appBar: codAppBar(
      context,
      widget.isEditing ? 'Ubah Ulasan' : 'Beri Penjual Ulasan',
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5EBE8)),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: const Color(0xFFE3F6F0),
                child: const Icon(
                  Icons.storefront_outlined,
                  color: reloopGreen,
                  size: 30,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Bagaimana pengalamanmu dengan penjual?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Color(0xFF1F2937),
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.sellerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: Color(0xFF00B074),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pesanan: ${widget.productName}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: Color(0xFF6B7280),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (index) => IconButton(
                    tooltip: '${index + 1} bintang',
                    onPressed: _saving
                        ? null
                        : () => setState(() => _rating = index + 1),
                    iconSize: 40,
                    icon: Icon(
                      index < _rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: const Color(0xFFFFB800),
                    ),
                  ),
                ),
              ),
              Text(
                _rating == 0 ? 'Pilih penilaian' : '$_rating dari 5 bintang',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: Color(0xFF52645C),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5EBE8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Berikan Kesan & Pesan Kamu',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Color(0xFF1F2937),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _commentController,
                minLines: 4,
                maxLines: 6,
                maxLength: 1000,
                enabled: !_saving,
                decoration: InputDecoration(
                  hintText: 'Tulis ulasan untuk penjual ini...',
                  hintStyle: const TextStyle(color: Color(0xFF9AA5A0)),
                  filled: true,
                  fillColor: const Color(0xFFF9FBFA),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE3E9E6)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE3E9E6)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          value: _hideName,
          onChanged: _saving
              ? null
              : (value) => setState(() => _hideName = value ?? false),
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(
            'Sembunyikan nama saya',
            style: TextStyle(
              fontFamily: 'Poppins',
              color: Color(0xFF1F2937),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          subtitle: const Text(
            'Ulasan akan ditampilkan sebagai Pembeli Anonim.',
          ),
          activeColor: reloopGreen,
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: _saving || _rating == 0 ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: reloopGreen,
              disabledBackgroundColor: const Color(0xFFB5D8CA),
              foregroundColor: const Color(0xFFF4FFF9),
              disabledForegroundColor: const Color(0xFFF4FFF9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    widget.isEditing ? 'Simpan Perubahan' : 'Simpan Ulasan',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
          ),
        ),
      ],
    ),
  );
}
