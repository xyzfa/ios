import 'package:flutter/material.dart';

import '../models/produk.dart';
import '../services/produk_service.dart';
import '../theme/reloop_theme.dart';
import '../widgets/product_image.dart';
import 'detail_produk.dart';

class FavoritPage extends StatefulWidget {
  final Set<String> favoriteIds;
  final void Function(String id, bool value)? onChanged;
  final VoidCallback? onGoHome;

  const FavoritPage({
    super.key,
    required this.favoriteIds,
    this.onChanged,
    this.onGoHome,
  });

  @override
  State<FavoritPage> createState() => _FavoritPageState();
}

class _FavoritPageState extends State<FavoritPage> {
  late Set<String> favorites;
  late Future<List<Produk>> _produkFuture;

  @override
  void initState() {
    super.initState();
    favorites = {...widget.favoriteIds};
    _produkFuture = ProdukService.fetchProduk();
  }

  @override
  void didUpdateWidget(covariant FavoritPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.favoriteIds != widget.favoriteIds) {
      favorites = {...widget.favoriteIds};
    }
  }

  void _muatUlang() {
    setState(() => _produkFuture = ProdukService.fetchProduk());
  }

  void _hapusFavorit(Produk produk) {
    final id = produk.id.toString();
    setState(() => favorites.remove(id));
    widget.onChanged?.call(id, false);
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
        title: const Text('Favorit', style: TextStyle(fontFamily: 'Poppins')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                color: pageBg,
                child: FutureBuilder<List<Produk>>(
                  future: _produkFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: reloopGreen),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Gagal memuat produk favorit.',
                              style: TextStyle(color: darkGreen),
                            ),
                            TextButton(
                              onPressed: _muatUlang,
                              child: const Text(
                                'Coba lagi',
                                style: TextStyle(color: reloopGreen),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final items = (snapshot.data ?? [])
                        .where(
                          (produk) => favorites.contains(produk.id.toString()),
                        )
                        .toList();
                    if (items.isEmpty) {
                      return const Center(
                        child: Text(
                          'Belum ada produk favorit.',
                          style: TextStyle(color: darkGreen),
                        ),
                      );
                    }

                    return GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.72,
                          ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final produk = items[index];
                        return _FavoriteProductCard(
                          produk: produk,
                          onFavorite: () => _hapusFavorit(produk),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DetailProdukPage(
                                produk: produk,
                                isFavorite: true,
                                onGoHome: widget.onGoHome,
                                onFavorite: () {
                                  _hapusFavorit(produk);
                                  Navigator.pop(context);
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteProductCard extends StatelessWidget {
  final Produk produk;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  const _FavoriteProductCard({
    required this.produk,
    required this.onFavorite,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: pageBg,
                    child: ProductImage(product: produk),
                  ),
                  Positioned(
                    top: 7,
                    right: 7,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: onFavorite,
                        customBorder: const CircleBorder(),
                        child: const Padding(
                          padding: EdgeInsets.all(7),
                          child: Icon(
                            Icons.favorite,
                            size: 19,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produk.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: darkGreen,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    formatRupiah(produk.harga),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: reloopGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
