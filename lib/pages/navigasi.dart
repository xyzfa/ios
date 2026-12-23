import 'package:flutter/material.dart';

import '../models/kategori.dart';
import '../models/produk.dart';
import '../services/chat_service.dart';
import '../services/kategori_service.dart';
import '../services/session.dart';
import '../services/secure_preferences.dart';
import '../theme/reloop_theme.dart';
import 'home_page.dart';
import 'search_page.dart';
import 'detail_produk.dart';
import 'conversation_room_page.dart';
import 'categories_page.dart';
import 'catalog_page.dart';
import 'messages_page.dart';
import 'account_page.dart';
import 'notifications_page.dart';
import 'favorite.dart';
import 'edit_kata_sandi_page.dart';
import 'riwayat_pesanan_page.dart';
import 'my_order.dart';
import 'pages penjual/pages_penjual/account_role_selector_page.dart';
import 'pages penjual/pages_penjual/navigasi_penjual.dart';
import 'pages penjual/pages_penjual/seller_activation_page.dart';
import '../services/profile_service.dart';

class Navigasi extends StatefulWidget {
  const Navigasi({super.key});

  @override
  State<Navigasi> createState() => _NavigasiState();
}

class _NavigasiState extends State<Navigasi> {
  int selectedIndex = 0;
  bool _roleLoaded = false;
  bool _sellerActivated = false;
  bool _isSeller = false;

  static const _sellerActivatedKey = 'reloop_seller_activated';
  static const _favoriteIdsKey = 'reloop_favorite_product_ids';

