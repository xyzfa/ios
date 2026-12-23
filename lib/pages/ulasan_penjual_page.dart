import 'package:flutter/material.dart';

import '../models/produk.dart';
import '../models/ulasan_penjual.dart';
import '../services/ulasan_penjual_service.dart';
import '../theme/reloop_theme.dart';
import '../widgets/product_image.dart';

class UlasanPenjualPage extends StatefulWidget {
  final int penjualId;
  final String namaPenjual;
  final ValueChanged<Produk>? onOpenProduk;

  const UlasanPenjualPage({
    super.key,
    required this.penjualId,
    required this.namaPenjual,
    this.onOpenProduk,
  });

  @override
  State<UlasanPenjualPage> createState() => _UlasanPenjualPageState();
}

class _UlasanPenjualPageState extends State<UlasanPenjualPage> {
  final ScrollController _ulasanScrollController = ScrollController();
  final ScrollController _produkScrollController = ScrollController();
  final List<UlasanPenjual> _ulasan = [];
  final List<Produk> _produk = [];
  String? _namaPenjual;
  String? _error;
  double? _ratingRataRata;
  int _jumlahUlasan = 0;
  int _jumlahProduk = 0;
  int _halamanUlasan = 0;
  int _halamanUlasanTerakhir = 1;
  int _halamanProduk = 0;
  int _halamanProdukTerakhir = 1;
  bool _memuat = true;
  bool _memuatUlasanBerikutnya = false;
  bool _memuatProdukBerikutnya = false;

  @override
  void initState() {
    super.initState();
    _ulasanScrollController.addListener(_cekUlasanBerikutnya);
    _produkScrollController.addListener(_cekProdukBerikutnya);
    _muatProfil();
  }

  @override
  void dispose() {
    _ulasanScrollController
      ..removeListener(_cekUlasanBerikutnya)
      ..dispose();
    _produkScrollController
      ..removeListener(_cekProdukBerikutnya)
      ..dispose();
    super.dispose();
  }

  Future<void> _cekUlasanBerikutnya() async {
    if (!_ulasanScrollController.hasClients ||
        _ulasanScrollController.position.extentAfter > 260 ||
        _memuat ||
        _memuatUlasanBerikutnya ||
        _halamanUlasan >= _halamanUlasanTerakhir) {
      return;
    }
    await _muatHalaman(halamanUlasan: _halamanUlasan + 1);
  }

  Future<void> _cekProdukBerikutnya() async {
    if (!_produkScrollController.hasClients ||
        _produkScrollController.position.extentAfter > 260 ||
        _memuat ||
        _memuatProdukBerikutnya ||
        _halamanProduk >= _halamanProdukTerakhir) {
      return;
    }
    await _muatHalaman(halamanProduk: _halamanProduk + 1);
  }

  Future<void> _muatProfil() async {
    setState(() {
      _memuat = true;
      _error = null;
    });
    await _muatHalaman();
  }

