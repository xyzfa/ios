import 'dart:async';

import 'package:flutter/material.dart';
import 'package:reloop_mobile/services/chat_service.dart';
import 'package:reloop_mobile/services/session.dart';

class ConversationRoomPage extends StatefulWidget {
  const ConversationRoomPage({
    super.key,
    required this.messageId,
    required this.title,
    this.subtitle = '',
  });

  final int messageId;
  final String title;
  final String subtitle;

  @override
  State<ConversationRoomPage> createState() => _ConversationRoomPageState();
}

class _ConversationRoomPageState extends State<ConversationRoomPage> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  late Future<List<Map<String, dynamic>>> _messagesFuture;
  List<Map<String, dynamic>> _messages = [];
  bool _sending = false;
  String? _error;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _messagesFuture = _loadMessages();
    _refreshTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted && !_sending) _pollMessages();
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadMessages() async {
    try {
      final messages = await ChatService.fetchPesan(widget.messageId);
      if (mounted) {
        setState(() {
          _messages = messages;
          _error = null;
        });
      }
      return messages;
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final future = _loadMessages();
    setState(() {
      _messagesFuture = future;
    });
    try {
      await future;
    } catch (_) {}
  }

  Future<void> _pollMessages() async {
    try {
      final messages = await ChatService.fetchPesan(widget.messageId);
      if (!mounted || messages.length == _messages.length) return;
      setState(() {
        _messages = messages;
        _error = null;
      });
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    } catch (_) {}
  }

  Future<void> _send() async {
    final message = _textController.text.trim();
    if (message.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final sent = await ChatService.kirimPesan(widget.messageId, message);
      if (!mounted) return;
      _textController.clear();
      setState(() {
        _messages = [..._messages, sent];
        _error = null;
      });
      await Future<void>.delayed(const Duration(milliseconds: 80));
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = int.tryParse(Session.user['id']?.toString() ?? '');
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF254234),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 16)),
            if (widget.subtitle.isNotEmpty)
              Text(
                widget.subtitle,
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_error != null)
            MaterialBanner(
              content: Text(_error!),
              actions: [
                TextButton(onPressed: _refresh, child: const Text('Coba lagi')),
              ],
            ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _messagesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    _messages.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'Mulai percakapan untuk menyepakati jadwal COD.',
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[_messages.length - index - 1];
                      final sender = message['pengirim'];
                      final senderMap = sender is Map
                          ? Map<String, dynamic>.from(sender)
                          : <String, dynamic>{};
                      final senderId = int.tryParse(
                        senderMap['id']?.toString() ??
                            message['pengirim_id']?.toString() ??
                            '',
                      );
                      final mine = senderId == currentUserId;
                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * .78,
                          ),
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: mine
                                ? const Color(0xFF00A86B)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                message['isi_pesan']?.toString() ?? '',
                                style: TextStyle(
                                  color: mine
                                      ? Colors.white
                                      : const Color(0xFF25372B),
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _formatTime(message['created_at']?.toString()),
                                style: TextStyle(
                                  color: mine ? Colors.white70 : Colors.black45,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: 'Kirim Pesan..',
                        hintStyle: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9CA39E),
                          fontWeight: FontWeight.w400,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF4F6F4),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(String? value) {
    final date = DateTime.tryParse(value ?? '')?.toLocal();
    if (date == null) return '';
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
