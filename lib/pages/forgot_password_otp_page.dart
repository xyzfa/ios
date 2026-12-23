import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'reset_password_page.dart';
import '../services/auth_service.dart';

const Color reloopGreen = Color(0xFF009B73);
const Color reloopDark = Color(0xFF173A2F);
const Color reloopBorder = Color(0xFFD8E5DE);

class ForgotPasswordOtpPage extends StatefulWidget 
{
  final String email;

  const ForgotPasswordOtpPage({
    super.key,
    required this.email,
  });

  @override
  State<ForgotPasswordOtpPage> createState() =>
      _ForgotPasswordOtpPageState();
}

class _ForgotPasswordOtpPageState
    extends State<ForgotPasswordOtpPage> 
  {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());

  final List<FocusNode> _focusNodes =
      List.generate(6, (_) => FocusNode());

  Timer? _timer;
  int _remainingSeconds = 30;
  bool _isVerifying = false;

  String get _otp =>
      _controllers.map((controller) => controller.text).join();

  bool get _isOtpComplete => _otp.length == 6;

  @override
  void initState() 
  {
    super.initState();
    _startTimer();
  }

  void _startTimer() 
  {
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) 
          {
            timer.cancel();
            return;
          }

        if (_remainingSeconds <= 1) 
          {
            timer.cancel();
            setState(() => _remainingSeconds = 0);
          } else {
            setState(() => _remainingSeconds--);
          }
      },
    );
  }

  void _handleOtpChanged(String value, int index) 
  {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');

    // mendukung input atau paste enam digit sekaligus
    if (digits.length > 1) 
      {
        final code = digits.length > 6
            ? digits.substring(0, 6)
            : digits;

        for (int i = 0; i < 6; i++) 
        {
          _controllers[i].value = TextEditingValue(
            text: i < code.length ? code[i] : '',
            selection: TextSelection.collapsed(
              offset: i < code.length ? 1 : 0,
            ),
          );
        }

        final nextIndex = code.length >= 6
            ? 5
            : code.length;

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
      } else if (digits.isEmpty && index > 0) {
        _focusNodes[index - 1].requestFocus();
      }

    setState(() {});
  }

  Future<void> _verifyOtp() async 
  {
  if (!_isOtpComplete || _isVerifying) return;

  setState(() => _isVerifying = true);

  final result = await AuthService.verifyResetOtp(
    email: widget.email,
    otp: _otp,
  );

  if (!mounted) return;
  setState(() => _isVerifying = false);

  if (!result.ok) 
    {
      _kosongkanOtp();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      return;
    }

  final resetToken = result.body['reset_token']?.toString() ?? '';

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _VerificationSuccessDialog(),
  );

  if (!mounted) return;

  Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (_) => ResetPasswordPage(
        email: widget.email,
        resetToken: resetToken,
      ),
    ),
  );
}

void _kosongkanOtp() 
{
  for (final c in _controllers) 
  {
    c.clear();
  }
  _focusNodes[0].requestFocus();
  setState(() {});
}

  Future<void> _resendOtp() async 
  {
  if (_remainingSeconds > 0) return;

  final result = await AuthService.resendResetOtp(email: widget.email);

  if (!mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(result.message)),
  );

  if (!result.ok) return;

  setState(() => _remainingSeconds = 30);
  _startTimer();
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
                    // maskot OTP
                    Center(
                      child: Image.asset(
                        'assets/images/kura_membaca.png',
                        width: 250,
                        height: 250,
                        fit: BoxFit.contain,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Verifikasi Kode OTP',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: reloopGreen,
                      ),
                    ),

                    const SizedBox(height: 6),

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

                    // enam kotak OTP
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(6, (index) 
                      {
                        final filled =
                            _controllers[index].text.isNotEmpty;

                        return Expanded(
                          child: Container(
                            constraints: const BoxConstraints(
                              maxWidth: 48,
                            ),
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
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: filled
                                    ? reloopGreen
                                    : reloopDark,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                isDense: true,
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                  vertical: 22,
                                  horizontal: 0,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                enabledBorder: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(9),
                                  borderSide: const BorderSide(
                                    color: reloopBorder,
                                    width: 1.5,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(9),
                                  borderSide: const BorderSide(
                                    color: reloopGreen,
                                    width: 2,
                                  ),
                                ),
                              ),
                              onChanged: (value) =>
                                  _handleOtpChanged(value, index),
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 14),

                    // indikator  tampil sebelum enam digit lengkap
                    if (!_isOtpComplete)
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: 
                        [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: reloopGreen,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Menunggu kode...',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: reloopGreen,
                            ),
                          ),
                        ],
                      )
                    else
                      const SizedBox(height: 22),

                    const SizedBox(height: 12),

                    // tombol abu-abu hingga OTP lengkap
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isOtpComplete && !_isVerifying
                            ? _verifyOtp
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: reloopGreen,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              const Color(0xFF95A89D),
                          disabledForegroundColor: Colors.white,
                          elevation: _isOtpComplete ? 4 : 0,
                          shadowColor:
                              reloopGreen.withValues(alpha: 0.3),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: _isVerifying
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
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

                    // kirim ulang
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
                              color: reloopGreen,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: _remainingSeconds == 0
                              ? _resendOtp
                              : null,
                          child: Text(
                            _remainingSeconds > 0
                                ? 'Kirim ulang (${_remainingSeconds}s)'
                                : 'Kirim ulang',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: reloopGreen,
                              decoration: _remainingSeconds == 0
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

class _VerificationSuccessDialog extends StatefulWidget 
{
  const _VerificationSuccessDialog();

  @override
  State<_VerificationSuccessDialog> createState() =>
      _VerificationSuccessDialogState();
}

class _VerificationSuccessDialogState
    extends State<_VerificationSuccessDialog> 
  {
  bool _success = false;

  @override
  void initState() 
  {
    super.initState();

    Future.delayed(const Duration(seconds: 1), () 
    {
      if (mounted) setState(() => _success = true);
    });

    Future.delayed(const Duration(milliseconds: 2200), () 
    {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) 
  {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: SizedBox(
        height: 220,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: 
          [
            Text(
              _success ? 'Verifikasi sukses!' : 'Memverifikasi kode...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: reloopDark,
              ),
            ),
            const SizedBox(height: 24),
            if (!_success)
              const CircularProgressIndicator(color: reloopGreen)
            else
              const Icon(
                Icons.check_circle_rounded,
                color: reloopGreen,
                size: 58,
              ),
            ],
          ),
        ),
      );
    }
  }