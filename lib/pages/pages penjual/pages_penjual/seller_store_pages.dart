import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../config/api_config.dart';
import '../../../models/kategori.dart';
import '../../../models/pesanan.dart';
import '../../../models/produk.dart';
import '../../../services/kategori_service.dart';
import '../../../services/pesanan_service.dart';
import '../../../services/chat_service.dart';
import '../../../services/seller_produk_service.dart';
import '../../../services/seller_product_draft_service.dart';
import '../../../theme/reloop_theme.dart';
import 'seller_cod_pages.dart';
import 'seller_add_product_page.dart';
import '../../conversation_room_page.dart';
import '../../../widgets/order_status_badge.dart';
import 'seller_product_camera_page.dart';

const Color _sellerRejectRed = Color(0xFFD64545);

class _SellerProduct {
  const _SellerProduct({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.category,
    required this.quantity,
    required this.status,
    required this.createdAt,
    required this.description,
    required this.categoryId,
    required this.condition,
    required this.size,
    required this.material,
    this.verificationStatus,
    this.rejectionReason,
    required this.customCategory,
    required this.images,
    this.isLocalDraft = false,
    this.tunaiTersedia = true,
    this.qrisTersedia = false,
  });

  factory _SellerProduct.fromJson(Map<String, dynamic> json) {
    final category = json['kategori'] as Map<String, dynamic>?;
    final rawImages = json['gambar_produk'] ?? json['gambarProduk'];
    final images = rawImages is List
        ? rawImages
              .whereType<Map>()
              .map((image) => Map<String, dynamic>.from(image))
              .toList()
        : <Map<String, dynamic>>[];
    final primaryImages = images.where((image) {
      final value = image['is_primary'];
      return value == true || value == 1 || value?.toString() == '1';
    });
    final primary = primaryImages.isNotEmpty
        ? primaryImages.first
        : images.isEmpty
        ? null
        : images.first;
    final rawImage =
        (primary?['gambar_url'] ?? primary?['url'] ?? json['gambar_url'])
            ?.toString();
    final image = rawImage == null || rawImage.trim().isEmpty
        ? null
        : ApiConfig.storageImageUrl(rawImage);
    final imageUrls = images
        .map((image) => image['gambar_url']?.toString())
        .whereType<String>()
        .where((path) => path.trim().isNotEmpty)
        .map(ApiConfig.storageImageUrl)
        .toList();
    final statusProduk = json['status_produk']?.toString();
    final verification = json['status_verifikasi']?.toString();
    final isLocalDraft = json['_is_local_draft'] == true;
    final status = isLocalDraft
        ? 'Draf'
        : verification == 'menunggu'
        ? 'Proses'
        : verification == 'ditolak'
        ? 'Ditolak'
        : statusProduk == 'terjual'
        ? 'Terjual'
        : statusProduk == 'aktif' && verification == 'disetujui'
        ? 'Aktif'
        : 'Draf';
    final harga = double.tryParse(json['harga']?.toString() ?? '') ?? 0;

    return _SellerProduct(
      id: (json['produk_id'] as num).toInt(),
      name: json['nama_barang']?.toString() ?? 'Produk',
      price: formatRupiah(harga),
      image: image,
      category: category?['nama_kategori']?.toString() ?? 'Lainnya',
      quantity: 1,
      status: status,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime(2000),
      description: json['deskripsi']?.toString() ?? '',
      categoryId: int.tryParse(json['kategori_id']?.toString() ?? ''),
      condition: json['kondisi']?.toString() ?? 'baik',
      size: json['ukuran']?.toString(),
      material: json['bahan']?.toString(),
      verificationStatus: json['status_verifikasi']?.toString(),
      rejectionReason: json['alasan_penolakan']?.toString(),
      customCategory: json['kategori_lainnya']?.toString(),
      images: imageUrls,
      isLocalDraft: isLocalDraft,
      tunaiTersedia: json['tunai_tersedia'] == null
          ? true
          : json['tunai_tersedia'] == true ||
                json['tunai_tersedia'] == 1 ||
                json['tunai_tersedia'].toString() == '1',
      qrisTersedia:
          json['qris_tersedia'] == true ||
          json['qris_tersedia'] == 1 ||
          json['qris_tersedia']?.toString() == '1',
    );
  }

  final int id;
  final String name;
  final String price;
  final String? image;
  final String category;
  final int quantity;
  final String status;
  final DateTime createdAt;
  final String description;
  final int? categoryId;
  final String condition;
  final String? size;
  final String? material;
  final String? verificationStatus;
  final String? rejectionReason;
  final String? customCategory;
  final List<String> images;
  final bool isLocalDraft;
  final bool tunaiTersedia;
  final bool qrisTersedia;

  _SellerProduct copyWith({
    String? name,
    String? price,
    String? category,
    int? quantity,
    String? description,
    int? categoryId,
    String? condition,
    String? size,
    String? material,
    String? customCategory,
    List<String>? images,
  }) => _SellerProduct(
    id: id,
    name: name ?? this.name,
    price: price ?? this.price,
    image: image,
    category: category ?? this.category,
    quantity: quantity ?? this.quantity,
    status: status,
    createdAt: createdAt,
    description: description ?? this.description,
    categoryId: categoryId ?? this.categoryId,
    condition: condition ?? this.condition,
    size: size ?? this.size,
    material: material ?? this.material,
    customCategory: customCategory ?? this.customCategory,
    images: images ?? this.images,
    isLocalDraft: isLocalDraft,
    tunaiTersedia: tunaiTersedia,
    qrisTersedia: qrisTersedia,
  );
}

class SellerOrdersPage extends StatefulWidget {
  const SellerOrdersPage({super.key, this.initialFilter = 0});
  final int initialFilter;

