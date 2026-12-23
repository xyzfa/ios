import 'dart:async';

import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../models/produk.dart';
import '../services/search_history_service.dart';
import '../services/secure_preferences.dart';
import '../services/produk_service.dart';
import '../theme/reloop_theme.dart';

class SearchPage extends StatefulWidget {
  final String initialQuery;
  final Set<String> favoriteIds;
  final ValueChanged<String> onFavorite;
  final void Function(BuildContext, Produk) onOpenProduct;

  const SearchPage({
    super.key,
    this.initialQuery = '',
    required this.favoriteIds,
    required this.onFavorite,
    required this.onOpenProduct,
  });

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const _historyKey = 'search_history';
  static const _historyCacheKey = 'search_history_api_cache';
  static const _maxHistoryItems = 5;
  static List<Map<String, dynamic>> _cachedHistory = [];

  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _history = List.of(_cachedHistory);
  late Set<String> _localFavorites;
  Future<List<Produk>>? _searchFuture;
  Timer? _suggestionDebounce;
  List<String> _suggestions = [];
  bool _loadingSuggestions = false;
  String? _suggestionError;
  int _suggestionRequestId = 0;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _localFavorites = {...widget.favoriteIds};
    _searchController.text = widget.initialQuery;
    _muatRiwayat();
    if (widget.initialQuery.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _cari(widget.initialQuery);
      });
    }
  }

  @override
  void dispose() {
    _suggestionDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _muatRiwayat() async {
    try {
      final cachedQueries =
          await SecurePreferences.getStringList(_historyCacheKey) ?? [];
      if (_history.isEmpty && cachedQueries.isNotEmpty && mounted) {
        _setHistory(
          cachedQueries
              .map((query) => <String, dynamic>{'kata_kunci': query})
              .toList(),
          persist: false,
        );
      }
    } catch (error) {
      debugPrint('Gagal memuat cache riwayat pencarian: $error');
    }

    try {
      var history = await SearchHistoryService.fetch();
      if (history.isEmpty) {
        history = await _migrasiRiwayatLokal();
      }
      if (!mounted) return;
      _setHistory(history);
    } catch (error) {
      debugPrint('Gagal memuat riwayat pencarian: $error');
    }
  }

  void _setHistory(
    List<Map<String, dynamic>> history, {
    bool persist = true,
  }) {
    final limitedHistory = history.take(_maxHistoryItems).toList();
    _cachedHistory = limitedHistory;
    setState(() {
      _history = limitedHistory;
    });

    if (persist) {
      _simpanCacheRiwayat(limitedHistory);
    }
  }

  Future<void> _simpanCacheRiwayat(
    List<Map<String, dynamic>> history,
  ) async {
    try {
      final queries = history
          .map((item) => item['kata_kunci']?.toString() ?? '')
          .where((query) => query.isNotEmpty)
          .toList();
      final saved = await SecurePreferences.setStringList(
        _historyCacheKey,
        queries,
      );
      if (!saved) {
        throw StateError('Cache riwayat pencarian gagal disimpan.');
      }
    } catch (error) {
      debugPrint('Gagal menyimpan cache riwayat pencarian: $error');
    }
  }

  Future<List<Map<String, dynamic>>> _migrasiRiwayatLokal() async {
    final localHistory =
        await SecurePreferences.getStringList(_historyKey) ?? [];
    if (localHistory.isEmpty) return [];

    for (final query in localHistory.take(_maxHistoryItems).toList().reversed) {
      await SearchHistoryService.save(query);
    }
    final migratedHistory = await SearchHistoryService.fetch();
    final removed = await SecurePreferences.remove(_historyKey);
    if (!removed) {
      throw StateError('Riwayat lokal lama gagal dihapus setelah migrasi.');
    }
    await _simpanCacheRiwayat(migratedHistory);
    return migratedHistory;
  }

  Future<void> _simpanRiwayat(String query) async {
    try {
      await SearchHistoryService.save(query);
    } catch (error) {
      debugPrint('Gagal menyimpan riwayat pencarian: $error');
      return;
    }

    try {
      final history = await SearchHistoryService.fetch();
      if (mounted) _setHistory(history);
    } catch (error) {
      debugPrint('Riwayat tersimpan, tetapi daftar gagal diperbarui: $error');
    }
  }

  Future<void> _hapusSemuaRiwayat() async {
    try {
      await SearchHistoryService.clear();
      if (mounted) _setHistory([]);
    } catch (error) {
      debugPrint('Gagal menghapus seluruh riwayat pencarian: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Riwayat pencarian gagal dihapus.')),
      );
    }
  }

  void _cari([String? value]) {
    final query = (value ?? _searchController.text).trim();
    if (query.isEmpty) return;

    _suggestionDebounce?.cancel();
    _searchController.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    FocusScope.of(context).unfocus();
    setState(() {
      _query = query;
      _searchFuture = ProdukService.fetchProduk(search: query);
      _suggestions = [];
      _loadingSuggestions = false;
    });
    _simpanRiwayat(query);
  }

  void _onSearchChanged(String value) {
    final query = value.trim();
    _suggestionDebounce?.cancel();
    final requestId = ++_suggestionRequestId;
    setState(() {
      _query = query;
      _searchFuture = null;
      _suggestions = [];
      _suggestionError = null;
      _loadingSuggestions = query.isNotEmpty;
    });

    if (query.isEmpty) {
      _loadingSuggestions = false;
      return;
    }

    _suggestionDebounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final suggestions = await ProdukService.fetchProduk(search: query);
        if (!mounted || requestId != _suggestionRequestId) return;
        final names = <String>[];
        final seenNames = <String>{};
        for (final product in suggestions) {
          final name = product.nama.trim();
          if (name.isNotEmpty && seenNames.add(name.toLowerCase())) {
            names.add(name);
            if (names.length == 5) break;
          }
        }
        setState(() {
          _suggestions = names;
          _loadingSuggestions = false;
        });
      } catch (error) {
        if (!mounted || requestId != _suggestionRequestId) return;
        debugPrint('Gagal memuat saran produk: $error');
        setState(() {
          _suggestionError = 'Saran produk gagal dimuat. Periksa koneksi.';
          _loadingSuggestions = false;
        });
      }
    });
  }

  void _bukaSaran(String suggestion) {
    _cari(suggestion);
  }

  void _kembali() {
    if (_searchFuture != null) {
      _suggestionDebounce?.cancel();
      _suggestionRequestId++;
      _searchController.clear();
      setState(() {
        _query = '';
        _searchFuture = null;
        _suggestions = [];
        _suggestionError = null;
        _loadingSuggestions = false;
      });
      return;
    }

    Navigator.pop(context);
  }

  void _toggleFavorite(Produk produk) {
    final id = produk.id.toString();
    setState(() {
      if (!_localFavorites.add(id)) {
        _localFavorites.remove(id);
      }
    });
    widget.onFavorite(id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Container(
                color: Colors.white,
                child: _searchFuture == null
                    ? (_query.isEmpty ? _buildHistory() : _buildSuggestions())
                    : _buildResults(),
              ),
            ),
          ],
        ),
      ),
    );
  }

 Widget _buildHeader() {
  return Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(12, 12, 16, 20),
    child: Row(
      children: [
        IconButton(
          onPressed: _kembali,
          icon: const Icon(Icons.arrow_back, color: reloopGreen),
          tooltip: 'Kembali',
        ),
        Expanded(
          child: SizedBox(
            height: 50,
            child: Stack(
              children: [
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(
                    color: darkGreen,
                    fontSize: 14,
                    fontFamily: 'Poppins',
                  ),
                  onChanged: _onSearchChanged,
                  onSubmitted: _cari,
                  decoration: InputDecoration(
                    hintText: 'Cari barang preloved',
                    hintStyle: const TextStyle(
                      color: Color(0xFFAAA39D),
                      fontSize: 13,
                      fontFamily: 'Poppins',
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.fromLTRB(12, 12, 88, 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFD8E5DE)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFD8E5DE)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: reloopGreen,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 0,
                  bottom: 0,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          tooltip: 'Hapus teks',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            _suggestionDebounce?.cancel();
                            _suggestionRequestId++;
                            _searchController.clear();
                            setState(() {
                              _query = '';
                              _searchFuture = null;
                              _suggestions = [];
                              _suggestionError = null;
                              _loadingSuggestions = false;
                            });
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFFAAA39D),
                            size: 20,
                          ),
                        ),
                      IconButton(
                        tooltip: 'Cari',
                        visualDensity: VisualDensity.compact,
                        onPressed: _cari,
                        icon: const Icon(
                          Icons.search_rounded,
                          color: reloopGreen,
                          size: 22,
                        ),
                      ),
                    ],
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

  Widget _buildPlainTextTile(String text, VoidCallback onTap) {
  return InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF222222),
          ),
        ),
      ),
    ),
  );
}

  Widget _buildSuggestions() {
    if (_loadingSuggestions) {
      return const Center(child: CircularProgressIndicator(color: reloopGreen));
    }
    if (_suggestionError != null) {
      return Center(
        child: Text(
          _suggestionError!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: darkGreen),
        ),
      );
    }
    if (_suggestions.isEmpty) {
      return Center(
        child: Text(
          'Tidak ada rekomendasi untuk "$_query".',
          textAlign: TextAlign.center,
          style: const TextStyle(color: darkGreen),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: _suggestions.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, thickness: 1, color: Color(0xFFEDEDED)),
      itemBuilder: (context, index) => _buildPlainTextTile(
        _suggestions[index],
        () => _bukaSaran(_suggestions[index]),
      ),
    );
    }

  Widget _buildHistory() {
  if (_history.isEmpty) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Cari barang yang kamu inginkan',
          textAlign: TextAlign.center,
          style: TextStyle(color: darkGreen, fontSize: 16),
        ),
      ),
    );
  }

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      children: [
        for (var index = 0; index < _history.length; index++)
          Column(
            children: [
              _buildPlainTextTile(
                _history[index]['kata_kunci']?.toString() ?? '',
                () => _cari(_history[index]['kata_kunci']?.toString() ?? ''),
              ),
              if (index < _history.length - 1)
                const Divider(height: 1, thickness: 1, color: Color(0xFFEDEDED)),
            ],
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _hapusSemuaRiwayat,
              style: TextButton.styleFrom(
                foregroundColor: reloopGreen,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              ),
             child: const Center(
              child: Text(
                'Hapus riwayat pencarian',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResults() {
    return FutureBuilder<List<Produk>>(
      future: _searchFuture,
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
                  'Pencarian gagal dimuat. Periksa koneksi dan server.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: darkGreen),
                ),
                TextButton(
                  onPressed: () => _cari(_query),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          );
        }

        final results = snapshot.data ?? [];

        if (results.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Tidak ada hasil untuk "$_query".',
                textAlign: TextAlign.center,
                style: const TextStyle(color: darkGreen, fontSize: 16),
              ),
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          itemCount: results.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 16,
            childAspectRatio: 0.72,
          ),
          itemBuilder: (context, index) {
            final produk = results[index];
            final id = produk.id.toString();
            return _SearchProductCard(
              produk: produk,
              isFavorite: _localFavorites.contains(id),
              onFavorite: () => _toggleFavorite(produk),
              onTap: () => widget.onOpenProduct(context, produk),
            );
          },
        );
      },
    );
  }
}

class _SearchProductCard extends StatelessWidget {
  final Produk produk;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  const _SearchProductCard({
    required this.produk,
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 7,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    produk.gambarUrl == null
                        ? const ColoredBox(
                            color: sageGreen,
                            child: Icon(
                              Icons.image_outlined,
                              size: 48,
                              color: darkGreen,
                            ),
                          )
                        : Image.network(
                            produk.gambarUrl!,
                            fit: BoxFit.cover,
                            headers: ApiConfig.imageRequestHeaders(
                              produk.gambarUrl!,
                            ),
                            errorBuilder: (context, error, stackTrace) =>
                                const ColoredBox(
                                  color: sageGreen,
                                  child: Icon(
                                    Icons.image_outlined,
                                    size: 48,
                                    color: darkGreen,
                                  ),
                                ),
                          ),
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
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produk.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: darkGreen,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatRupiah(produk.harga),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: reloopGreen,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      produk.kondisi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF82788B),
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
}
