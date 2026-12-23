import 'package:flutter/material.dart';

import '../models/pesanan.dart';
import '../theme/reloop_theme.dart';

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.order});

  final Pesanan order;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (order.status) {
      'menunggu_konfirmasi' || 'menunggu_jadwal' || 'dijadwalkan' =>
        (const Color(0xFFFEF3C7), const Color(0xFFD97706)),
      'siap_cod' || 'menuju_lokasi' =>
        (const Color(0xFFE0F2FE), const Color(0xFF0284C7)),
      'ditolak' || 'dibatalkan' || 'bermasalah' =>
        (const Color(0xFFFEE2E2), const Color(0xFFDC2626)),
      _ => (const Color(0xFFE7F7F0), reloopGreen),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        order.statusLabel,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