  @override
  State<SellerOrdersPage> createState() => _SellerOrdersPageState();
}

class _SellerOrdersPageState extends State<SellerOrdersPage> {
  late int _filter;
  late Future<List<Pesanan>> _ordersFuture;
  String _query = '';
  bool _processing = false;
  final _tabs = const ['Semua', 'Perlu disiapkan', 'Siap COD', 'Selesai'];

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter.clamp(0, _tabs.length - 1);
    _ordersFuture = PesananService.fetchPesananMasuk();
  }

  void _reload() {
    final future = PesananService.fetchPesananMasuk();
    setState(() {
      _ordersFuture = future;
    });
  }

  Future<void> _refresh() async {
    final future = PesananService.fetchPesananMasuk();
    setState(() {
      _ordersFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // The FutureBuilder displays the API error in the orders list.
    }
  }

  bool _matchesStatus(Pesanan order, int filter) => switch (filter) {
    1 => const {
      'menunggu_konfirmasi',
      'diterima',
      'menunggu_jadwal',
    }.contains(order.status),
    2 => const {
      'dijadwalkan',
      'menuju_lokasi',
      'siap_cod',
      'bertemu',
      'pemeriksaan_barang',
      'menunggu_pembayaran',
    }.contains(order.status),
    3 => order.status == 'selesai',
    _ => true,
  };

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
          'Pesanan',
          style: TextStyle(
            fontFamily: 'Poppins',
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: FutureBuilder<List<Pesanan>>(
        future: _ordersFuture,
        builder: (context, snapshot) {
          final allOrders = snapshot.data ?? const <Pesanan>[];
          final orders = allOrders
              .where((order) => _matchesStatus(order, _filter))
              .where((order) {
                final searchable =
                    '${order.namaProduk} ${order.namaPembeli} ${order.id}'
                        .toLowerCase();
                return searchable.contains(_query.trim().toLowerCase());
              })
              .toList();

          return RefreshIndicator(
            color: reloopGreen,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                const Text(
                  'Kelola pesanan dan atur pertemuan COD dengan pembeli.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _tabs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final count = allOrders
                          .where((order) => _matchesStatus(order, index))
                          .length;
                      final selected = _filter == index;
                      return ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_tabs[index]),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? Colors.white.withValues(alpha: 0.2)
                                    : const Color(0xFFEAF1ED),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$count',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: selected ? Colors.white : darkGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                        selected: selected,
                        onSelected: (_) => setState(() => _filter = index),
                        showCheckmark: false,
                        selectedColor: reloopGreen,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: selected
                              ? reloopGreen
                              : const Color(0xFFE2EAE5),
                        ),
                        labelStyle: TextStyle(
                          fontFamily: 'Poppins',
                          color: selected ? Colors.white : darkGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari pesanan atau nama pembeli',
                    hintStyle: const TextStyle(
                      color: Color(0xFFAAA39D),
                      fontSize: 12,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFFAAA39D),
                      size: 20,
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 42,
                      minHeight: 42,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFFF5F7F5),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 18),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: CircularProgressIndicator(color: reloopGreen),
                    ),
                  )
                else if (snapshot.hasError)
                  _panel(
                    Column(
                      children: [
                        Text(
                          snapshot.error.toString().replaceFirst(
                            'Exception: ',
                            '',
                          ),
                          textAlign: TextAlign.center,
                          style: _muted,
                        ),
                        TextButton.icon(
                          onPressed: _reload,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Text(
                    '${orders.length} pesanan',
                    style: _heading.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  ...orders.map(
                    (order) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _sellerOrderCard(order),
                    ),
                  ),
                  if (orders.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            color: Color(0xFFB6C7BD),
                            size: 42,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _query.trim().isEmpty
                                ? 'Belum ada pesanan pada kategori ini.'
                                : 'Pesanan tidak ditemukan.',
                            textAlign: TextAlign.center,
                            style: _muted,
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sellerOrderCard(Pesanan order) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2EAE5)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0C193B2B),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Pesanan #${order.id}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Colors.black54,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            _orderStatusPill(order),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 70,
                height: 70,
                child: order.gambarUrl == null
                    ? const ColoredBox(
                        color: Color(0xFFEAF1ED),
                        child: Icon(
                          Icons.shopping_bag_outlined,
                          color: reloopGreen,
                        ),
                      )
                    : Image.network(
                        order.gambarUrl!,
                        fit: BoxFit.cover,
                        headers: ApiConfig.imageRequestHeaders(
                          order.gambarUrl!,
                        ),
                        errorBuilder: (_, _, _) => const ColoredBox(
                          color: Color(0xFFEAF1ED),
                          child: Icon(
                            Icons.shopping_bag_outlined,
                            color: reloopGreen,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.namaProduk,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _heading.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${order.quantity} barang · ${formatRupiah(order.totalHarga)}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: reloopGreen,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Pembeli: ${order.namaPembeli}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _muted,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (const {'diterima', 'menunggu_jadwal'}.contains(order.status)) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _processing ? null : () => _chatPembeli(order),
              style: OutlinedButton.styleFrom(
                foregroundColor: reloopGreen,
                side: const BorderSide(color: reloopGreen),
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text(
                'Chat dengan pembeli',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
        if (order.jadwalCod != null && order.status != 'selesai') ...[
          const SizedBox(height: 12),
          _codAppointmentSummary(order),
        ],
        if (order.status == 'menunggu_konfirmasi') ...[
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _sellerRejectRed,
                    side: const BorderSide(color: _sellerRejectRed),
                    textStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _processing
                      ? null
                      : () => _updateStatus(order, accept: false),
                  child: const Text(
                    'Tolak Pesanan',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: reloopGreen,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _processing
                      ? null
                      : () => _updateStatus(order, accept: true),
                  child: const Text(
                    'Terima Pesanan',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        if (order.status == 'dijadwalkan') ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _processing ? null : () => _markReadyCod(order),
              style: FilledButton.styleFrom(
                backgroundColor: reloopGreen,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text(
                'Konfirmasi siap COD',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
        if (order.status == 'siap_cod' &&
            order.penjualSudahKonfirmasiSelesai) ...[
          const SizedBox(height: 10),
          _orderNotice(
            Icons.check_circle_outline,
            'Konfirmasi tersimpan',
            'Menunggu pembeli mengonfirmasi transaksi selesai.',
          ),
        ],
        if (order.status == 'siap_cod' &&
            !order.penjualSudahKonfirmasiSelesai) ...[
          const SizedBox(height: 10),
          _orderNotice(
            Icons.handshake_outlined,
            'Pesanan siap COD',
            'Temui pembeli sesuai waktu dan lokasi yang telah disepakati.',
          ),
        ],
        if (const {'siap_cod', 'menuju_lokasi'}.contains(order.status) &&
            order.jadwalCod != null) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _processing ? null : () => _activateCodLocation(order),
              style: FilledButton.styleFrom(
                backgroundColor: reloopGreen,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.share_location_outlined),
              label: const Text(
                'Lihat detail & aktifkan lokasi',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
        if (order.status == 'diterima' ||
            order.status == 'menunggu_jadwal') ...[
          const SizedBox(height: 10),
          const Text(
            'Sepakati waktu dan titik temu melalui chat, lalu tentukan jadwal COD.',
            style: _muted,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _processing ? null : () => _schedule(order),
              style: FilledButton.styleFrom(
                backgroundColor: reloopGreen,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text(
                'Tentukan jadwal COD',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
        if (order.status == 'dijadwalkan') ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _processing ? null : () => _schedule(order),
              style: OutlinedButton.styleFrom(
                foregroundColor: reloopGreen,
                side: const BorderSide(color: reloopGreen),
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.edit_calendar_outlined),
              label: const Text(
                'Ubah jadwal COD',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _codAppointmentSummary(Pesanan order) {
    final schedule = order.jadwalCod!;
    final date = schedule['tanggal']?.toString() ?? '-';
    final time = schedule['waktu']?.toString() ?? '-';
    final location =
        (schedule['nama_titik'] ?? schedule['lokasi'])?.toString() ?? '-';
    final scheduleCancelled = schedule['status_jadwal'] == 'dibatalkan';
    final requestedDate = schedule['tanggal']?.toString();
    final requestedTime = schedule['waktu']?.toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8F5),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE2EAE5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Jadwal pertemuan COD',
            style: TextStyle(
              fontFamily: 'Poppins',
              color: darkGreen,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _codInfoRow(Icons.calendar_month_outlined, '$date · $time'),
          const SizedBox(height: 8),
          _codInfoRow(Icons.location_on_outlined, location),
          if (scheduleCancelled) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7E8),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jadwal COD dibatalkan pembeli',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$requestedDate · $requestedTime',
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _codInfoRow(IconData icon, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 17, color: reloopGreen),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            height: 1.4,
            color: darkGreen,
          ),
        ),
      ),
    ],
  );

  Widget _orderNotice(IconData icon, String title, String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF6F0),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: reloopGreen),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: darkGreen,
                ),
              ),
              const SizedBox(height: 2),
              Text(message, style: _muted),
            ],
          ),
        ),
      ],
    ),
  );

  Future<void> _activateCodLocation(Pesanan order) async {
    final schedule = order.jadwalCod;
    if (schedule == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mulai pelacakan COD?'),
        content: const Text(
          'Jika dilanjutkan, lokasi perangkatmu akan dibagikan kepada pembeli '
          'selama pelacakan COD aktif.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final date =
        DateTime.tryParse(schedule['tanggal']?.toString() ?? '') ??
        DateTime.now();
    final timeParts = (schedule['waktu']?.toString() ?? '').split(':');
    final time = TimeOfDay(
      hour: int.tryParse(timeParts.firstOrNull ?? '') ?? 10,
      minute: int.tryParse(timeParts.length > 1 ? timeParts[1] : '') ?? 0,
    );
    final location = (schedule['nama_titik'] ?? schedule['lokasi'] ?? '-')
        .toString();

    setState(() => _processing = true);
    try {
      final completed = await bukaPelacakanCod(
        context,
        orderId: order.id.toString(),
        destination: location,
        productName: order.namaProduk,
        price: formatRupiah(order.totalHarga),
        appointment: CodAppointment(
          date: date,
          time: time,
          location: location,
          note: schedule['catatan']?.toString() ?? '',
          latitude:
              double.tryParse(schedule['latitude']?.toString() ?? '') ?? 0,
          longitude:
              double.tryParse(schedule['longitude']?.toString() ?? '') ?? 0,
        ),
        isSeller: true,
        paymentMethod: order.metodePembayaran,
        alreadyConfirmed: order.penjualSudahKonfirmasiSelesai,
        hasPaymentProof: order.buktiPembayaranPath?.isNotEmpty == true,
        imageUrl: order.gambarUrl,
      );
      if (mounted) {
        if (completed == true) {
          setState(() => _filter = 3);
        } else {
          try {
            final latestOrder = await PesananService.fetchDetail(order.id);
            if (mounted && latestOrder.status == 'dibatalkan') {
              setState(() => _filter = 0);
            }
          } catch (_) {
            // Tetap muat ulang daftar jika detail terbaru gagal diperiksa.
          }
        }
        if (mounted) _reload();
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _markReadyCod(Pesanan order) async {
    setState(() => _processing = true);
    try {
      await PesananService.tandaiSiapCod(order.id);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan dikonfirmasi siap COD.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _schedule(Pesanan order) async {
    final appointment = await Navigator.push<CodAppointment>(
      context,
      MaterialPageRoute<CodAppointment>(
        builder: (_) => CodSchedulePage(
          orderId: order.id.toString(),
          productName: order.namaProduk,
          initialLatitude: double.tryParse(
            order.jadwalCod?['latitude']?.toString() ?? '',
          ),
          initialLongitude: double.tryParse(
            order.jadwalCod?['longitude']?.toString() ?? '',
          ),
        ),
      ),
    );
    if (appointment == null || !mounted) return;
    setState(() => _filter = 2);
    _reload();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Jadwal COD berhasil disimpan. Pesanan ada di tab Siap COD.',
        ),
      ),
    );
  }

  Future<void> _chatPembeli(Pesanan order) async {
    setState(() => _processing = true);
    try {
      final message = await ChatService.mulaiDariPesanan(order.id);
      final messageId = int.tryParse(message['pesan_id']?.toString() ?? '');
      if (messageId == null || !mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ConversationRoomPage(
            messageId: messageId,
            title: order.namaPembeli,
            subtitle: order.namaProduk,
          ),
        ),
      );
      if (mounted) _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _updateStatus(Pesanan order, {required bool accept}) async {
    if (!accept) {
      final controller = TextEditingController();
      final reason = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Alasan menolak pesanan?'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            maxLength: 1000,
            decoration: const InputDecoration(
              hintText: 'Tuliskan alasan untuk pembeli',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Alasan wajib diisi.')),
                  );
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              style: FilledButton.styleFrom(backgroundColor: _sellerRejectRed),
              child: const Text('Tolak pesanan'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (reason == null || !mounted) return;
      await _processOrderStatus(order, accept: false, rejectionReason: reason);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Terima pesanan?',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        content: Text(
          'Yakin ingin menerima pesanan dari ${order.namaPembeli}?',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _sellerRejectRed,
              side: const BorderSide(color: _sellerRejectRed),
            ),
            child: const Text('Batal', style: TextStyle(fontFamily: 'Poppins')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: reloopGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Konfirmasi',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _processOrderStatus(order, accept: true);
  }

  Future<void> _processOrderStatus(
    Pesanan order, {
    required bool accept,
    String? rejectionReason,
  }) async {
    setState(() => _processing = true);
    try {
      if (accept) {
        await PesananService.terimaPesanan(order.id);
      } else {
        await PesananService.tolakPesanan(order.id, rejectionReason!);
      }
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(accept ? 'Pesanan diterima.' : 'Pesanan ditolak.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }
}

class SellerProductsPage extends StatefulWidget {
  const SellerProductsPage({
    super.key,
    this.initialProductId,
    required this.onBack,
    required this.onAdd,
  });
  final VoidCallback onBack;
  final Future<void> Function() onAdd;
  final int? initialProductId;
  @override
  State<SellerProductsPage> createState() => _SellerProductsPageState();
}

class _SellerProductsPageState extends State<SellerProductsPage> {
  int _filter = 1;
  bool _sortNewestFirst = true;
  bool _loading = true;
  String? _loadError;
  String _query = '';
  final _filters = const ['Proses', 'Aktif', 'Terjual', 'Draf', 'Ditolak'];
  final List<_SellerProduct> _products = [];
  bool _initialProductOpened = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final data = await SellerProdukService.fetchProdukSaya();
      final draft = await SellerProductDraftService.load();
      if (!mounted) return;
      setState(() {
        _products
          ..clear()
          ..addAll(
            data
                .where(
                  (item) =>
                      item['status_produk'] != 'tidak aktif' ||
                      item['status_verifikasi'] == 'menunggu' ||
                      item['status_verifikasi'] == 'ditolak',
                )
                .map(_SellerProduct.fromJson),
          );
        if (draft != null) {
          _products.add(
            _SellerProduct.fromJson({
              '_is_local_draft': true,
              'produk_id': -1,
              'nama_barang': draft['nama']?.toString() ?? 'Draft produk',
              'harga':
                  double.tryParse(
                    draft['harga']?.toString().replaceAll('.', '') ?? '',
                  ) ??
                  0,
              'kategori_id': draft['kategori_id'],
              'kategori_lainnya': draft['kategori_lainnya'],
              'kondisi': draft['kondisi'],
              'deskripsi': draft['deskripsi'],
              'created_at': draft['updated_at'],
            }),
          );
        }
        _loading = false;
      });
      if (!_initialProductOpened && widget.initialProductId != null) {
        _initialProductOpened = true;
        _SellerProduct? productToOpen;
        for (final product in _products) {
          if (product.id == widget.initialProductId) {
            productToOpen = product;
            break;
          }
        }
        if (productToOpen != null) {
          final selectedProduct = productToOpen;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _openDetail(selectedProduct);
          });
        }
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _addProduct() async {
    await widget.onAdd();
    if (mounted) await _loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    final searched = _products
        .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    final visible =
        searched.where((p) => p.status == _filters[_filter]).toList()..sort(
          (a, b) => _sortNewestFirst
              ? b.createdAt.compareTo(a.createdAt)
              : a.createdAt.compareTo(b.createdAt),
        );
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Kembali ke beranda',
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBack,
        ),
        title: const Text(
          'Produk Saya',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
        actions: [
          TextButton(
            onPressed: _addProduct,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text(
              'Tambah',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _panel(
              Row(
                children: [
                  const Icon(Icons.grid_view_rounded, color: reloopGreen),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ValueListenableBuilder<int>(
                          valueListenable:
                              SellerProdukService.jumlahProdukAktif,
                          builder: (_, count, _) =>
                              Text('$count produk', style: _heading),
                        ),
                        const Text(
                          'Sedang dijual di toko kamu. Kelola agar tetap menarik.',
                          style: _muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: TextField(
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Cari produk',
                  hintStyle: const TextStyle(
                    color: Color(0xFFAAA39D),
                    fontSize: 12,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFFAAA39D),
                    size: 20,
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 42,
                    minHeight: 42,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: Color(0xFFE2EAE5)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: Color(0xFFE2EAE5)),
                  ),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(
                  _filters.length,
                  (i) => Padding(
                    padding: EdgeInsets.only(
                      right: i == _filters.length - 1 ? 0 : 7,
                    ),
                    child: OutlinedButton(
                      onPressed: () => setState(() => _filter = i),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _filter == i
                            ? reloopGreen
                            : Colors.white,
                        foregroundColor: _filter == i
                            ? Colors.white
                            : darkGreen,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      child: Text(
                        _filters[i],
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  _filter == 0
                      ? 'Menunggu Persetujuan'
                      : 'Produk ${_filters[_filter]}',
                  style: _heading,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _sortNewestFirst = !_sortNewestFirst),
                  icon: Icon(
                    _sortNewestFirst
                        ? Icons.south_rounded
                        : Icons.north_rounded,
                    size: 16,
                  ),
                  label: Text(_sortNewestFirst ? 'Terbaru' : 'Terlama'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(
                  child: CircularProgressIndicator(color: reloopGreen),
                ),
              ),
            if (!_loading && _loadError != null)
              _panel(
                Column(
                  children: [
                    Text(
                      _loadError!,
                      style: _muted,
                      textAlign: TextAlign.center,
                    ),
                    TextButton.icon(
                      onPressed: _loadProducts,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            if (!_loading && _loadError == null)
              ...visible.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: _productCard(
                    context,
                    p,
                    onDetail: () => _openDetail(p),
                    onEdit: () => _edit(p),
                    onDelete: () => _delete(p),
                  ),
                ),
              ),
            if (!_loading && _loadError == null && visible.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('Produk tidak ditemukan.', style: _muted),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDetail(_SellerProduct product) => Navigator.push<void>(
    context,
    MaterialPageRoute<void>(
      builder: (_) => _SellerProductDetailPage(
        product: product,
        onEdit: () {
          Navigator.of(context).pop();
          _edit(product);
        },
      ),
    ),
  );

  Future<void> _edit(_SellerProduct product) async {
    if (product.isLocalDraft) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => const SellerJualBarangPage()),
      );
      if (mounted) await _loadProducts();
      return;
    }
    final updated = await Navigator.push<_SellerProduct>(
      context,
      MaterialPageRoute<_SellerProduct>(
        builder: (_) => _SellerProductEditPage(product: product),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      final index = _products.indexOf(product);
      if (index >= 0) _products[index] = updated;
    });
  }

  Future<void> _delete(_SellerProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          product.isLocalDraft ? 'Hapus draft?' : 'Hapus dari katalog?',
          style: TextStyle(
            fontFamily: 'Poppins',
            color: darkGreen,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          product.isLocalDraft
              ? 'Draft "${product.name}" akan dihapus dari perangkat.'
              : '"${product.name}" akan disembunyikan dari katalog dan tidak dapat dibeli. Riwayat pesanan produk tetap tersimpan.',
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: reloopGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    textStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    product.isLocalDraft ? 'Hapus Draft' : 'Nonaktifkan Produk',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: reloopGreen,
                    side: const BorderSide(color: reloopGreen),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    textStyle: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Batal', textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      if (product.isLocalDraft) {
        await SellerProductDraftService.delete();
        await _loadProducts();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Draft berhasil dihapus.')),
        );
        return;
      }
      await SellerProdukService.hapusProduk(product.id);
      final data = await SellerProdukService.fetchProdukSaya();
      if (!mounted) return;
      setState(() {
        _products
          ..clear()
          ..addAll(data.map(_SellerProduct.fromJson));
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk berhasil dihapus dari daftar jual.'),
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
}

Widget _productCard(
  BuildContext context,
  _SellerProduct product, {
  required VoidCallback onDetail,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
}) => _panel(
  Column(
    children: [
      InkWell(
        onTap: onDetail,
        child: Row(
          children: [
            _ProductThumb(
              image: product.image,
              icon: Icons.inventory_2_outlined,
              size: 68,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _heading,
                  ),
                  Text(
                    product.price,
                    style: const TextStyle(
                      color: reloopGreen,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${product.category} • Stok ${product.quantity}',
                    style: _muted,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: reloopGreen),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          const Text(
            'Status produk',
            style: TextStyle(
              fontFamily: 'Poppins',
              color: Colors.black54,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          _statusPill(product.status),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: onEdit,
              style: FilledButton.styleFrom(
                backgroundColor: reloopGreen,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Edit Produk'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onDelete,
              style: OutlinedButton.styleFrom(
                foregroundColor: reloopGreen,
                side: const BorderSide(color: reloopGreen),
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: reloopGreen,
                size: 17,
              ),
              label: Text(
                product.isLocalDraft ? 'Hapus Draft' : 'Nonaktifkan Produk',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  ),
);

class _SellerProductDetailPage extends StatelessWidget {
  const _SellerProductDetailPage({required this.product, this.onEdit});
  final _SellerProduct product;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      leading: IconButton(
        tooltip: 'Kembali',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Detail Produk',
        style: TextStyle(fontFamily: 'Poppins'),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: product.image == null
              ? Container(
                  height: 250,
                  color: sageGreen,
                  child: const Icon(
                    Icons.image_not_supported_outlined,
                    size: 64,
                    color: reloopGreen,
                  ),
                )
              : Image.network(
                  product.image!,
                  height: 250,
                  fit: BoxFit.cover,
                  headers: ApiConfig.imageRequestHeaders(product.image!),
                  errorBuilder: (_, _, _) => Container(
                    height: 250,
                    color: sageGreen,
                    child: const Icon(
                      Icons.image_not_supported_outlined,
                      size: 64,
                      color: reloopGreen,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                product.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: darkGreen,
                ),
              ),
            ),
            _statusPill(product.status),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          product.price,
          style: const TextStyle(
            fontSize: 20,
            color: reloopGreen,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (product.verificationStatus == 'ditolak') ...[
          const SizedBox(height: 12),
          _panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Produk ditolak oleh admin',
                  style: TextStyle(
                    color: _sellerRejectRed,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (product.rejectionReason?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text('Alasan: ${product.rejectionReason!.trim()}'),
                ],
              ],
            ),
          ),
        ],
        if (product.verificationStatus == 'menunggu') ...[
          const SizedBox(height: 12),
          _panel(
            const Text(
              'Produk sedang diperiksa admin dan belum tampil kepada pembeli. Produk akan aktif setelah disetujui.',
              style: TextStyle(color: darkGreen, height: 1.4),
            ),
          ),
        ],
        const SizedBox(height: 14),
        _panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Informasi produk', style: _heading),
              const SizedBox(height: 10),
              _productInfoRow(
                'Kategori',
                product.categoryId == 5 &&
                        product.customCategory?.trim().isNotEmpty == true
                    ? product.customCategory!.trim()
                    : product.category,
              ),
              const SizedBox(height: 6),
              _productInfoRow('Kondisi', _conditionLabel(product.condition)),
              if (product.categoryId == 1) ...[
                if (product.material?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  _productInfoRow('Bahan', product.material!.trim()),
                ],
                if (product.size?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  _productInfoRow('Ukuran', product.size!.trim()),
                ],
              ],
              const SizedBox(height: 12),
              const Text('Deskripsi', style: _heading),
              const SizedBox(height: 5),
              Text(
                product.description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
        if (onEdit != null) ...[
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: onEdit,
              style: FilledButton.styleFrom(
                backgroundColor: reloopGreen,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit Produk'),
            ),
          ),
        ],
      ],
    ),
  );
}

Widget sellerProductDetailPage(Map<String, dynamic> productJson) =>
    _SellerProductDetailPage(product: _SellerProduct.fromJson(productJson));

Widget _productInfoRow(String label, String value) =>
    Text('$label: $value', style: _muted);

String _conditionLabel(String condition) => switch (condition) {
  'baru' => 'Baru',
  'sangat baik' => 'Sangat baik',
  'cukup_baik' => 'Cukup baik',
  _ => 'Baik',
};

class _SellerProductEditPage extends StatefulWidget {
  const _SellerProductEditPage({required this.product});
  final _SellerProduct product;
  @override
  State<_SellerProductEditPage> createState() => _SellerProductEditPageState();
}

class _SellerProductEditPageState extends State<_SellerProductEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late final TextEditingController _customCategory;
  late final TextEditingController _customSize;
  late final TextEditingController _customMaterial;
  late Future<List<Kategori>> _categoriesFuture;
  int? _categoryId;
  String _condition = 'baik';
  String? _selectedSize;
  String? _selectedMaterial;
  Uint8List? _replacementPhoto;
  bool _saving = false;
  late bool _tunaiTersedia = widget.product.tunaiTersedia;
  late bool _qrisTersedia = widget.product.qrisTersedia;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = KategoriService.fetchKategori();
    _name = TextEditingController(text: widget.product.name);
    _price = TextEditingController(
      text: widget.product.price.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    _description = TextEditingController(text: widget.product.description);
    _customCategory = TextEditingController(
      text: widget.product.customCategory ?? '',
    );
    _customSize = TextEditingController();
    _customMaterial = TextEditingController();
    _categoryId = widget.product.categoryId;
    _condition =
        const {
          'baru',
          'sangat baik',
          'baik',
          'cukup_baik',
        }.contains(widget.product.condition)
        ? widget.product.condition
        : 'baik';
    const sizes = ['S', 'M', 'L', 'XL', 'XXL'];
    final size = widget.product.size;
    if (size != null && size.isNotEmpty) {
      _selectedSize = sizes.contains(size.toUpperCase())
          ? size.toUpperCase()
          : 'Lainnya';
      if (_selectedSize == 'Lainnya') _customSize.text = size;
    }
    const materials = [
      'Katun',
      'Polyester',
      'Denim',
      'Linen',
      'Kanvas',
      'Kulit',
      'Nilon',
    ];
    final material = widget.product.material;
    if (material != null && material.isNotEmpty) {
      _selectedMaterial =
          materials.any(
            (value) => value.toLowerCase() == material.toLowerCase(),
          )
          ? materials.firstWhere(
              (value) => value.toLowerCase() == material.toLowerCase(),
            )
          : 'Lainnya';
      if (_selectedMaterial == 'Lainnya') _customMaterial.text = material;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    _customCategory.dispose();
    _customSize.dispose();
    _customMaterial.dispose();
    super.dispose();
  }

  Future<void> _takeReplacementPhoto() async {
    final result = await Navigator.push<SellerProductCameraResult>(
      context,
      MaterialPageRoute<SellerProductCameraResult>(
        builder: (_) =>
            const SellerProductCameraPage(title: 'Ganti Foto Produk'),
      ),
    );
    if (result?.photoBytes == null || !mounted) return;
    setState(() => _replacementPhoto = result!.photoBytes);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final categoryId = _categoryId;
    if (categoryId == null) return;
    final price = double.tryParse(_price.text.replaceAll('.', '').trim());
    if (price == null) return;

    setState(() => _saving = true);
    try {
      final saved = await SellerProdukService.perbaruiProduk(
        id: widget.product.id,
        kategoriId: categoryId,
        namaBarang: _name.text.trim(),
        kondisi: _condition,
        harga: price,
        deskripsi: _description.text.trim(),
        tunaiTersedia: _tunaiTersedia,
        qrisTersedia: _qrisTersedia,
        kategoriLainnya: _customCategory.text,
        ukuranPilihan: categoryId == 1 ? _selectedSize : null,
        ukuranLainnya: categoryId == 1 && _selectedSize == 'Lainnya'
            ? _customSize.text
            : null,
        bahanPilihan: categoryId == 1 ? _selectedMaterial : null,
        bahanLainnya: categoryId == 1 && _selectedMaterial == 'Lainnya'
            ? _customMaterial.text
            : null,
        fotoPengganti: _replacementPhoto,
      );
      if (!mounted) return;
      Navigator.pop(context, _SellerProduct.fromJson(saved));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      leading: IconButton(
        tooltip: 'Kembali',
        icon: const Icon(Icons.arrow_back),
        onPressed: _saving ? null : () => Navigator.pop(context),
      ),
      title: const Text('Edit Produk', style: TextStyle(fontFamily: 'Poppins')),
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _editSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Foto Barang', style: _heading),
                const SizedBox(height: 6),
                const Text(
                  'Foto lama akan dipertahankan jika tidak diganti.',
                  style: _muted,
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _replacementPhoto != null
                      ? Image.memory(
                          _replacementPhoto!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      : widget.product.image == null
                      ? Container(
                          height: 180,
                          width: double.infinity,
                          color: sageGreen,
                          child: const Icon(
                            Icons.image_outlined,
                            color: reloopGreen,
                            size: 44,
                          ),
                        )
                      : Image.network(
                          widget.product.image!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          headers: ApiConfig.imageRequestHeaders(
                            widget.product.image!,
                          ),
                          errorBuilder: (_, _, _) => Container(
                            height: 180,
                            color: sageGreen,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: reloopGreen,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _takeReplacementPhoto,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(
                    _replacementPhoto == null
                        ? 'Ganti foto barang'
                        : 'Ambil ulang foto',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: reloopGreen,
                    side: const BorderSide(color: reloopGreen),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _editSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _editField(
                  controller: _name,
                  label: 'Nama Barang',
                  hint: 'Nama barang',
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama barang wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                const Text('Kategori', style: _heading),
                const SizedBox(height: 6),
                _categoryField(),
                if (_categoryId == 5) ...[
                  const SizedBox(height: 14),
                  _editField(
                    controller: _customCategory,
                    label: 'Kategori yang dimaksud',
                    hint: 'Tuliskan kategori yang dimaksud',
                    validator: (value) =>
                        _categoryId == 5 &&
                            (value == null || value.trim().isEmpty)
                        ? 'Tuliskan kategori barang yang dimaksud.'
                        : null,
                  ),
                ],
                const SizedBox(height: 14),
                const Text('Kondisi Barang', style: _heading),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _condition,
                  decoration: _editDecoration('Pilih kondisi barang'),
                  items: const [
                    DropdownMenuItem(value: 'baru', child: Text('Baru')),
                    DropdownMenuItem(
                      value: 'sangat baik',
                      child: Text('Sangat baik'),
                    ),
                    DropdownMenuItem(value: 'baik', child: Text('Baik')),
                    DropdownMenuItem(
                      value: 'cukup_baik',
                      child: Text('Cukup baik'),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) setState(() => _condition = value);
                        },
                ),
                if (_categoryId == 1) ..._fashionEditFields(),
                const SizedBox(height: 14),
                _editField(
                  controller: _price,
                  label: 'Harga Jual (Rp)',
                  hint: 'Contoh: 50000',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final amount = int.tryParse(
                      value?.replaceAll('.', '').trim() ?? '',
                    );
                    return amount == null || amount <= 0
                        ? 'Masukkan harga yang valid.'
                        : null;
                  },
                ),
                const SizedBox(height: 14),
                _editField(
                  controller: _description,
                  label: 'Deskripsi',
                  hint: 'Jelaskan produk yang ingin Anda jual',
                  minLines: 3,
                  maxLines: 5,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Deskripsi produk wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                const Text('Metode Pembayaran', style: _heading),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tunai saat COD'),
                  value: _tunaiTersedia,
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (!value && !_qrisTersedia) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Pilih minimal satu metode pembayaran.',
                                ),
                              ),
                            );
                            return;
                          }
                          setState(() => _tunaiTersedia = value);
                        },
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('QRIS saat COD'),
                  subtitle: const Text(
                    'Gunakan QRIS milik penjual saat bertemu.',
                  ),
                  value: _qrisTersedia,
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (!value && !_tunaiTersedia) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Pilih minimal satu metode pembayaran.',
                                ),
                              ),
                            );
                            return;
                          }
                          setState(() => _qrisTersedia = value);
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: reloopGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _saving ? 'Menyimpan...' : 'Simpan Perubahan',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _categoryField() => FutureBuilder<List<Kategori>>(
    future: _categoriesFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Padding(
          padding: EdgeInsets.all(12),
          child: Center(child: CircularProgressIndicator(color: reloopGreen)),
        );
      }
      if (snapshot.hasError) {
        return Row(
          children: [
            const Expanded(
              child: Text('Kategori gagal dimuat dari server.', style: _muted),
            ),
            TextButton(
              onPressed: () => setState(
                () => _categoriesFuture = KategoriService.fetchKategori(),
              ),
              child: const Text('Coba lagi'),
            ),
          ],
        );
      }
      final categories = snapshot.data ?? const <Kategori>[];
      if (_categoryId != null &&
          !categories.any((category) => category.id == _categoryId)) {
        _categoryId = null;
      }
      return DropdownButtonFormField<int>(
        initialValue: _categoryId,
        isExpanded: true,
        decoration: _editDecoration('Pilih kategori'),
        items:
            [
                  ...categories.where((category) => category.id == 1),
                  ...categories.where((category) => category.id != 1),
                ]
                .map(
                  (category) => DropdownMenuItem<int>(
                    value: category.id,
                    child: Text(category.nama),
                  ),
                )
                .toList(),
        onChanged: _saving
            ? null
            : (value) {
                setState(() {
                  _categoryId = value;
                  if (value != 1) {
                    _selectedSize = null;
                    _selectedMaterial = null;
                    _customSize.clear();
                    _customMaterial.clear();
                  }
                  if (value != 5) _customCategory.clear();
                });
              },
        validator: (value) => value == null ? 'Pilih kategori barang.' : null,
      );
    },
  );

  List<Widget> _fashionEditFields() => [
    const SizedBox(height: 14),
    const Text('Bahan', style: _heading),
    const SizedBox(height: 6),
    DropdownButtonFormField<String>(
      initialValue: _selectedMaterial,
      decoration: _editDecoration('Pilih bahan'),
      items: const [
        DropdownMenuItem(value: 'Katun', child: Text('Katun')),
        DropdownMenuItem(value: 'Polyester', child: Text('Polyester')),
        DropdownMenuItem(value: 'Denim', child: Text('Denim')),
        DropdownMenuItem(value: 'Linen', child: Text('Linen')),
        DropdownMenuItem(value: 'Kanvas', child: Text('Kanvas')),
        DropdownMenuItem(value: 'Kulit', child: Text('Kulit')),
        DropdownMenuItem(value: 'Nilon', child: Text('Nilon')),
        DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
      ],
      onChanged: _saving
          ? null
          : (value) => setState(() => _selectedMaterial = value),
      validator: (value) =>
          value == null ? 'Pilih bahan produk fashion.' : null,
    ),
    if (_selectedMaterial == 'Lainnya') ...[
      const SizedBox(height: 10),
      _editField(
        controller: _customMaterial,
        label: 'Bahan lainnya',
        hint: 'Masukkan bahan',
        validator: (value) => value == null || value.trim().isEmpty
            ? 'Bahan produk wajib diisi.'
            : null,
      ),
    ],
    const SizedBox(height: 14),
    const Text('Ukuran', style: _heading),
    const SizedBox(height: 6),
    DropdownButtonFormField<String>(
      initialValue: _selectedSize,
      decoration: _editDecoration('Pilih ukuran'),
      items: const [
        DropdownMenuItem(value: 'S', child: Text('S')),
        DropdownMenuItem(value: 'M', child: Text('M')),
        DropdownMenuItem(value: 'L', child: Text('L')),
        DropdownMenuItem(value: 'XL', child: Text('XL')),
        DropdownMenuItem(value: 'XXL', child: Text('XXL')),
        DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
      ],
      onChanged: _saving
          ? null
          : (value) => setState(() => _selectedSize = value),
      validator: (value) =>
          value == null ? 'Pilih ukuran produk fashion.' : null,
    ),
    if (_selectedSize == 'Lainnya') ...[
      const SizedBox(height: 10),
      _editField(
        controller: _customSize,
        label: 'Ukuran lainnya',
        hint: 'Masukkan ukuran',
        validator: (value) => value == null || value.trim().isEmpty
            ? 'Ukuran produk wajib diisi.'
            : null,
      ),
    ],
  ];

  Widget _editSection({required Widget child}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE2EAE5)),
    ),
    child: child,
  );

  Widget _editField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    int? minLines,
    int? maxLines = 1,
    String? Function(String?)? validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: _heading),
      const SizedBox(height: 6),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        minLines: minLines,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        decoration: _editDecoration(hint),
        validator: validator,
      ),
    ],
  );

  InputDecoration _editDecoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFE2EAE5)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFE2EAE5)),
    ),
  );
}

class _ProductThumb extends StatelessWidget {
  const _ProductThumb({this.image, required this.icon, this.size = 54});
  final String? image;
  final IconData icon;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xFFE9E8E3),
      borderRadius: BorderRadius.circular(8),
    ),
    clipBehavior: Clip.antiAlias,
    child: image == null
        ? Icon(icon, color: reloopGreen)
        : Image.network(
            image!,
            fit: BoxFit.cover,
            headers: ApiConfig.imageRequestHeaders(image!),
            errorBuilder: (_, _, _) => Icon(icon, color: reloopGreen),
          ),
  );
}

Widget _statusPill(String text) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
  decoration: BoxDecoration(
    color: const Color(0xFFE7F7F0),
    borderRadius: BorderRadius.circular(10),
  ),
  child: Text(
    text,
    style: const TextStyle(
      fontSize: 11,
      color: reloopGreen,
      fontWeight: FontWeight.w600,
    ),
  ),
);

Widget _orderStatusPill(Pesanan order) {
  return OrderStatusBadge(order: order);
}

Widget _panel(Widget child) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(11),
  decoration: BoxDecoration(
    color: const Color(0xFFFCFBF8),
    border: Border.all(color: const Color(0xFFE9E8E3)),
    borderRadius: BorderRadius.circular(10),
  ),
  child: child,
);
const TextStyle _heading = TextStyle(
  fontSize: 14,
  color: darkGreen,
  fontWeight: FontWeight.w700,
);
const TextStyle _muted = TextStyle(fontSize: 12, color: Colors.black54);
