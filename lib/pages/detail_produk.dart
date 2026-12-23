import 'package:flutter/material.dart';

import '../models/produk.dart';
import '../models/ulasan_penjual.dart';
import '../services/chat_service.dart';
import '../services/produk_service.dart';
import '../services/ulasan_penjual_service.dart';
import '../theme/reloop_theme.dart';
import '../widgets/product_image.dart';
import 'checkout_page.dart';
import 'conversation_room_page.dart';
import 'ulasan_penjual_page.dart';

class DetailProdukPage extends StatefulWidget {
  final Produk produk;
  final VoidCallback? onBuy;
  final VoidCallback? onGoHome;
  final bool isFavorite;
  final VoidCallback? onFavorite;

  const DetailProdukPage({
    super.key,
    required this.produk,
    this.onBuy,
    this.onGoHome,
    this.isFavorite = false,
    this.onFavorite,
  });

  @override
  State<DetailProdukPage> createState() => _DetailProdukPageState();
}

class _DetailProdukPageState extends State<DetailProdukPage> {
  late bool _isFavorite = widget.isFavorite;
  late Produk _produk = widget.produk;
  late Future<UlasanPenjualPageData?> _ulasanPenjualFuture;

  @override
  void initState() {
    super.initState();
    _ulasanPenjualFuture = _fetchRingkasanUlasan(widget.produk);
    _loadProductDetail();
  }

  Future<void> _loadProductDetail() async {
    try {
      final product = await ProdukService.fetchDetail(widget.produk.id);
      if (mounted) {
        setState(() {
          _produk = product;
          _ulasanPenjualFuture = _fetchRingkasanUlasan(product);
        });
      }
    } catch (error) {
      debugPrint('Gagal memuat detail produk dari API: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Detail terbaru gagal dimuat. Menampilkan data produk.',
          ),
        ),
      );
    }
  }

  Future<UlasanPenjualPageData?> _fetchRingkasanUlasan(Produk product) async {
    final sellerId = product.penjualId;
    if (sellerId == null) return null;
    return UlasanPenjualService.fetchUlasan(penjualId: sellerId);
  }

  Future<void> _bukaUlasanPenjual() async {
    final sellerId = _produk.penjualId;
    if (sellerId == null) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => UlasanPenjualPage(
          penjualId: sellerId,
          namaPenjual: _produk.namaPenjual ?? 'Penjual Reloop',
          onOpenProduk: _bukaProduk,
        ),
      ),
    );
    if (mounted) {
      setState(() {
        _ulasanPenjualFuture = _fetchRingkasanUlasan(_produk);
      });
    }
  }

  void _bukaProduk(Produk product) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DetailProdukPage(produk: product),
      ),
    );
  }

  Widget _buildSellerInformation() {
    final sellerName = _produk.namaPenjual ?? 'Penjual Reloop';
    return Material(
      child: InkWell(
        onTap: _produk.penjualId == null ? null : _bukaUlasanPenjual,
        child: Container(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: const Color(0xFFE5F4EC),
                child: Text(
                  sellerName.trim().isEmpty
                      ? 'R'
                      : sellerName.trim()[0].toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: reloopGreen,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informasi Penjual',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: const Color(0xFF77827C),
                        fontSize: 10,
                      ),
                    ),
                    Text(
                      sellerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: darkGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FutureBuilder<UlasanPenjualPageData?>(
                      future: _ulasanPenjualFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Text(
                            'Memuat rating...',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              color: Color(0xFF77827C),
                              fontSize: 10,
                            ),
                          );
                        }
                        final result = snapshot.data;
                        if (snapshot.hasError || result == null) {
                          return const Text(
                            'Rating belum tersedia',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              color: Color(0xFF77827C),
                              fontSize: 10,
                            ),
                          );
                        }
                        if (result.jumlahUlasan == 0 ||
                            result.ratingRataRata == null) {
                          return const Text(
                            'Belum ada ulasan',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              color: Color(0xFF77827C),
                              fontSize: 10,
                            ),
                          );
                        }
                        return Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Color(0xFFFFB800),
                              size: 17,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${result.ratingRataRata!.toStringAsFixed(1)} '
                              '· ${result.jumlahUlasan} ulasan',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                color: Color(0xFF52645C),
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: reloopGreen),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gambarProduk() {
    return ProductImage(product: _produk, fit: BoxFit.cover);
  }

  void _toggleFavorite() {
    setState(() => _isFavorite = !_isFavorite);
    widget.onFavorite?.call();
  }

  Future<void> _chatPenjual() async {
    try {
      final message = await ChatService.mulaiDariProduk(_produk.id);
      final messageId = int.tryParse(message['pesan_id']?.toString() ?? '');
      if (messageId == null || !mounted) {
        throw Exception('Percakapan tidak dapat dibuka.');
      }
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ConversationRoomPage(
            messageId: messageId,
            title: _produk.namaPenjual ?? 'Penjual',
            subtitle: _produk.nama,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        title: const Text(
          'Detail Produk',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: pageBg,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 12,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            Container(
                              height: 270,
                              width: double.infinity,
                              color: const Color(0xFFE8E5DF),
                              child: _gambarProduk(),
                            ),
                            Positioned(
                              right: 12,
                              top: 12,
                              child: CircleAvatar(
                                backgroundColor: Colors.white,
                                child: IconButton(
                                  onPressed: widget.onFavorite == null
                                      ? null
                                      : _toggleFavorite,
                                  icon: Icon(
                                    _isFavorite
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: _isFavorite ? Colors.red : softPink,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _produk.nama,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: darkGreen,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                formatRupiah(_produk.harga),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 21,
                                  color: reloopGreen,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x16000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Deskripsi produk',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: darkGreen,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F6EF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'PRELOVED',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              color: reloopGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        if (_produk.kategoriId == 1) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7FAF8),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE4ECE7),
                              ),
                            ),
                            child: Column(
                              children: [
                                _fashionDetailRow(
                                  Icons.checkroom_outlined,
                                  'Bahan',
                                  _hasValue(_produk.bahan)
                                      ? _produk.bahan!
                                      : 'Belum diisi',
                                ),
                                const Divider(height: 18),
                                _fashionDetailRow(
                                  Icons.straighten,
                                  'Ukuran',
                                  _hasValue(_produk.ukuran)
                                      ? _produk.ukuran!
                                      : 'Belum diisi',
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Text(
                              'Kondisi',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                color: darkGreen,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3D9),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _formatCondition(_produk.kondisi),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  color: Color(0xFF795500),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Deskripsi penjual',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: darkGreen,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _produk.deskripsi.trim().isEmpty
                              ? 'Penjual belum menambahkan deskripsi.'
                              : _produk.deskripsi,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            height: 1.55,
                            color: darkGreen,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildSellerInformation(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: darkGreen,
                              side: const BorderSide(color: Color(0xFFD0D5D2)),
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _chatPenjual,
                            child: const Text(
                              'Chat penjual',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: reloopGreen,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed:
                                widget.onBuy ??
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CheckoutPage(
                                      produk: _produk,
                                      onGoHome: widget.onGoHome,
                                    ),
                                  ),
                                ),
                            child: const Text(
                              'Beli sekarang',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasValue(String? value) => value != null && value.trim().isNotEmpty;

  Widget _fashionDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: reloopGreen),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Poppins',
            color: Colors.black54,
            fontSize: 13,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Poppins',
            color: darkGreen,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _formatCondition(String value) {
    final normalized = value.replaceAll('_', ' ').trim();
    if (normalized.isEmpty) return 'Tidak diketahui';
    return normalized[0].toUpperCase() + normalized.substring(1);
  }
}
