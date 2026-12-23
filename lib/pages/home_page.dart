import 'package:flutter/material.dart';

import '../models/produk.dart';
import '../services/produk_service.dart';
import '../theme/reloop_theme.dart';
import '../widgets/notification_bell.dart';
import '../widgets/product_image.dart';

// halaman beranda
// ==============================
// HALAMAN BERANDA
// ==============================

class HomePage extends StatefulWidget {
  final VoidCallback onOpenSearch;
  final ValueChanged<Produk> onOpenProduct;
  final Set<String> favorites;
  final ValueChanged<String> onFavorite;
  final Future<void> Function() onOpenNotifications;
  final VoidCallback onOpenCategories;
  final ValueChanged<String> onOpenCategory;

  const HomePage({
    super.key,
    required this.onOpenSearch,
    required this.onOpenProduct,
    required this.favorites,
    required this.onFavorite,
    required this.onOpenNotifications,
    required this.onOpenCategories,
    required this.onOpenCategory,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Produk>> _future;

  @override
  void initState() {
    super.initState();
    _future = ProdukService.fetchProduk();
  }

  void _reload() {
    setState(() {
      _future = ProdukService.fetchProduk();
    });
  }

  Future<void> _refresh() async {
    final future = ProdukService.fetchProduk();
    setState(() => _future = future);
    try {
      await future;
    } catch (_) {
      // FutureBuilder menampilkan ulang error dan tombol Coba lagi.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // header hijau
        Container(
          color: reloopGreen,
          // Beri warna header sampai area status bar di bagian atas layar.
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top,
            16,
            0,
          ),
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: TextField(
                      readOnly: true,
                      onTap: widget.onOpenSearch,
                      decoration: InputDecoration(
                        hintText: 'Cari barang preloved',
                        hintStyle: const TextStyle(color: Color(0xFFAAA39D)),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Color(0xFFAAA39D),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.zero,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                NotificationBell(onPressed: widget.onOpenNotifications),
              ],
            ),
          ),
        ),

        // KONTEN BERANDA
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // Satu margin luar untuk banner, menu kategori, dan grid produk.
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              children: [
                const WelcomeBanner(),
                const SizedBox(height: 18),

                HomeCategoryMenu(
                  onTapCategory: widget.onOpenCategory,
                  onTapOther: widget.onOpenCategories,
                ),

                const SizedBox(height: 22),

                FutureBuilder<List<Produk>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(
                          child: CircularProgressIndicator(color: reloopGreen),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          children: [
                            const Text(
                              'Gagal memuat barang.',
                              style: TextStyle(color: darkGreen),
                            ),
                            TextButton(
                              onPressed: _reload,
                              child: const Text(
                                'Coba lagi',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: reloopGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final all = snapshot.data ?? [];
                    final visible = all;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // JUDUL REKOMENDASI
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Rekomendasi',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: darkGreen,
                              ),
                            ),
                            Text(
                              '${visible.length} produk',
                              style: const TextStyle(
                                fontSize: 12,
                                color: darkGreen,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        if (visible.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(30),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 48,
                                  color: darkGreen,
                                ),
                                SizedBox(height: 8),
                                Text('Barang tidak ditemukan'),
                              ],
                            ),
                          )
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            // Gunakan margin dari ListView agar tepi grid sejajar
                            // dengan banner dan menu kategori.
                            padding: EdgeInsets.zero,
                            itemCount: visible.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 16,
                                  childAspectRatio: 0.72,
                                ),
                            itemBuilder: (context, index) {
                              final product = visible[index];
                              final key = product.id.toString();

                              return ProductCard(
                                product: product,
                                isFavorite: widget.favorites.contains(key),
                                onFavorite: () => widget.onFavorite(key),
                                onTap: () => widget.onOpenProduct(product),
                              );
                            },
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ==============================
// BANNER SELAMAT DATANG
// ==============================

class WelcomeBanner extends StatelessWidget {
  const WelcomeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Selamat Datang di Reloop!\n'
              'Cari barang yang kamu suka di sini.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: darkGreen,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 94,
            height: 105,
            child: Image.asset(
              'assets/images/kura_beranda.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.image_not_supported_outlined,
                  color: darkGreen,
                  size: 40,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ==============================
// KATEGORI DI BERANDA
// ==============================

class HomeCategoryMenu extends StatelessWidget {
  final ValueChanged<String> onTapCategory;
  final VoidCallback onTapOther;

  const HomeCategoryMenu({
    super.key,
    required this.onTapCategory,
    required this.onTapOther,
  });

  @override
  Widget build(BuildContext context) {
    const categories = [
      ('Semua', Icons.grid_view_rounded, reloopGreen),
      ('Fashion', Icons.checkroom, softPink),
      ('Akademik', Icons.menu_book, Color(0xFF00B9C8)),
      ('Lainnya', Icons.category_outlined, darkGreen),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      decoration: cardDecoration(),
      child: Row(
        children: categories.map((category) {
          final isOther = category.$1 == 'Lainnya';
          return Expanded(
            child: InkWell(
              onTap: isOther ? onTapOther : () => onTapCategory(category.$1),
              borderRadius: BorderRadius.circular(16),
              child: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE5E1E7)),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: category.$1 == 'Fashion'
                        ? CustomPaint(
                            painter: ShirtIconPainter(color: category.$3),
                            child: const SizedBox.expand(),
                          )
                        : Icon(category.$2, size: 30, color: category.$3),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 20,
                    child: Center(
                      child: Text(
                        category.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: darkGreen),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ==============================
// IKON BAJU FASHION
// ==============================

class ShirtIconPainter extends CustomPainter {
  final Color color;

  ShirtIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.36, size.height * 0.22)
      ..lineTo(size.width * 0.25, size.height * 0.28)
      ..lineTo(size.width * 0.12, size.height * 0.43)
      ..lineTo(size.width * 0.25, size.height * 0.53)
      ..lineTo(size.width * 0.33, size.height * 0.43)
      ..lineTo(size.width * 0.33, size.height * 0.79)
      ..lineTo(size.width * 0.67, size.height * 0.79)
      ..lineTo(size.width * 0.67, size.height * 0.43)
      ..lineTo(size.width * 0.75, size.height * 0.53)
      ..lineTo(size.width * 0.88, size.height * 0.43)
      ..lineTo(size.width * 0.75, size.height * 0.28)
      ..lineTo(size.width * 0.64, size.height * 0.22)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.38,
        size.width * 0.36,
        size.height * 0.22,
      );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant ShirtIconPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

// kartu produk
class ProductCard extends StatelessWidget {
  final Produk product;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 5,
      shadowColor: Colors.black.withValues(alpha: 0.22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE9E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ProductImage(product: product),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: onFavorite,
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: const Color(0xFFEF8270),
                            size: 21,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: darkGreen,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatRupiah(product.harga),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: reloopGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'x${product.quantity}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF82788B),
                          ),
                        ),
                      ],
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
}

// ==============================
// DEKORASI KARTU
// ==============================

BoxDecoration cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.10),
        blurRadius: 7,
        offset: const Offset(0, 3),
      ),
    ],
  );
}