  final Set<String> favorites = {};
  Future<void> _favoriteSaveQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final activeMode = Session.user['active_mode']?.toString();
    final isSeller = activeMode == 'penjual';
    final sellerActivated =
        await SecurePreferences.getBool(
          _accountPreferenceKey(_sellerActivatedKey),
        ) ??
        isSeller;
    final favoriteIds = await SecurePreferences.getStringList(
      _accountPreferenceKey(_favoriteIdsKey),
    );
    if (!mounted) return;
    setState(() {
      _sellerActivated = sellerActivated || isSeller;
      _isSeller = isSeller;
      favorites.addAll(
        favoriteIds ?? const [],
      );
      _roleLoaded = true;
    });
  }

  String _accountPreferenceKey(String key) {
    final accountId =
        (Session.user['id'] ?? Session.user['user_id'] ?? Session.user['email'])
            ?.toString();
    if (accountId == null || accountId.isEmpty) {
      throw StateError(
        'Tidak dapat menentukan akun untuk menyimpan preferensi.',
      );
    }
    return '${key}_$accountId';
  }

  Future<void> _switchRole() async {
    if (!_roleLoaded) return;
    if (!_sellerActivated) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              SellerActivationPage(onActivated: () => _activateSeller()),
        ),
      );
      return;
    }

    final selectedRole = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => AccountRoleSelectorPage(currentIsSeller: _isSeller),
      ),
    );
    if (selectedRole != null && selectedRole != _isSeller) {
      await _saveRole(selectedRole);
    }
  }

  Future<void> _activateSeller() async {
    try {
      final activeMode = await ProfileService.switchMode('penjual');
      Session.perbarui({'active_mode': activeMode});
      final saved = await SecurePreferences.setBool(
        _accountPreferenceKey(_sellerActivatedKey),
        true,
      );
      if (!mounted) return;
      setState(() {
        _sellerActivated = true;
        _isSeller = true;
        selectedIndex = 0;
      });
      Navigator.of(context).pop();
      if (!saved && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Mode penjual aktif, tetapi preferensi akun tidak tersimpan di perangkat.',
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _saveRole(bool isSeller) async {
    try {
      final activeMode = await ProfileService.switchMode(
        isSeller ? 'penjual' : 'pembeli',
      );
      Session.perbarui({'active_mode': activeMode});
      if (!mounted) return;
      setState(() {
        _isSeller = activeMode == 'penjual';
        selectedIndex = 0;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  void toggleFavorite(String productName) {
    setState(() {
      if (favorites.contains(productName)) {
        favorites.remove(productName);
      } else {
        favorites.add(productName);
      }
    });
    _queueFavoriteSave();
  }

  void setFavorite(String productId, bool value) {
    setState(() {
      if (value) {
        favorites.add(productId);
      } else {
        favorites.remove(productId);
      }
    });
    _queueFavoriteSave();
  }

  void _queueFavoriteSave() {
    _favoriteSaveQueue = _favoriteSaveQueue
        .then((_) async {
          final saved = await SecurePreferences.setStringList(
            _accountPreferenceKey(_favoriteIdsKey),
            favorites.toList(),
          );
          if (!saved) {
            throw StateError('Gagal menyimpan produk favorit.');
          }
        })
        .catchError((Object error, StackTrace stackTrace) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stackTrace,
              library: 'favorit',
              context: ErrorDescription('saat menyimpan produk favorit'),
            ),
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Favorit tidak dapat disimpan. Coba lagi.'),
              ),
            );
          }
        });
  }

  void openFavorites() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FavoritPage(
          favoriteIds: favorites,
          onChanged: setFavorite,
          onGoHome: () => setState(() => selectedIndex = 0),
        ),
      ),
    );
  }

  void openPasswordEditor() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditKataSandiPage()),
    );
  }

  void openOrderHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RiwayatPesananPage()),
    );
  }

  void openMyOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PesananSayaPage()),
    );
  }

  Future<void> openNotifications() async {
    final notification = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (_) => const NotificationsPage(),
      ),
    );
    if (!mounted || notification?['tipe_notifikasi']?.toString() != 'chat') {
      return;
    }

    final data = notification?['data_json'];
    final dataJson = data is Map ? Map<String, dynamic>.from(data) : null;
    final messageId = int.tryParse(dataJson?['pesan_id']?.toString() ?? '');
    if (messageId == null) return;

    try {
      final messages = await ChatService.fetchPesan(messageId);
      if (!mounted || messages.isEmpty) return;

      final message = messages.first;
      final buyer = _asMap(message['pembeli']);
      final seller = _asMap(message['penjual']);
      final product = _asMap(message['produk']);
      final currentUserId = Session.user['id']?.toString();
      final peer = buyer['id']?.toString() == currentUserId ? seller : buyer;
      final title = peer['nama']?.toString() ?? 'Percakapan';
      final subtitle =
          product['nama_barang']?.toString() ??
          product['nama']?.toString() ??
          '';

      if (!_isSeller) {
        setState(() => selectedIndex = 2);
      }
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ConversationRoomPage(
            messageId: messageId,
            title: title,
            subtitle: subtitle,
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

  Map<String, dynamic> _asMap(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  Future<void> openHomeCategory(String categoryName) async {
    var title = categoryName;
    int? kategoriId;

    if (categoryName != 'Semua') {
      try {
        final categories = await KategoriService.fetchKategori();
        final normalizedName = categoryName.toLowerCase();
        Kategori? selectedCategory;

        for (final category in categories) {
          final name = category.nama.toLowerCase();
          if ((normalizedName == 'fashion' && name.contains('fashion')) ||
              (normalizedName == 'akademik' &&
                  (name.contains('akademik') || name.contains('buku')))) {
            selectedCategory = category;
            break;
          }
        }

        if (selectedCategory == null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Kategori $categoryName tidak ditemukan.')),
          );
          return;
        }

        title = selectedCategory.nama;
        kategoriId = selectedCategory.id;
      } on Exception {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memuat kategori. Periksa koneksi dan server.'),
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => CatalogPage(
          title: title,
          kategoriId: kategoriId,
          favoriteIds: favorites,
          onFavorite: toggleFavorite,
          onOpenProduct: openProduct,
        ),
      ),
    );
  }

  void openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchPage(
          favoriteIds: favorites,
          onFavorite: toggleFavorite,
          onOpenProduct: (sourceContext, product) =>
              openProductFrom(sourceContext, product),
        ),
      ),
    );
  }

  void openProduct(Produk produk) {
    openProductFrom(context, produk);
  }

  void openProductFrom(BuildContext sourceContext, Produk produk) {
    final id = produk.id.toString();
    Navigator.push(
      sourceContext,
      MaterialPageRoute(
        builder: (_) => DetailProdukPage(
          produk: produk,
          isFavorite: favorites.contains(id),
          onFavorite: () => toggleFavorite(id),
          onGoHome: () => setState(() => selectedIndex = 0),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_roleLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_isSeller) {
      return NavigasiPenjual(
        onSwitchRole: _switchRole,
        onOpenNotifications: openNotifications,
        onOpenFavorites: openFavorites,
        onOpenPasswordEditor: openPasswordEditor,
        onOpenOrderHistory: openOrderHistory,
        onOpenMyOrders: openMyOrders,
      );
    }

    final pages = [
      HomePage(
        onOpenSearch: openSearch,
        onOpenProduct: openProduct,
        favorites: favorites,
        onFavorite: toggleFavorite,
        onOpenNotifications: openNotifications,
        onOpenCategory: openHomeCategory,
        onOpenCategories: () {
          setState(() => selectedIndex = 1);
        },
      ),
      CategoriesPage(
        favoriteIds: favorites,
        onFavorite: toggleFavorite,
        onOpenProduct: openProduct,
      ),
      const MessagesPage(),
      AccountPage(
        onOpenFavorites: openFavorites,
        onOpenPasswordEditor: openPasswordEditor,
        onOpenOrderHistory: openOrderHistory,
        onOpenMyOrders: openMyOrders,
        onSwitchRole: _switchRole,
      ),
    ];

    return Scaffold(
      // Halaman mengatur safe area masing-masing. Beranda mengecat header
      // hijau hingga status bar, sedangkan halaman lain tetap memakai SafeArea.
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        height: 76,
        backgroundColor: reloopGreen,
        indicatorColor: Colors.white.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          return TextStyle(
            fontFamily: 'Poppins',
            color: Colors.white,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          );
        }),
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: Colors.white),
            selectedIcon: Icon(Icons.home, color: Colors.white),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined, color: Colors.white),
            selectedIcon: Icon(Icons.grid_view, color: Colors.white),
            label: 'Kategori',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline, color: Colors.white),
            selectedIcon: Icon(Icons.chat_bubble, color: Colors.white),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, color: Colors.white),
            selectedIcon: Icon(Icons.person, color: Colors.white),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}