  Future<void> _muatHalaman({
    int halamanUlasan = 1,
    int halamanProduk = 1,
  }) async {
    final initialPage = halamanUlasan == 1 && halamanProduk == 1;
    if (!initialPage) {
      if (halamanUlasan > _halamanUlasan) {
        setState(() => _memuatUlasanBerikutnya = true);
      }
      if (halamanProduk > _halamanProduk) {
        setState(() => _memuatProdukBerikutnya = true);
      }
    }

    try {
      final result = await UlasanPenjualService.fetchUlasan(
        penjualId: widget.penjualId,
        halaman: halamanUlasan,
        halamanProduk: halamanProduk,
      );
      if (!mounted) return;
      setState(() {
        _namaPenjual = result.namaPenjual;
        _ratingRataRata = result.ratingRataRata;
        _jumlahUlasan = result.jumlahUlasan;
        _jumlahProduk = result.jumlahProduk;
        _halamanUlasan = result.halamanSaatIni;
        _halamanUlasanTerakhir = result.halamanTerakhir;
        _halamanProduk = result.halamanProdukSaatIni;
        _halamanProdukTerakhir = result.halamanProdukTerakhir;
        if (initialPage) {
          _ulasan
            ..clear()
            ..addAll(result.ulasan);
          _produk
            ..clear()
            ..addAll(result.produk);
        } else {
          if (halamanUlasan > 1) _ulasan.addAll(result.ulasan);
          if (halamanProduk > 1) _produk.addAll(result.produk);
        }
        _memuat = false;
        _memuatUlasanBerikutnya = false;
        _memuatProdukBerikutnya = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _memuat = false;
        _memuatUlasanBerikutnya = false;
        _memuatProdukBerikutnya = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sellerName = _namaPenjual ?? widget.namaPenjual;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: pageBg,
        appBar: AppBar(
          backgroundColor: reloopGreen,
          foregroundColor: Colors.white,
          surfaceTintColor: reloopGreen,
          scrolledUnderElevation: 0,
          title: const Text(
            'Profil Penjual',
            style: TextStyle(fontFamily: 'Poppins'),
          ),
        ),
        body: _memuat && _ulasan.isEmpty && _produk.isEmpty
            ? const Center(child: CircularProgressIndicator(color: reloopGreen))
            : _error != null && _ulasan.isEmpty && _produk.isEmpty
            ? _buildError()
            : Column(
                children: [
                  _buildSellerSummary(sellerName),
                  Material(
                    color: Colors.white,
                    child: TabBar(
                      labelColor: reloopGreen,
                      unselectedLabelColor: const Color(0xFF77827C),
                      indicatorColor: reloopGreen,
                      labelStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      tabs: [
                        Tab(text: 'Produk ($_jumlahProduk)'),
                        Tab(text: 'Ulasan ($_jumlahUlasan)'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [_buildProductList(), _buildReviewList()],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSellerSummary(String name) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE8EEEA))),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFFE5F4EC),
            child: Text(
              name.trim().isEmpty ? 'R' : name.trim()[0].toUpperCase(),
              style: const TextStyle(
                fontFamily: 'Poppins',
                color: reloopGreen,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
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
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFFFB800),
                      size: 15,
                    ),
                    const SizedBox(width: 3),
                    Text(
                        _ratingRataRata == null
                            ? 'Belum ada rating'
                            : '${_ratingRataRata!.toStringAsFixed(1)} / 5',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: darkGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductList() {
    return RefreshIndicator(
      color: reloopGreen,
      onRefresh: _muatProfil,
      child: _produk.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [_buildEmptyState(isProduct: true)],
            )
          : GridView.builder(
              controller: _produkScrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(14),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.68,
              ),
              itemCount: _produk.length + 1,
              itemBuilder: (context, index) {
                if (index == _produk.length) {
                  return _buildPaginationFooter(
                    memuat: _memuatProdukBerikutnya,
                    halamanSaatIni: _halamanProduk,
                    halamanTerakhir: _halamanProdukTerakhir,
                    onLoadMore: () => _muatHalaman(
                      halamanUlasan: _halamanUlasan,
                      halamanProduk: _halamanProduk + 1,
                    ),
                  );
                }
                return _buildProductCard(_produk[index]);
              },
            ),
    );
  }

  Widget _buildProductCard(Produk product) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: widget.onOpenProduk == null
            ? null
            : () => widget.onOpenProduk!(product),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: _cardDecoration(),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: ProductImage(product: product, fit: BoxFit.cover),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: darkGreen,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatRupiah(product.harga),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: reloopGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewList() {
    return RefreshIndicator(
      color: reloopGreen,
      onRefresh: _muatProfil,
      child: _ulasan.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [_buildEmptyState()],
            )
          : ListView.builder(
              controller: _ulasanScrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              itemCount: _ulasan.length + 1,
              itemBuilder: (context, index) {
                if (index == _ulasan.length) {
                  return _buildPaginationFooter(
                    memuat: _memuatUlasanBerikutnya,
                    halamanSaatIni: _halamanUlasan,
                    halamanTerakhir: _halamanUlasanTerakhir,
                    onLoadMore: () => _muatHalaman(
                      halamanUlasan: _halamanUlasan + 1,
                      halamanProduk: _halamanProduk,
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildReviewCard(_ulasan[index]),
                );
              },
            ),
    );
  }

  Widget _buildReviewCard(UlasanPenjual review) {
    final comment = review.komentar?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFFE5F4EC),
                child: Text(
                  review.namaPembeli.trim().isEmpty
                      ? 'P'
                      : review.namaPembeli.trim()[0].toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: reloopGreen,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  review.namaPembeli,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: darkGreen,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                _formatTanggal(review.dibuatPada),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: Color(0xFF929B96),
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.shopping_bag_outlined,
                color: reloopGreen,
                size: 15,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Produk: ${review.namaProduk?.trim().isNotEmpty == true ? review.namaProduk : 'Nama produk tidak tersedia'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: Color(0xFF52645C),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(
              5,
              (index) => Icon(
                index < review.rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                color: const Color(0xFFFFB800),
                size: 17,
              ),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            comment.isEmpty
                ? 'Pembeli memberi rating tanpa komentar.'
                : comment,
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: Color(0xFF52645C),
              height: 1.5,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({bool isProduct = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Icon(
            isProduct ? Icons.storefront_outlined : Icons.rate_review_outlined,
            color: reloopGreen,
            size: 38,
          ),
          const SizedBox(height: 10),
          Text(
            isProduct ? 'Belum ada produk aktif' : 'Belum ada ulasan',
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: darkGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            isProduct
                ? 'Produk yang sedang dijual akan muncul di sini.'
                : 'Ulasan dari transaksi yang selesai akan tampil di sini.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: Color(0xFF77827C),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationFooter({
    required bool memuat,
    required int halamanSaatIni,
    required int halamanTerakhir,
    required VoidCallback onLoadMore,
  }) {
    if (memuat) {
      return const Padding(
        padding: EdgeInsets.all(18),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: reloopGreen,
            ),
          ),
        ),
      );
    }
    if (halamanSaatIni < halamanTerakhir) {
      return Center(
        child: TextButton(
          onPressed: onLoadMore,
          child: const Text('Muat lainnya'),
        ),
      );
    }
    return const SizedBox(height: 12);
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error ?? 'Profil penjual gagal dimuat.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Poppins', color: darkGreen),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: _muatProfil, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE5EBE8)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08000000),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    );
  }

  String _formatTanggal(DateTime? date) {
    if (date == null) return '-';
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
    final localDate = date.toLocal();
    return '${localDate.day} ${months[localDate.month - 1]} ${localDate.year}';
  }
}
