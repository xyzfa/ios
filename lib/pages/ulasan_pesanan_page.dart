import 'package:flutter/material.dart';

import '../services/pesanan_service.dart';
import '../theme/reloop_theme.dart';
import 'order_detail.dart' show SellerReviewPage;

class UlasanPesananPage extends StatefulWidget {
  const UlasanPesananPage({
    super.key,
    required this.orderId,
    required this.sellerName,
    required this.productName,
  });

  final int orderId;
  final String sellerName;
  final String productName;

  @override
  State<UlasanPesananPage> createState() => _UlasanPesananPageState();
}

class _UlasanPesananPageState extends State<UlasanPesananPage> {
  late Future<Map<String, dynamic>?> _reviewFuture;

  @override
  void initState() {
    super.initState();
    _reviewFuture = PesananService.fetchUlasan(widget.orderId);
  }

  void _reload() {
    setState(() => _reviewFuture = PesananService.fetchUlasan(widget.orderId));
  }

  Future<void> _edit(Map<String, dynamic> review) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => SellerReviewPage(
          orderId: widget.orderId,
          sellerName: widget.sellerName,
          productName: widget.productName,
          initialRating: int.tryParse(review['rating']?.toString() ?? '') ?? 0,
          initialComment: review['komentar']?.toString() ?? '',
          initialHideName: review['sembunyikan_nama'] == true ||
              review['sembunyikan_nama']?.toString() == '1',
          isEditing: true,
        ),
      ),
    );
    if (updated == true && mounted) {
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ulasan berhasil diperbarui.')),
      );
    }
  }

  String _dateLabel(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      title: const Text('Ulasan Pesanan'),
    ),
    body: FutureBuilder<Map<String, dynamic>?>(
      future: _reviewFuture,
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
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: _reload,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final review = snapshot.data;
        if (review == null) {
          return const Center(child: Text('Ulasan pesanan tidak ditemukan.'));
        }
        final rating = int.tryParse(review['rating']?.toString() ?? '') ?? 0;
        final comment = review['komentar']?.toString().trim() ?? '';
        final date = _dateLabel(review['created_at']);

        return ListView(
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.productName,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Untuk ${widget.sellerName}',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  if (date.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      date,
                      style: const TextStyle(
                        color: Colors.black45,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: List.generate(
                      5,
                      (index) => Icon(
                        index < rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: const Color(0xFFFFB800),
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$rating dari 5 bintang',
                    style: const TextStyle(
                      color: darkGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    comment.isEmpty ? 'Tidak ada komentar.' : comment,
                    style: const TextStyle(height: 1.5, color: darkGreen),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _edit(review),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Beri Ulasan Lagi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: reloopGreen,
                  side: const BorderSide(color: reloopGreen),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
