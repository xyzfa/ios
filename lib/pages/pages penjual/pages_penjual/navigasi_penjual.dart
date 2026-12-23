import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../config/api_config.dart';
import '../../../models/produk.dart';
import '../../../theme/reloop_theme.dart';
import '../../../services/seller_revenue_service.dart';
import '../../../services/session.dart';
import '../../../widgets/notification_bell.dart';
import '../../account_page.dart';
import '../../messages_page.dart';
import 'seller_add_product_page.dart';
import 'seller_revenue_page.dart';
import 'seller_store_pages.dart';
import '../../../services/seller_produk_service.dart';

class NavigasiPenjual extends StatefulWidget {
  const NavigasiPenjual({
    super.key,
    required this.onSwitchRole,
    required this.onOpenNotifications,
    this.onOpenFavorites,
    this.onOpenPasswordEditor,
    this.onOpenOrderHistory,
    this.onOpenMyOrders,
    this.initialSelectedIndex = 0,
  });

  final VoidCallback? onSwitchRole;
  final Future<void> Function() onOpenNotifications;
  final VoidCallback? onOpenFavorites;
  final VoidCallback? onOpenPasswordEditor;
  final VoidCallback? onOpenOrderHistory;
  final VoidCallback? onOpenMyOrders;
  final int initialSelectedIndex;

  @override
  State<NavigasiPenjual> createState() => _NavigasiPenjualState();
}

class _NavigasiPenjualState extends State<NavigasiPenjual> {
  int _selectedIndex = 0;
  int _orderFilter = 0;
  bool _showProducts = false;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialSelectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _showProducts
          ? SellerProductsPage(
              onBack: () => setState(() => _showProducts = false),
              onAdd: _openAddProduct,
            )
          : _SellerHome(
              onOpenNotifications: widget.onOpenNotifications,
              onOpenOrders: _openOrders,
              onOpenProducts: () => setState(() => _showProducts = true),
              onOpenHistory: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const SellerRevenuePage(),
                ),
              ),
            ),
      const MessagesPage(isSeller: true),
      SellerOrdersPage(
        // Recreate the preserved IndexedStack page when the seller navigates;
        // its initState fetches the current order list from the API.
        key: UniqueKey(),
        initialFilter: _orderFilter,
      ),
      AccountPage(
        isSeller: true,
        sellerActivated: true,
        onSwitchRole: widget.onSwitchRole,
        onOpenFavorites: widget.onOpenFavorites,
        onOpenPasswordEditor: widget.onOpenPasswordEditor,
        onOpenOrderHistory: widget.onOpenOrderHistory,
        onOpenMyOrders: widget.onOpenMyOrders,
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: reloopGreen,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: reloopGreen,
        body: SafeArea(
          top: false,
          bottom: false,
          child: ColoredBox(
            color: pageBg,
            child: IndexedStack(index: _selectedIndex, children: pages),
          ),
        ),
        bottomNavigationBar: _SellerNavigationBar(
          selectedIndex: _selectedIndex,
          onSelected: (index) => setState(() {
            _showProducts = false;
            _selectedIndex = index;
          }),
          onAdd: _openAddProduct,
        ),
      ),
    );
  }

  void _openOrders(int filter) {
    setState(() {
      _orderFilter = filter;
      _selectedIndex = 2;
      _showProducts = false;
    });
  }

  Future<void> _openAddProduct() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const SellerJualBarangPage()),
    );
    try {
      await SellerProdukService.fetchProdukSaya();
    } catch (_) {}
  }
}

class _SellerHome extends StatelessWidget {
  const _SellerHome({
    required this.onOpenNotifications,
    required this.onOpenOrders,
    required this.onOpenProducts,
    required this.onOpenHistory,
  });
  final Future<void> Function() onOpenNotifications;
  final ValueChanged<int> onOpenOrders;
  final VoidCallback onOpenProducts;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverToBoxAdapter(
        child: _SellerHeader(onOpenNotifications: onOpenNotifications),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            _SectionTitle(
              title: 'Pendapatan',
              action: 'Riwayat',
              onTap: onOpenHistory,
            ),
            const SizedBox(height: 8),
            _FinanceCard(),
            const SizedBox(height: 14),
            _SectionTitle(
              title: 'Status pesanan',
              action: 'Lihat semua',
              onTap: () => onOpenOrders(0),
            ),
            const SizedBox(height: 8),
            _OrderStatusCard(onTap: onOpenOrders),
            const SizedBox(height: 14),
            _SectionTitle(
              title: 'Produk saya',
              action: 'Kelola produk',
              onTap: onOpenProducts,
            ),
            const SizedBox(height: 8),
            const _ProductsPreview(),
          ]),
        ),
      ),
    ],
  );
}

