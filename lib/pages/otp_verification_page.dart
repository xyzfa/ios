import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'scan_ktm_page.dart';

import 'package:http/http.dart' as http;

import 'package:reloop_mobile/config/api_config.dart';

const Color reloopGreen = Color(0xFF009B73);
const Color reloopDark = Color(0xFF173A2F);
const Color reloopBorder = Color(0xFFD8E5DE);

class OtpVerificationPage extends StatefulWidget 
{
  final String email;
  final String? initialMessage;

  const OtpVerificationPage({
    super.key,
    required this.email,
    this.initialMessage,
  });

  @override
  State<OtpVerificationPage> createState() =>
      _OtpVerificationPageState();
}

class _OtpVerificationPageState extends State<OtpVerificationPage> 
{
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());

  final List<FocusNode> _focusNodes =
      List.generate(6, (_) => FocusNode());

  Timer? _timer;
  int _remainingSeconds = 30;

  bool _isVerifying = false;
  bool _isResending = false;

  // static const String _baseUrl = 'http://127.0.0.1:8000/api/auth';

  @override
  void initState() 
  {
    super.initState();
    _startTimer();
    final message = widget.initialMessage;
    if (message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showMessage(message);
      });
    }
  }

  void _startTimer() 
  {
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) 
      {
        if (!mounted) 
        {
          timer.cancel();
          return;
        }

        if (_remainingSeconds <= 1) 
        {
          timer.cancel();
          setState(() 
          {
            _remainingSeconds = 0;
          });
        } else {
          setState(() 
          {
            _remainingSeconds--;
          });
        }
      },
    );
  }

  @override
  void dispose() 
  {
    _timer?.cancel();

    for (final controller in _controllers) 
    {
      controller.dispose();
    }

    for (final node in _focusNodes) 
    {
      node.dispose();
    }

    super.dispose();
  }

  void _handleOtpChanged(String value, int index) 
  {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');

    // mendukung paste kode OTP sekaligus.
    if (digits.length > 1) 
    {
      final pastedCode = digits.length > 6
          ? digits.substring(0, 6)
          : digits;

      for (int i = 0; i < 6; i++) 
      {
        _controllers[i].value = TextEditingValue(
          text: i < pastedCode.length ? pastedCode[i] : '',
          selection: TextSelection.collapsed(
            offset: i < pastedCode.length ? 1 : 0,
          ),
        );
      }

      final nextIndex = pastedCode.length >= 6
          ? 5
          : pastedCode.length;

      _focusNodes[nextIndex].requestFocus();
      setState(() {});
      return;
    }

    if (value.isNotEmpty && digits.isEmpty) 
    {
      _controllers[index].clear();
      setState(() {});
      return;
    }

    if (value != digits) 
    {
      _controllers[index].value = TextEditingValue(
        text: digits,
        selection: TextSelection.collapsed(
          offset: digits.length,
        ),
      );
    }

    if (digits.isNotEmpty && index < 5) 
    {
      _focusNodes[index + 1].requestFocus();
    }

    setState(() {});
  }
  
  Future<void> _verifyOtp() async 
  {
    final otp = _controllers.map((c) => c.text).join();

    if (otp.length != 6) 
      {
        _showMessage('Masukkan kode OTP 6 digit terlebih dahulu.');
        return;
      }

    if (_isVerifying || _isResending) return;

    setState(() 
    {
      _isVerifying = true;
    });

    try {
      final response = await http
          .post(
          Uri.parse(ApiConfig.verifyOtp),
            headers: 
            {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': widget.email,
              'otp': otp,
            }),
          )
          .timeout(const Duration(seconds: 20));

      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } catch (_) 
      {
        decoded = null;
      }

      final result = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};

      if (!mounted) return;

      if (response.statusCode == 200 &&
          result['next'] == 'scan_ktm') 
        {
          _timer?.cancel();

          _showMessage(
            result['message']?.toString() ??
                'Email berhasil diverifikasi.',
          );

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ScanKtmPage(
                email: widget.email,
              ),
            ),
          );
        } else 
        {
          _showMessage(
            result['message']?.toString() ??
                _validationError(result) ??
                'Verifikasi OTP gagal. Silakan coba lagi.',
          );
        }
    } catch (e) 
    {
      if (!mounted) return;

      if (e is TimeoutException) 
      {
        _showMessage('Server terlalu lama merespons. Coba lagi.');
      } else 
      {
        _showMessage(
          'Tidak dapat terhubung ke server. '
          'Pastikan Laravel sedang berjalan.',
        );
      }
    } finally 
    {
      if (mounted) 
        {
          setState(() 
          {
            _isVerifying = false;
          });
        }
    }
  }
  
  Future<void> _resendOtp() async 
  {
    if (_remainingSeconds > 0 ||
        _isResending ||
        _isVerifying) 
      {
        return;
      }

    setState(() 
    {
      _isResending = true;
    });

    try {
      final response = await http
          .post(
          Uri.parse(ApiConfig.resendOtp),
            headers: 
            {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': widget.email,
            }),
          )
          .timeout(const Duration(seconds: 20));

      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } catch (_) 
      {
        decoded = null;
      }

      final result = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};

      if (!mounted) return;

      if (response.statusCode == 200) 
        {
          // kosongkan input agar pengguna memasukkan OTP terbaru
          for (final controller in _controllers) 
          {
            controller.clear();
          }

          FocusScope.of(context).unfocus();

          setState(() 
          {
            _remainingSeconds = 30;
          });

          _startTimer();

          _showMessage(
            result['message']?.toString() ??
                'Kode OTP baru berhasil dikirim.',
          );
        } else 
        {
          _showMessage(
            result['message']?.toString() ??
                _validationError(result) ??
                'Gagal mengirim ulang OTP.',
          );
        }
    } catch (e) 
    {
      if (!mounted) return;

      if (e is TimeoutException) 
        {
          _showMessage('Server terlalu lama merespons. Coba lagi.');
        } else 
        {
          _showMessage(
            'Tidak dapat terhubung ke server. '
            'Pastikan Laravel sedang berjalan.',
          );
        }
    } finally 
    {
      if (mounted) 
        {
          setState(() 
          {
            _isResending = false;
          });
        }
    }
  }

  String? _validationError(Map<String, dynamic> result) 
  {
  final errors = result['errors'];

  if (errors is! Map) return null;

  final messages = <String>[];

  for (final value in errors.values) 
  {
    if (value is List) 
      {
        messages.addAll(value.map((item) => item.toString()));
      } else 
      {
        messages.add(value.toString());
      }
  }

  return messages.isEmpty ? null : messages.join('\n');
  }

  void _showMessage(String message) 
  {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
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
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 12,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 24,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: 
                  [
                    // Maskot Reloop
                    Center(
                      child: Image.asset(
                        'assets/images/kura_membaca.png',
                        width: 250,
                        height: 250,
                        fit: BoxFit.contain,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // judul
                    const Text(
                      'Verifikasi Kode OTP',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: reloopDark,
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Keterangan
                    const Text(
                      'Masukkan 6 digit kode yang telah kami kirim\n'
                      'ke email anda!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                        color: reloopDark,
                      ),
                    ),

                    const SizedBox(height: 22),

                    // enam kotak input OTP
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(6, (index) 
                      {
                        return Container(
                          width: 40,
                          height: 55,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 3,
                          ),
                          child: TextField(
                            controller: _controllers[index],
                            focusNode: _focusNodes[index],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            maxLength: 6,
                            inputFormatters: 
                            [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: reloopDark,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 22,
                                horizontal: 0,
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(9),
                                borderSide: const BorderSide(
                                  color: reloopBorder,
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(9),
                                borderSide: const BorderSide(
                                  color: reloopGreen,
                                  width: 2,
                                ),
                              ),
                            ),
                            onChanged: (value) 
                            {
                              _handleOtpChanged(value, index);
                            },
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 36),

                    // tombol verifikasi
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                      onPressed: (_isVerifying || _isResending)
                          ? null
                          : _verifyOtp,                        
                          style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00B47D),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: reloopGreen.withValues(
                            alpha: 0.3,
                          ),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: _isVerifying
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
                          'VERIFIKASI',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // kirim ulang OTP
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: 
                      [
                        Flexible(
                          child: Text(
                            'Belum menerima kode? ',
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: reloopDark,
                            ),
                          ),
                        ),
                        GestureDetector(
                         onTap: _remainingSeconds == 0 &&
                          !_isResending &&
                          !_isVerifying
                            ? _resendOtp
                            : null,
                          child: Text(
                            _isResending
                                ? 'Mengirim...'
                                : _remainingSeconds > 0
                                    ? 'Kirim ulang (${_remainingSeconds}s)'
                                    : 'Kirim ulang',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: reloopDark,
                              decoration: _remainingSeconds == 0 &&
                                      !_isResending &&
                                      !_isVerifying
                                  ? TextDecoration.underline
                                  : TextDecoration.none,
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
