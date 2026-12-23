import 'dart:async';

import 'package:flutter/material.dart';

import '../services/notifikasi_service.dart';
import '../theme/reloop_theme.dart';

class NotificationBell extends StatefulWidget {
  const NotificationBell({
    super.key,
    required this.onPressed,
    this.backgroundColor = Colors.white,
    this.iconColor = reloopGreen,
  });

  final Future<void> Function() onPressed;
  final Color backgroundColor;
  final Color iconColor;

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  Timer? _timer;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshCount();
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _refreshCount(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refreshCount() async {
    try {
      final items = await NotifikasiService.fetch();
      final count = items.where((item) => item['dibaca_at'] == null).length;
      if (mounted && count != _unreadCount) {
        setState(() => _unreadCount = count);
      }
    } catch (_) {
      // Kegagalan jaringan tidak menghalangi pengguna membuka Beranda.
    }
  }

  Future<void> _open() async {
    await widget.onPressed();
    await _refreshCount();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Material(
            color: widget.backgroundColor,
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Notifikasi',
              onPressed: _open,
              icon: Icon(
                _unreadCount > 0
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_rounded,
                color: widget.iconColor,
                size: 25,
              ),
            ),
          ),
        ),
        if (_unreadCount > 0)
          Positioned(
            top: -3,
            right: -4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE53935),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                _unreadCount > 99 ? '99+' : '$_unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