class _SellerHeader extends StatelessWidget {
  const _SellerHeader({required this.onOpenNotifications});

  final Future<void> Function() onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      color: reloopGreen,
      padding: EdgeInsets.fromLTRB(16, topInset + 14, 16, 18),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 25,
            backgroundColor: Colors.white,
            child: Icon(Icons.storefront, color: reloopGreen, size: 27),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${Session.nama.trim().isEmpty ? 'Penjual' : Session.nama.trim()}!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Yuk, mulai jualan sekarang!',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
          NotificationBell(onPressed: onOpenNotifications),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.action,
    required this.onTap,
  });
  final String title;
  final String action;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        title,
        style: const TextStyle(
          color: darkGreen,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
      const Spacer(),
      TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          action,
          style: const TextStyle(color: reloopGreen, fontSize: 12),
        ),
      ),
    ],
  );
}

class _FinanceCard extends StatelessWidget {
  const _FinanceCard();
  @override
  Widget build(BuildContext context) => _CardShell(
    child: FutureBuilder<Map<String, dynamic>>(
      future: SellerRevenueService.fetch(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: LinearProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Text(
            'Ringkasan pendapatan gagal dimuat. Buka Riwayat untuk mencoba lagi.',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          );
        }
        final data = snapshot.data ?? const <String, dynamic>{};
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _RevenueValue(
                    label: 'Minggu ini',
                    value: _sellerRupiah(data['pendapatan_minggu_ini']),
                    icon: Icons.date_range_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _RevenueValue(
                    label: 'Bulan ini',
                    value: _sellerRupiah(data['pendapatan_bulan_ini']),
                    icon: Icons.calendar_month_outlined,
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1),
            ),
            Row(
              children: [
                const Icon(
                  Icons.storefront_outlined,
                  color: reloopGreen,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Total penjualan selesai',
                    style: TextStyle(
                      color: darkGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  _sellerRupiah(data['total_penjualan_selesai']),
                  style: const TextStyle(
                    color: darkGreen,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Total penjualan anda saat ini.',
              style: TextStyle(color: Colors.black54, fontSize: 10),
            ),
          ],
        );
      },
    ),
  );
}

class _RevenueValue extends StatelessWidget {
  const _RevenueValue({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: reloopGreen, size: 19),
      const SizedBox(height: 7),
      Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
      const SizedBox(height: 3),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          style: const TextStyle(
            color: darkGreen,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

String _sellerRupiah(Object? value) {
  final amount = value is num ? value.round() : int.tryParse('$value') ?? 0;
  return 'Rp${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
}

class _OrderStatusCard extends StatelessWidget {
  const _OrderStatusCard({required this.onTap});
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) => _CardShell(
    child: Row(
      children: [
        Expanded(
          child: _OrderStatus(
            icon: Icons.assignment_outlined,
            title: 'Perlu disiapkan',
            subtitle: 'Atur jadwal COD',
            onTap: () => onTap(1),
          ),
        ),
        Expanded(
          child: _OrderStatus(
            icon: Icons.inventory_2_outlined,
            title: 'Siap COD',
            subtitle: 'Temui pembeli',
            onTap: () => onTap(2),
          ),
        ),
        Expanded(
          child: _OrderStatus(
            icon: Icons.check_circle_outline,
            title: 'Selesai',
            subtitle: 'Barang diserahkan',
            onTap: () => onTap(3),
          ),
        ),
      ],
    ),
  );
}

class _OrderStatus extends StatelessWidget {
  const _OrderStatus({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      child: Column(
        children: [
          Icon(icon, color: reloopGreen, size: 23),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: darkGreen,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54, fontSize: 11),
          ),
        ],
      ),
    ),
  );
}

class _ProductsPreview extends StatefulWidget {
  const _ProductsPreview();

  @override
  State<_ProductsPreview> createState() => _ProductsPreviewState();
}

class _ProductsPreviewState extends State<_ProductsPreview> {
  late Future<List<Map<String, dynamic>>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = SellerProdukService.fetchProdukSaya();
  }

