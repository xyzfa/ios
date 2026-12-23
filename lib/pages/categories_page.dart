import 'package:flutter/material.dart';

import '../models/kategori.dart';
import '../models/produk.dart';
import '../services/kategori_service.dart';
import '../theme/reloop_theme.dart';
import 'catalog_page.dart';

// halaman kategori
class CategoriesPage extends StatefulWidget {
  final Set<String> favoriteIds;
  final ValueChanged<String> onFavorite;
  final ValueChanged<Produk> onOpenProduct;

  const CategoriesPage({
    super.key,
    required this.favoriteIds,
    required this.onFavorite,
    required this.onOpenProduct,
  });

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  late Future<List<Kategori>> _future;

  @override
  void initState() {
    super.initState();
    _future = KategoriService.fetchKategori();
  }

  void _reload() {
    setState(() {
      _future = KategoriService.fetchKategori();
    });
  }

  // memetakan nama kategori dari backend ke ikon, warna, dan key katalog
  ({IconData icon, Color color, String key}) _visualUntuk(String nama) {
    final n = nama.toLowerCase();

    if (n.contains('fashion')) {
      return (icon: Icons.checkroom, color: softPink, key: 'FASHION');
    }
    if (n.contains('buku') || n.contains('akademik')) {
      return (
        icon: Icons.menu_book,
        color: const Color(0xFF00B9C8),
        key: 'AKADEMIK',
      );
    }
    if (n.contains('elektronik')) {
      return (
        icon: Icons.smartphone,
        color: const Color(0xFFB62BDB),
        key: 'ELEKTRONIK',
      );
    }
    if (n.contains('kos') || n.contains('rumah')) {
      return (
        icon: Icons.home,
        color: const Color(0xFFFFB800),
        key: 'RUMAH TANGGA',
      );
    }

    if (n == 'lainnya') {
      return (icon: Icons.grid_view_rounded, color: reloopGreen, key: 'SEMUA');
    }

    // kategori baru yang belum punya visual khusus
    return (icon: Icons.category, color: reloopGreen, key: nama.toUpperCase());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        primary: true,
        automaticallyImplyLeading: false,
        toolbarHeight: 48,
        titleSpacing: 16,
        centerTitle: true,
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        elevation: 0,
        title: const Text(
          'Kategori',
          style: TextStyle(
            fontFamily: 'Poppins',
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: FutureBuilder<List<Kategori>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: reloopGreen),
              );
            }

            if (snapshot.hasError) return _buildError();

            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return const Center(
                child: Text(
                  'Belum ada kategori.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: darkGreen,
                  ),
                ),
              );
            }

            return _buildGrid(items);
          },
        ),
      ),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gagal memuat kategori. Periksa koneksi dan server.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: darkGreen,
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _reload,
            child: const Text(
              'Coba lagi',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                color: reloopGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(List<Kategori> items) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.98,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final kategori = items[index];
        final visual = _visualUntuk(kategori.nama);
        // "Buku & Akademik" ditampilkan dengan baris baru setelah "&"
        final isLainnya = kategori.nama.toLowerCase() == 'lainnya';
        final label = isLainnya
            ? 'Semua'
            : kategori.nama.replaceFirst(' & ', ' &\n');

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            splashColor: reloopGreen.withValues(alpha: 0.14),
            highlightColor: reloopGreen.withValues(alpha: 0.06),
            hoverColor: reloopGreen.withValues(alpha: 0.04),
            onTap: () {
              // kategori "Lainnya" tidak punya produk sendiri, jadi tampilkan semua produk
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CatalogPage(
                    title: label,
                    kategoriId: isLainnya ? null : kategori.id,
                    favoriteIds: widget.favoriteIds,
                    onFavorite: widget.onFavorite,
                    onOpenProduct: widget.onOpenProduct,
                  ),
                ),
              );
            },
            child: Ink(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE8EFEA)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0C000000),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: visual.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: visual.color.withValues(alpha: 0.35),
                      ),
                    ),
                    child: visual.key == 'FASHION'
                        ? CustomPaint(
                            painter: ShirtIconPainter(color: visual.color),
                            child: const SizedBox.expand(),
                          )
                        : Icon(visual.icon, color: visual.color, size: 30),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      label.replaceAll('\n', ' '),
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: darkGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ikon baju fashion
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
