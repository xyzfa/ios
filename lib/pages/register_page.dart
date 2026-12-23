import 'dart:async';
import 'dart:convert';

import 'otp_verification_page.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';

import 'package:reloop_mobile/config/api_config.dart';

const Color reloopGreen = Color(0xFF009B73);
const Color reloopDark = Color(0xFF173A2F);
const Color reloopBorder = Color(0xFFD8E5DE);

class RegisterPage extends StatefulWidget 
{
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> 
{
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _showPassword = false;
  bool _isLoading = false;

  // static const String _registerApiUrl =
  //   'http://127.0.0.1:8000/api/auth/register';

  static const String _registerApiUrl = ApiConfig.register;

  @override
  void dispose() 
  {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
  
  Future<void> _register() async 
  {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    // validasi di sisi Flutter
    if (email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) 
      {
        _showMessage('Semua kolom wajib diisi.');
        return;
      }

    if (!email.endsWith('@mhs.polines.ac.id')) 
      {
        _showMessage('Gunakan email mahasiswa Polines.');
        return;
      }

    if (password.length < 8) 
      {
        _showMessage('Kata sandi minimal 8 karakter.');
        return;
      }

    if (password != confirmPassword) 
      {
        _showMessage('Konfirmasi kata sandi tidak cocok.');
        return;
      }

    setState(() 
    {
      _isLoading = true;
    });

    try {
      final response = await http
          .post(
            Uri.parse(_registerApiUrl),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': email,
              'password': password,
              'password_confirmation': confirmPassword,
            }),
          )
          .timeout(const Duration(seconds: 20));

      final dynamic decoded = jsonDecode(response.body);

      final Map<String, dynamic> result =
          decoded is Map<String, dynamic>
              ? decoded
              : <String, dynamic>{};

      if (!mounted) return;

      if (response.statusCode >= 200 && response.statusCode < 300) 
      {
        _openOtpPage(
          result['email']?.toString() ?? email,
          result['message']?.toString() ??
              'Registrasi berhasil. Silakan verifikasi OTP.',
        );
      } else 
      {
        // tampilkan pesan validasi atau error dari Laravel
        String message =
            result['message']?.toString() ??
                'Registrasi gagal. Silakan coba kembali.';

        final errors = result['errors'];

        if (errors is Map<String, dynamic>) 
          {
            final messages = <String>[];

            for (final value in errors.values) 
            {
              if (value is List) 
                {
                  messages.addAll(
                    value.map((item) => item.toString()),
                  );
                } else 
                {
                  messages.add(value.toString());
                }
            }

            if (messages.isNotEmpty) 
              {
                message = messages.join('\n');
              }
          }

        _showMessage(message);
      }
    } on TimeoutException
    {
      if (!mounted) return;

      // Server bisa sudah membuat akun dan mengirim OTP sebelum koneksi
      // melewati batas waktu menunggu respons di aplikasi.
      _openOtpPage(
        email,
        'Respons server lambat. Jika OTP sudah masuk, masukkan kodenya. '
            'Jika belum, gunakan Kirim ulang OTP setelah hitung mundur.',
      );
    } catch (_) 
    {
      if (!mounted) return;

      _showMessage(
        'Tidak dapat terhubung ke server. '
        'Pastikan Laravel sedang berjalan.',
      );
    } finally 
    {
      if (mounted) 
        {
          setState(() 
          {
            _isLoading = false;
          });
        }
    }
  }

  void _showMessage(String message) 
  {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openOtpPage(String email, String message) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => OtpVerificationPage(
          email: email,
          initialMessage: message,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) 
  {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 13,
        color: Color(0xFF668477),
      ),
      filled: true,
      fillColor: const Color(0xFFFAFCFA),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 17,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(
          color: reloopBorder,
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(
          color: reloopGreen,
          width: 1.3,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) 
  {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) 
          {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: 
                  [
                    const SizedBox(height: 60),

                    // logo Reloop
                    Center(
                      child: Column(
                        children: 
                        [
                          Image.asset(
                            'assets/images/logo_reloop.png',
                            width: 76,
                            height: 76,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Reloop',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: reloopGreen,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // judul pendaftaran
                    const Text(
                      'Daftar Menggunakan Email Polines',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: reloopDark,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // email
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        color: reloopDark,
                      ),
                      decoration: _inputDecoration('email'),
                    ),

                    const SizedBox(height: 10),

                    // kata sandi
                    TextField(
                      controller: _passwordController,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        color: reloopDark,
                      ),
                      decoration: _inputDecoration('kata sandi'),
                    ),

                    const SizedBox(height: 10),

                    // konfirmasi kata sandi
                    TextField(
                      controller: _confirmPasswordController,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _register(),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        color: reloopDark,
                      ),
                      decoration: _inputDecoration(
                        'konfirmasi kata sandi',
                      ),
                    ),

                    const SizedBox(height: 6),

                    // tampilkan kata sandi
                    Row(
                      children: 
                      [
                        SizedBox(
                          width: 24,
                          height: 34,
                          child: Checkbox(
                            value: _showPassword,
                            onChanged: (value) 
                            {
                              setState(() 
                              {
                                _showPassword = value ?? false;
                              });
                            },
                            activeColor: reloopGreen,
                            checkColor: Colors.white,
                            shape: const CircleBorder(),
                            side: const BorderSide(
                              color: reloopDark,
                              width: 1.3,
                            ),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'tampilkan',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: reloopDark,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // tombol daftar
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00B47D),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor:
                              reloopGreen.withValues(alpha: 0.3),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: _isLoading
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          'DAFTAR',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