  @override
  Widget build(BuildContext context) => _CardShell(
    child: FutureBuilder<List<Map<String, dynamic>>>(
      future: _productsFuture,
      builder: (context, snapshot) {
        final products = (snapshot.data ?? const <Map<String, dynamic>>[])
            .where((product) => product['status_produk'] == 'aktif')
            .take(2)
            .toList();

        return Column(
          children: [
            Row(
              children: [
                const Icon(
                  Icons.grid_view_rounded,
                  color: reloopGreen,
                  size: 26,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ValueListenableBuilder<int>(
                        valueListenable: SellerProdukService.jumlahProdukAktif,
                        builder: (_, count, _) => Text(
                          '$count produk aktif',
                          style: const TextStyle(
                            color: darkGreen,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const Text(
                        'Produk yang sedang dijual di toko anda',
                        style: TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (snapshot.hasError)
                  IconButton(
                    tooltip: 'Muat ulang produk',
                    onPressed: () => setState(
                      () => _productsFuture =
                          SellerProdukService.fetchProdukSaya(),
                    ),
                    icon: const Icon(Icons.refresh, color: reloopGreen),
                  ),
              ],
            ),
            if (snapshot.connectionState == ConnectionState.waiting) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(color: reloopGreen),
            ] else if (snapshot.hasError) ...[
              const Divider(height: 20),
              const Text(
                'Produk belum dapat dimuat. Coba muat ulang.',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ] else if (products.isEmpty) ...[
              const Divider(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Belum ada produk aktif untuk ditampilkan.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ),
            ] else ...[
              const Divider(height: 20),
              for (var index = 0; index < products.length; index++) ...[
                if (index > 0) const Divider(height: 16),
                _LiveSellerProduct(
                  productJson: products[index],
                  onTap: () => _openProduct(context, products[index]),
                ),
              ],
            ],
          ],
        );
      },
    ),
  );

  void _openProduct(BuildContext context, Map<String, dynamic> json) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => sellerProductDetailPage(json)),
    );
  }
}

class _LiveSellerProduct extends StatelessWidget {
  const _LiveSellerProduct({required this.productJson, required this.onTap});
  final Map<String, dynamic> productJson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final product = Produk.fromJson(productJson);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: product.gambarUrl == null
                      ? const ColoredBox(
                          color: Color(0xFFEAF1ED),
                          child: Icon(
                            Icons.inventory_2_outlined,
                            color: reloopGreen,
                            size: 20,
                          ),
                        )
                      : Image.network(
                          product.gambarUrl!,
                          fit: BoxFit.cover,
                          headers: ApiConfig.imageRequestHeaders(
                            product.gambarUrl!,
                          ),
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: Color(0xFFEAF1ED),
                            child: Icon(
                              Icons.inventory_2_outlined,
                              color: reloopGreen,
                              size: 20,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: darkGreen,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      formatRupiah(product.harga),
                      style: const TextStyle(
                        color: reloopGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: reloopGreen, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFCFBF8),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFE9E8E3)),
    ),
    child: child,
  );
}

class _SellerNavigationBar extends StatelessWidget {
  const _SellerNavigationBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.onAdd,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    color: reloopGreen,
    child: Row(
      children: [
        _NavigationItem(
          icon: Icons.home_outlined,
          selectedIcon: Icons.home,
          label: 'Beranda',
          selected: selectedIndex == 0,
          onTap: () => onSelected(0),
        ),
        _NavigationItem(
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long,
          label: 'Pesanan',
          selected: selectedIndex == 2,
          onTap: () => onSelected(2),
        ),
        Expanded(
          child: Center(
            child: Transform.translate(
              offset: const Offset(0, -9),
              child: Material(
                color: const Color(0xFFFFAA22),
                shape: const CircleBorder(
                  side: BorderSide(color: Colors.white, width: 3),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onAdd,
                  child: const SizedBox(
                    width: 52,
                    height: 52,
                    child: Icon(Icons.add, color: Colors.white, size: 34),
                  ),
                ),
              ),
            ),
          ),
        ),
        _NavigationItem(
          icon: Icons.chat_bubble_outline,
          selectedIcon: Icons.chat_bubble,
          label: 'Chat',
          selected: selectedIndex == 1,
          onTap: () => onSelected(1),
        ),
        _NavigationItem(
          icon: Icons.person_outline,
          selectedIcon: Icons.person,
          label: 'Akun',
          selected: selectedIndex == 3,
          onTap: () => onSelected(3),
        ),
      ],
    ),
  );
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? selectedIcon : icon, color: Colors.white, size: 23),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
