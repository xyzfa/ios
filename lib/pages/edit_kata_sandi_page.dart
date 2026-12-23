import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../services/session.dart';
import '../theme/reloop_theme.dart';

class EditKataSandiPage extends StatefulWidget {
  const EditKataSandiPage({super.key});

  @override
  State<EditKataSandiPage> createState() => _EditKataSandiPageState();
}

class _EditKataSandiPageState extends State<EditKataSandiPage> {
  final _formKey = GlobalKey<FormState>();
  final _oldPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmation = TextEditingController();
  bool _hideOld = true;
  bool _hideNew = true;
  bool _hideConfirmation = true;
  bool _saving = false;

  @override
  void dispose() {
    _oldPassword.dispose();
    _newPassword.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      title: const Text(
        'Ubah Kata Sandi',
        style: TextStyle(fontFamily: 'Poppins'),
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _fieldLabel('Kata Sandi Lama'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _oldPassword,
                      obscureText: _hideOld,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration(
                        hidden: _hideOld,
                        onToggle: () => setState(() => _hideOld = !_hideOld),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Kata sandi lama wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _fieldLabel('Kata Sandi Baru'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _newPassword,
                      obscureText: _hideNew,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration(
                        hidden: _hideNew,
                        onToggle: () => setState(() => _hideNew = !_hideNew),
                      ),
                      validator: (value) {
                        if (value == null || value.length < 8) {
                          return 'Kata sandi baru minimal 8 karakter.';
                        }
                        if (value == _oldPassword.text) {
                          return 'Kata sandi baru harus berbeda dari kata sandi lama.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _fieldLabel('Ketik Ulang Kata Sandi Baru'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _confirmation,
                      obscureText: _hideConfirmation,
                      textInputAction: TextInputAction.done,
                      decoration: _decoration(
                        hidden: _hideConfirmation,
                        onToggle: () => setState(
                          () => _hideConfirmation = !_hideConfirmation,
                        ),
                      ),
                      validator: (value) => value != _newPassword.text
                          ? 'Kata sandi baru belum sama.'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: reloopGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'SIMPAN',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _fieldLabel(String label) => Text(
    label,
    style: const TextStyle(
      fontFamily: 'Poppins',
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: darkGreen,
    ),
  );

  InputDecoration _decoration({
    required bool hidden,
    required VoidCallback onToggle,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFD8E5DE)),
    );
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      suffixIcon: IconButton(
        icon: Icon(hidden ? Icons.visibility_off : Icons.visibility),
        onPressed: onToggle,
      ),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: reloopGreen, width: 1.5),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final token = Session.token;
    if (token == null || token.isEmpty) {
      _showMessage('Sesi berakhir. Silakan masuk kembali.');
      return;
    }

    setState(() => _saving = true);
    try {
      final response = await http
          .patch(
            Uri.parse(ApiConfig.changePassword),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'password_lama': _oldPassword.text,
              'password_baru': _newPassword.text,
              'password_baru_confirmation': _confirmation.text,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);
      final message = body is Map<String, dynamic>
          ? body['message']?.toString()
          : null;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message ?? 'Kata sandi berhasil diubah.')),
        );
        Navigator.pop(context, true);
      } else {
        _showMessage(message ?? 'Kata sandi gagal diubah. Coba lagi.');
      }
    } catch (_) {
      _showMessage(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
