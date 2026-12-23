import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../services/notifikasi_service.dart';
import '../services/push_notification_service.dart';
import '../theme/reloop_theme.dart';
import 'order_detail.dart';
import 'pages penjual/pages_penjual/seller_add_product_page.dart';
import 'pages penjual/pages_penjual/seller_store_pages.dart';
import 'ulasan_penjual_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> _notifications = [];
  bool _loading = true;
  bool _markingAll = false;
  String? _error;
  Timer? _refreshTimer;
  StreamSubscription<RemoteMessage>? _pushSubscription;

  int get _unreadCount =>
      _notifications.where((item) => item['dibaca_at'] == null).length;

  @override
  void initState() {
    super.initState();
    _openNotifications();
    _pushSubscription = PushNotificationService.messages.listen((_) {
      _load(showLoading: false);
    });
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _load(showLoading: false),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _pushSubscription?.cancel();
    super.dispose();
  }

  Future<void> _openNotifications() async {
    await _load();
    if (mounted && _unreadCount > 0) {
      await _markAllRead();
    }
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() => _loading = true);
    try {
      final items = await NotifikasiService.fetch();
      if (!mounted) return;
      setState(() {
        _notifications = items;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _markRead(Map<String, dynamic> notification) async {
    final id = int.tryParse(notification['notifikasi_id']?.toString() ?? '');
    if (id == null || notification['dibaca_at'] != null) return;
    final previous = notification['dibaca_at'];
    setState(
      () => notification['dibaca_at'] = DateTime.now().toIso8601String(),
    );
    try {
      await NotifikasiService.tandaiDibaca(id);
    } catch (error) {
      if (!mounted) return;
      setState(() => notification['dibaca_at'] = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: darkGreen,
        ),
      );
    }
  }

  Future<void> _markAllRead() async {
    if (_unreadCount == 0 || _markingAll) return;
    setState(() => _markingAll = true);
    try {
      await NotifikasiService.tandaiSemuaDibaca();
      if (!mounted) return;
      final now = DateTime.now().toIso8601String();
      setState(() {
        for (final item in _notifications) {
          item['dibaca_at'] ??= now;
        }
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: darkGreen,
        ),
      );
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _openNotification(Map<String, dynamic> notification) async {
    await _markRead(notification);
    final data = notification['data_json'];
    final dataJson = data is Map ? Map<String, dynamic>.from(data) : null;
    final type = notification['tipe_notifikasi']?.toString();
    final event = dataJson?['event']?.toString();
    if (type == 'jadwal_cod' || type == 'pesanan') {
      final orderId = int.tryParse(dataJson?['pesanan_id']?.toString() ?? '');
      if (orderId == null || !mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => OrderDetailPage(orderId: orderId),
        ),
      );
      return;
    }
    if (event == 'produk_ditolak' ||
        dataJson?['destination']?.toString() == 'detail_produk_penjual') {
      final productId = int.tryParse(dataJson?['produk_id']?.toString() ?? '');
      if (productId == null || !mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => SellerProductsPage(
            initialProductId: productId,
            onBack: () => Navigator.of(context).pop(),
            onAdd: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const SellerJualBarangPage(),
              ),
            ),
          ),
        ),
      );
      return;
    }
    if (notification['tipe_notifikasi']?.toString() == 'ulasan') {
      final sellerId = int.tryParse(dataJson?['penjual_id']?.toString() ?? '');
      if (sellerId == null || !mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => UlasanPenjualPage(
            penjualId: sellerId,
            namaPenjual: dataJson?['nama_penjual']?.toString() ?? 'Penjual',
          ),
        ),
      );
      return;
    }
    if (notification['tipe_notifikasi']?.toString() != 'chat') return;

    final messageId = int.tryParse(dataJson?['pesan_id']?.toString() ?? '');
    if (messageId == null || !mounted) return;

    Navigator.pop<Map<String, dynamic>>(context, notification);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      title: const Text('Notifikasi', style: TextStyle(fontFamily: 'Poppins')),
      actions: [
        if (_unreadCount > 0)
          TextButton(
            onPressed: _markingAll ? null : _markAllRead,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: _markingAll
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Tandai dibaca'),
          ),
      ],
    ),
    body: RefreshIndicator(
      color: reloopGreen,
      onRefresh: () => _load(),
      child: _body(),
    ),
  );

  Widget _body() {
    if (_loading && _notifications.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: reloopGreen));
    }
    if (_error != null && _notifications.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(28),
        children: [
          const SizedBox(height: 100),
          const Icon(Icons.wifi_off_rounded, color: Colors.black38, size: 42),
          const SizedBox(height: 12),
          Text(_error!, textAlign: TextAlign.center),
          TextButton(onPressed: _load, child: const Text('Coba lagi')),
        ],
      );
    }
    if (_notifications.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(28),
        children: const [
          SizedBox(height: 115),
          Icon(Icons.notifications_none_rounded, color: reloopGreen, size: 52),
          SizedBox(height: 14),
          Text(
            'Belum ada notifikasi',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: darkGreen,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Pembaruan produk, pesanan, dan pesan akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 13),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _notifications.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = _notifications[index];
        final type = item['tipe_notifikasi']?.toString() ?? 'sistem';
        final notificationData = item['data_json'];
        final event = notificationData is Map
            ? notificationData['event']?.toString()
            : null;
        final unread = item['dibaca_at'] == null;
        final (icon, color) = _styleFor(type, event: event);
        return Material(
          color: unread ? const Color(0xFFE8F6F1) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openNotification(item),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: unread
                      ? reloopGreen.withValues(alpha: 0.35)
                      : const Color(0xFFE6E9E7),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, color: color, size: 23),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['judul']?.toString() ?? 'Notifikasi Reloop',
                          style: TextStyle(
                            color: darkGreen,
                            fontSize: 14,
                            fontWeight: unread
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item['isi_notifikasi']?.toString() ?? '',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          _timeLabel(item['created_at']?.toString()),
                          style: const TextStyle(
                            color: Colors.black45,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (unread)
                    Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.only(top: 5, left: 8),
                      decoration: const BoxDecoration(
                        color: reloopGreen,
                        shape: BoxShape.circle,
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

  (IconData, Color) _styleFor(String type, {String? event}) {
    if (event == 'produk_ditolak') {
      return (Icons.inventory_2_outlined, Colors.red);
    }
    return switch (type) {
      'chat' => (Icons.chat_bubble_outline_rounded, Colors.blue),
      'ulasan' => (Icons.star_outline_rounded, Colors.amber.shade800),
      'jadwal_cod' => (Icons.event_available_outlined, reloopGreen),
      'pembayaran' => (Icons.payments_outlined, Colors.teal),
      'pesanan' => (Icons.inventory_2_outlined, reloopGreen),
      'saldo' ||
      'pencairan' => (Icons.account_balance_wallet_outlined, Colors.orange),
      _ => (Icons.notifications_none_rounded, darkGreen),
    };
  }

  String _timeLabel(String? raw) {
    final date = raw == null ? null : DateTime.tryParse(raw)?.toLocal();
    if (date == null) return '';
    final difference = DateTime.now().difference(date);
    if (difference.inMinutes < 1) return 'Baru saja';
    if (difference.inHours < 1) return '${difference.inMinutes} menit lalu';
    if (difference.inDays < 1) return '${difference.inHours} jam lalu';
    if (difference.inDays == 1) return 'Kemarin';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
