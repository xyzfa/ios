import 'dart:async';
import 'package:flutter/material.dart';

import 'register_page.dart';
import 'forgot_password_page.dart';
import 'navigasi.dart';
import 'otp_verification_page.dart';
import 'scan_ktm_page.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'package:reloop_mobile/config/api_config.dart';

import '../services/session.dart';
import '../services/push_notification_service.dart';

const Color reloopGreen = Color(0xFF009B73);
const Color reloopDark = Color(0xFF173A2F);
const Color reloopBorder = Color(0xFFD8E5DE);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _showPassword = false;
  bool _isLoading = false;

  // const String loginApiUrl =
  //     'http://127.0.0.1:8000/api/auth/login';

  static const String _loginUrl = ApiConfig.login;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Email dan kata sandi wajib diisi.');
      return;
    }

    if (!email.endsWith('@mhs.polines.ac.id')) {
      _showMessage('Gunakan email mahasiswa Polines.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final stopwatch = Stopwatch()..start();

    try {
      // alamat backend Laravel
      final response = await http
          .post(
            Uri.parse(_loginUrl),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 20));

      stopwatch.stop();
      debugPrint(
        'Waktu respons API login: ${stopwatch.elapsedMilliseconds} ms',
      );

      final Map<String, dynamic> result =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (!mounted) return;

      if (response.statusCode == 200) {
        final next = result['next']?.toString();
        if (next == 'verify_otp') {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => OtpVerificationPage(email: email),
            ),
          );
          return;
        }
        if (next == 'scan_ktm') {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => ScanKtmPage(email: email)),
          );
          return;
        }
        if (next == 'complete_registration' &&
            result['registration_data'] is Map) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => RegistrationNextPage(
                email: email,
                ktmImage: Uint8List(0),
                recognizedText: '',
                serverData: Map<String, dynamic>.from(
                  result['registration_data'] as Map,
                ),
              ),
            ),
          );
          return;
        }

        // simpan token dan data user untuk dipakai di halaman lain
        final data = result['data'] as Map<String, dynamic>;
        final user = Map<String, dynamic>.from(
          data['user'] as Map<String, dynamic>,
        );
        final activeMode =
            data['active_mode']?.toString() ?? user['active_mode']?.toString();
        if (activeMode != 'pembeli' && activeMode != 'penjual') {
          _showMessage('Mode akun tidak valid. Silakan coba login kembali.');
          return;
        }
        user['active_mode'] = activeMode;
        final accessToken = data['token'] as String;
        await Session.simpan(accessToken, user);
        unawaited(PushNotificationService.registerAfterLogin(accessToken));
        if (!mounted) return;

        // login berhasil: tampilkan logo lalu masuk ke Navigasi
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const _LoginSplashPage()),
        );
      } else {
        // tampilkan pesan dari backend, termasuk status 403 dan 401
        _showMessage(
          result['message']?.toString() ?? 'Login gagal. Silakan coba kembali.',
        );
      }
    } on TimeoutException {
      debugPrint('LOGIN ERROR: request API melewati batas 20 detik.');
      if (!mounted) return;
      _showMessage(
        'Server terlalu lama merespons. Periksa server Laravel dan koneksi HP ke Wi-Fi yang sama.',
      );
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');
      if (!mounted) return;

      _showMessage(
        'Tidak dapat terhubung ke server. Periksa koneksi dan alamat API.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: Colors.white,
            ),
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 13,
        color: Color(0xFF668477),
      ),
      filled: true,
      fillColor: const Color(0xFFFAFCFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: reloopBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: reloopGreen, width: 1.3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),

                    // logo Reloop
                    Center(
                      child: Column(
                        children: [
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

                    // jarak logo dengan form diperbesar
                    const SizedBox(height: 46),

                    // judul form
                    const Text(
                      'Masuk Menggunakan Email Polines',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: reloopDark,
                      ),
                    ),

                    const SizedBox(height: 18),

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

                    const SizedBox(height: 12),

                    // kata sandi
                    TextField(
                      controller: _passwordController,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _login(),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        color: reloopDark,
                      ),
                      decoration: _inputDecoration('kata sandi'),
                    ),

                    const SizedBox(height: 10),

                    // tampilkan kata sandi dan lupa kata sandi
                    Row(
                      children: [
                        SizedBox(
                          width: 24,
                          height: 40,
                          child: Checkbox(
                            value: _showPassword,
                            onChanged: (value) {
                              setState(() {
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
                        const Spacer(),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ForgotPasswordPage(),
                              ),
                            );
                          },
                          child: const Text(
                            'Lupa kata sandi?',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: reloopDark,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // tombol masuk
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00B47D),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: reloopGreen.withValues(alpha: 0.3),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'MASUK',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // tautan daftar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Belum punya akun? ',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: reloopDark,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const RegisterPage(),
                              ),
                            );
                          },
                          child: const Text(
                            'Daftar',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: reloopDark,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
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

class _LoginSplashPage extends StatefulWidget {
  const _LoginSplashPage();

  @override
  State<_LoginSplashPage> createState() => _LoginSplashPageState();
}

class _LoginSplashPageState extends State<_LoginSplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    _logoScale = Tween<double>(
      begin: 0.88,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();

    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 900),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (context, animation, secondaryAnimation) {
            return const Navigasi();
          },
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final fade = CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOutCubic,
            );

            final slide =
                Tween<Offset>(
                  begin: const Offset(0, 0.025),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                );

            return FadeTransition(
              opacity: fade,
              child: SlideTransition(position: slide, child: child),
            );
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: FadeTransition(
          opacity: _logoOpacity,
          child: ScaleTransition(
            scale: _logoScale,
            child: Image.asset(
              'assets/images/logo_reloop.png',
              width: 125,
              height: 125,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
