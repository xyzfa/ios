import 'dart:async';

import 'package:flutter/material.dart';
import 'package:reloop_mobile/services/chat_service.dart';
import 'package:reloop_mobile/services/session.dart';

import '../theme/reloop_theme.dart';
import 'conversation_room_page.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key, this.isSeller = false});

  final bool isSeller;

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _conversations = [];
  String? _loadError;
  bool _isLoading = true;
  bool _isRefreshing = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _reload();
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) _reload();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted || _isRefreshing) return;
    _isRefreshing = true;
    try {
      final conversations = await ChatService.fetchPercakapan();
      if (!mounted) return;
      final changed =
          conversations.length != _conversations.length ||
          conversations.toString() != _conversations.toString();
      setState(() {
        _isLoading = false;
        _loadError = null;
        if (changed) _conversations = conversations;
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Gagal memperbarui daftar percakapan: $error');
      setState(() {
        _isLoading = false;
        if (_conversations.isEmpty) {
          _loadError = error.toString().replaceFirst('Exception: ', '');
        }
      });
    } finally {
      _isRefreshing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = int.tryParse(Session.user['id']?.toString() ?? '');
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
          'Chat',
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
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SizedBox(
                height: 44,
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: widget.isSeller ? 'Cari pembeli' : 'Cari penjual',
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
                    fillColor: const Color(0xFFF5F7F5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _loadError != null && _conversations.isEmpty
                  ? _empty(
                      _loadError!,
                      action: TextButton(
                        onPressed: () {
                          setState(() {
                            _isLoading = true;
                            _loadError = null;
                          });
                          _reload();
                        },
                        child: const Text('Coba lagi'),
                      ),
                    )
                  : _buildConversationList(userId),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationList(int? userId) {
    final conversations = _conversations
        .where((conversation) => _conversationMatches(conversation, userId))
        .toList();
    final query = _searchController.text.trim().toLowerCase();
    final filtered = conversations.where((conversation) {
      final peer = _peer(conversation, userId);
      final product = _map(conversation['produk']);
      return '${peer['nama'] ?? ''} ${product['nama_barang'] ?? ''}'
          .toLowerCase()
          .contains(query);
    }).toList();

    return RefreshIndicator(
      onRefresh: _reload,
      child: filtered.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.45,
                  child: _empty(
                    query.isEmpty
                        ? 'Belum ada percakapan.'
                        : 'Percakapan tidak ditemukan.',
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
              itemBuilder: (context, index) {
                final conversation = filtered[index];
                final peer = _peer(conversation, userId);
                final product = _map(conversation['produk']);
                final lastMessage = _map(conversation['pesan_terakhir']);
                final messageId = int.tryParse(
                  lastMessage['pesan_id']?.toString() ?? '',
                );
                final unread =
                    lastMessage['pengirim_id']?.toString() !=
                        userId?.toString() &&
                    lastMessage['dibaca_at'] == null;
                final name = peer['nama']?.toString() ?? 'Pengguna';
                final productName = product['nama_barang']?.toString() ?? '';
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  leading: CircleAvatar(
                    radius: 26,
                    backgroundColor: const Color(0xFFE7F5EE),
                    child: Text(
                      name.isEmpty ? '?' : name[0].toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF087A50),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF25372B),
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (productName.isNotEmpty)
                        Text(
                          productName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF087A50),
                          ),
                        ),
                      Text(
                        lastMessage['isi_pesan']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _formatTime(lastMessage['created_at']?.toString()),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black45,
                        ),
                      ),
                      if (unread)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Icon(
                            Icons.circle,
                            size: 8,
                            color: Color(0xFF00A86B),
                          ),
                        ),
                    ],
                  ),
                  onTap: messageId == null
                      ? null
                      : () async {
                          await Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => ConversationRoomPage(
                                messageId: messageId,
                                title: name,
                                subtitle: productName.isEmpty
                                    ? 'Percakapan'
                                    : productName,
                              ),
                            ),
                          );
                          if (mounted) await _reload();
                        },
                );
              },
            ),
    );
  }

  bool _conversationMatches(Map<String, dynamic> conversation, int? userId) {
    if (userId == null) return true;
    final buyer = _map(conversation['pembeli']);
    final seller = _map(conversation['penjual']);
    return buyer['id']?.toString() == userId.toString() ||
        seller['id']?.toString() == userId.toString();
  }

  Map<String, dynamic> _peer(Map<String, dynamic> conversation, int? userId) {
    final buyer = _map(conversation['pembeli']);
    final seller = _map(conversation['penjual']);
    if (buyer['id']?.toString() == userId.toString()) return seller;
    return buyer;
  }

  Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  Widget _empty(String message, {Widget? action}) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
        ?action,
      ],
    ),
  );

  String _formatTime(String? value) {
    final date = DateTime.tryParse(value ?? '')?.toLocal();
    if (date == null) return '';
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
