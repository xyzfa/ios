import 'package:flutter/material.dart';

import '../services/ai_help_service.dart';
import '../theme/reloop_theme.dart';

class AiHelpChatPage extends StatefulWidget {
  const AiHelpChatPage({super.key});

  @override
  State<AiHelpChatPage> createState() => _AiHelpChatPageState();
}

class _AiHelpChatPageState extends State<AiHelpChatPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _aiHelpService = const AiHelpService();
  final List<_ChatMessage> _messages = [];
  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _messageController.clear();
      _sending = true;
    });
    _scrollToBottom();

    try {
      final reply = await _aiHelpService.sendMessage(
        _messages
            .map(
              (message) => {
                'role': message.isUser ? 'user' : 'model',
                'text': message.text,
              },
            )
            .toList(),
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(text: reply, isUser: false));
        _sending = false;
      });
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.removeLast();
        _messageController.text = text;
        _sending = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      title: const Text(
        'Tanya AI Reloop',
        style: TextStyle(fontFamily: 'Poppins', color: Colors.white),
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const _ChatBubble(
                    text:
                        'Halo! Saya AI Reloop. Tanyakan cara menggunakan aplikasi atau ceritakan kendala yang Anda alami.',
                    isUser: false,
                  );
                }
                if (index == _messages.length + 1) {
                  return _sending
                      ? const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: reloopGreen,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink();
                }
                final message = _messages[index - 1];
                return _ChatBubble(
                  text: message.text,
                  isUser: message.isUser,
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            color: Colors.white,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
             Expanded(
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 4,
                maxLength: 1500,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _sendMessage(),
                // Gaya teks yang diketik (tetap hitam dan ukuran normal default)
                style: const TextStyle(
                  color: Colors.black, 
                ),
                decoration: InputDecoration(
                  hintText: 'Tulis pertanyaan atau kendala...',
                  // KUNCI DI SINI: Hanya mengubah teks petunjuk di dalam search-nya saja
                  hintStyle: TextStyle(
                    color: Colors.grey[500], // Membuat teks petunjuk menjadi keabu-abuan
                    fontSize: 13.0,          // Memperkecil ukuran teks petunjuk
                  ),
                  counterText: '',
                  filled: true,
                  fillColor: pageBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _sendMessage,
                  style: IconButton.styleFrom(
                    backgroundColor: reloopGreen,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.send_rounded),
                  tooltip: 'Kirim',
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ChatMessage {
  const _ChatMessage({required this.text, required this.isUser});

  final String text;
  final bool isUser;
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.text, required this.isUser});

  final String text;
  final bool isUser;

  @override
  Widget build(BuildContext context) => Align(
    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.8,
      ),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: isUser ? reloopGreen : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Poppins',
          color: isUser ? Colors.white : darkGreen,
          height: 1.4,
        ),
      ),
    ),
  );
}
