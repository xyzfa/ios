import 'package:flutter/material.dart';

import '../models/produk.dart';
import '../services/produk_service.dart';
import '../theme/reloop_theme.dart';
import '../widgets/product_image.dart';

class CatalogPage extends StatefulWidget {
  final String title;
  final int? kategoriId;
  final Set<String> favoriteIds;
  final ValueChanged<String> onFavorite;
  final ValueChanged<Produk> onOpenProduct;

  const CatalogPage({
    super.key,
    required this.title,
    required this.favoriteIds,
    required this.onFavorite,
    required this.onOpenProduct,
    this.kategoriId,
  });

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Semua';
  String _searchQuery = '';
  late Future<List<Produk>> _future;

  @override
  void initState() {
    super.initState();
    _future = _muatProduk();
  }

  Future<List<Produk>> _muatProduk() {
    // "Semua" dan "Lainnya" sama-sama menampilkan seluruh produk kategori
    final filterAktif =
        (_selectedFilter == 'Semua' || _selectedFilter == 'Lainnya')
        ? null
        : _selectedFilter;

    return ProdukService.fetchProduk(
      kategoriId: widget.kategoriId,
      subKategori: filterAktif,
    );
  }

  void _pilihFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
      _future = _muatProduk();
    });
  }

  void _reload() {
    setState(() {
      _future = _muatProduk();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // sub-kategori per kategori, dicocokkan dari judul kategori di database
  List<String> _daftarSubKategori() {
    final t = widget.title.toLowerCase();

    if (t.contains('fashion')) {
      return ['Atasan', 'Bawahan', 'Dress', 'Hijab', 'Lainnya'];
    }
    if (t.contains('buku') || t.contains('akademik')) {
      return ['Buku', 'Alat Tulis', 'Laptop & Gadget', 'Lainnya'];
    }
    if (t.contains('elektronik')) {
      return [
        'HP & Tablet',
        'Laptop',
        'Aksesoris',
        'Peralatan Elektronik',
        'Lainnya',
      ];
    }
    if (t.contains('kos') || t.contains('rumah')) {
      return ['Perabotan', 'Dapur', 'Kamar Mandi', 'Dekorasi', 'Lainnya'];
    }
    return const [];
  }

  static const List<List<String>> _kelompokKataTerkait = [
    [
      'baju',
      'pakaian',
      'busana',
      'fashion',
      'kaos',
      't-shirt',
      'kemeja',
      'atasan',
      'blus',
      'blouse',
      'bawahan',
      'celana',
      'jeans',
      'denim',
      'rok',
      'dress',
      'gaun',
      'gamis',
      'jaket',
      'sweater',
      'hoodie',
      'seragam',
    ],
    ['hijab', 'jilbab', 'kerudung', 'pashmina', 'scarf', 'mukena'],
    ['tas', 'ransel', 'backpack', 'selempang', 'tote bag', 'dompet'],
    ['sepatu', 'alas kaki', 'sneakers', 'sandal', 'flat shoes'],
    [
      'buku',
      'bacaan',
      'novel',
      'komik',
      'modul',
      'referensi',
      'textbook',
      'pelajaran',
    ],
    [
      'alat tulis',
      'atk',
      'stationery',
      'pensil',
      'pulpen',
      'pena',
      'penghapus',
      'penggaris',
      'spidol',
      'notebook',
    ],
    ['elektronik', 'gadget', 'gawai', 'perangkat', 'device', 'alat elektronik'],
    ['hp', 'ponsel', 'handphone', 'smartphone', 'telepon', 'android', 'iphone'],
    ['laptop', 'komputer', 'notebook', 'pc', 'macbook'],
    ['tablet', 'ipad', 'tab'],
    ['charger', 'pengisi daya', 'adaptor', 'kabel data', 'kabel charger'],
    ['earphone', 'headset', 'headphone', 'audio', 'handsfree', 'headphone'],
    ['mouse', 'tetikus'],
    ['keyboard', 'papan ketik'],
    ['rumah', 'kos', 'kost', 'indekos', 'hunian', 'tempat tinggal'],
    [
      'perabot',
      'furnitur',
      'furniture',
      'mebel',
      'perabotan',
      'perlengkapan rumah',
    ],
    ['meja', 'desk'],
    ['kursi', 'bangku'],
    ['lemari', 'rak', 'storage'],
    ['kasur', 'ranjang', 'bed', 'spring bed', 'matras'],
    ['bantal', 'guling'],
    ['dapur', 'memasak', 'alat masak', 'peralatan masak', 'perlengkapan dapur'],
    ['panci', 'wajan', 'penggorengan'],
    ['piring', 'mangkuk', 'gelas', 'sendok', 'garpu', 'peralatan makan'],
    ['kamar mandi', 'toilet', 'sanitasi', 'perlengkapan mandi', 'alat mandi'],
    [
      'dekorasi',
      'hiasan',
      'ornamen',
      'dekor',
      'aksesoris rumah',
      'aksesori rumah',
    ],
    ['lampu', 'penerangan'],
    ['kipas', 'fan'],
    ['setrika', 'iron'],
    ['botol minum', 'tumbler', 'termos'],
  ];

  bool _matchesSearch(Produk product, String query) {
    final searchableText = [
      product.nama,
      product.deskripsi,
      product.kondisi,
      product.ukuran ?? '',
      product.bahan ?? '',
    ].join(' ').toLowerCase();
    final searchableWords = searchableText
        .split(RegExp(r'[^a-z0-9]+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final queryWords = query
        .split(RegExp(r'[^a-z0-9]+'))
        .where((word) => word.isNotEmpty)
        .toList();

    return queryWords.every((word) {
      final relatedWords = _kelompokKataTerkait
          .where(
            (group) => group.any(
              (related) => related == word || related.split(' ').contains(word),
            ),
          )
          .expand((group) => group);
      return searchableWords.any((candidate) => candidate.contains(word)) ||
          relatedWords.any(searchableText.contains);
    });
  }

  @override
  Widget build(BuildContext context) {
    final filters = ['Semua', ..._daftarSubKategori()];

    return Scaffold(
      backgroundColor: pageBg,
      body: Column(
        children: [
          _CatalogHeader(
            title: widget.title,
            controller: _searchController,
            onSearchChanged: (value) {
              setState(() => _searchQuery = value);
            },
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  if (filters.length > 1)
                    SizedBox(
                      height: 58,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        scrollDirection: Axis.horizontal,
                        itemCount: filters.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final filter = filters[index];
                          final isSelected = _selectedFilter == filter;

                          return ChoiceChip(
                            label: Text(filter),
                            selected: isSelected,
                            onSelected: (_) => _pilihFilter(filter),
                            selectedColor: reloopGreen,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : darkGreen,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            side: BorderSide.none,
                            showCheckmark: false,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          );
                        },
                      ),
                    ),
                  Expanded(
                    child: FutureBuilder<List<Produk>>(
                      future: _future,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: reloopGreen,
                            ),
                          );
                        }

                        if (snapshot.hasError) return _buildError();

                        final items = snapshot.data ?? [];
                        final query = _searchQuery.trim().toLowerCase();
                        final filteredItems = query.isEmpty
                            ? items
                            : items
                                  .where(
                                    (product) => _matchesSearch(product, query),
                                  )
                                  .toList();
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                10,
                              ),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Rekomendasi',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: darkGreen,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${filteredItems.length} barang',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: filteredItems.isEmpty
                                  ? Center(
                                      child: Text(
                                        query.isEmpty
                                            ? 'Belum ada barang di kategori ini.'
                                            : 'Produk tidak ditemukan.',
                                        textAlign: TextAlign.center,
                                      ),
                                    )
                                  : GridView.builder(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        4,
                                        16,
                                        16,
                                      ),
                                      itemCount: filteredItems.length,
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 2,
                                            crossAxisSpacing: 12,
                                            mainAxisSpacing: 14,
                                            mainAxisExtent: 238,
                                          ),
                                      itemBuilder: (context, index) {
                                        final product = filteredItems[index];
                                        return _CatalogProductCard(
                                          product: product,
                                          isFavorite: widget.favoriteIds
                                              .contains(product.id.toString()),
                                          onFavorite: () => widget.onFavorite(
                                            product.id.toString(),
                                          ),
                                          onTap: () =>
                                              widget.onOpenProduct(product),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Gagal memuat barang. Periksa koneksi dan server.',
            style: TextStyle(fontSize: 12, color: darkGreen),
          ),
          TextButton(
            onPressed: _reload,
            child: const Text(
              'Coba lagi',
              style: TextStyle(fontWeight: FontWeight.w600, color: reloopGreen),
            ),
          ),
        ],
      ),
    );
  }
}

// header katalog
class _CatalogHeader extends StatelessWidget {
  final String title;
  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;

  const _CatalogHeader({
    required this.title,
    required this.controller,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    final categoryName = title.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    return Container(
      width: double.infinity,
      color: reloopGreen,
      padding: EdgeInsets.fromLTRB(
        8,
        MediaQuery.paddingOf(context).top + 10,
        16,
        16,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 21),
          ),
          Expanded(
            child: SizedBox(
              height: 50,
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.search,
                onChanged: onSearchChanged,
                onSubmitted: (_) => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  hintText: 'Cari di $categoryName',
                  hintStyle: const TextStyle(color: Color(0xFFAAA39D)),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFFAAA39D),
                  ),
                  suffixIcon: controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            controller.clear();
                            onSearchChanged('');
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFFAAA39D),
                          ),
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
        ],
      ),
    );
  }
}

// kartu produk
class _CatalogProductCard extends StatelessWidget {
  final Produk product;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  const _CatalogProductCard({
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE9E7EB)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ProductImage(product: product, fit: BoxFit.cover),
                    Positioned(
                      top: 7,
                      right: 7,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: onFavorite,
                          customBorder: const CircleBorder(),
                          child: Padding(
                            padding: const EdgeInsets.all(7),
                            child: Icon(
                              isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              size: 19,
                              color: isFavorite ? Colors.red : darkGreen,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 9, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: darkGreen,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatRupiah(product.harga),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: reloopGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'x${product.quantity}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.black54,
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
