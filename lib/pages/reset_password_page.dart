import 'dart:async';
import 'package:flutter/material.dart';
import 'login_page.dart';
import '../services/auth_service.dart';

const Color reloopGreen = Color(0xFF009B73);
const Color reloopDark = Color(0xFF173A2F);
const Color reloopBorder = Color(0xFFD8E5DE);

class ResetPasswordPage extends StatefulWidget 
{
  final String email;
  final String resetToken;

  const ResetPasswordPage({
    super.key,
    required this.email,
    required this.resetToken,
  });

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> 
{
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _showPassword = false;
  bool _isSaving = false;

  @override
  void dispose() 
  {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String hint) 
  {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 12,
        color: Color(0xFF668477),
      ),
      filled: true,
      fillColor: const Color(0xFFFAFCFA),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 16,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: reloopBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(
          color: reloopGreen,
          width: 1.5,
        ),
      ),
    );
  }

  Future<void> _simpanPassword() async 
  {
  final password = _passwordController.text;
  final confirm = _confirmController.text;

  if (password.isEmpty || confirm.isEmpty) 
    {
      _message('Semua kolom wajib diisi.');
      return;
    }

  if (password.length < 8) 
    {
      _message('Kata sandi minimal 8 karakter.');
      return;
    }

  if (password != confirm) 
    {
      _message('Konfirmasi kata sandi tidak cocok.');
      return;
    }

  setState(() => _isSaving = true);

  final result = await AuthService.resetPassword(
    resetToken: widget.resetToken,
    password: password,
    passwordConfirmation: confirm,
  );

  if (!mounted) return;
  setState(() => _isSaving = false);

  if (!result.ok) 
    {
      _message(result.message);
      return;
    }

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _PasswordSuccessDialog(),
  );

  if (!mounted) return;

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginPage()),
    (route) => false,
  );
  } 

  void _message(String message) 
  {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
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
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: 
                  [
                    Center(
                      child: Column(
                        children: 
                        [
                          Image.asset(
                            'assets/images/logo_reloop.png',
                            width: 90,
                            height: 90,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Reloop',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: reloopGreen,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 36),

                    const Text(
                      'Buat Kata sandi baru',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: reloopDark,
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: _passwordController,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: reloopGreen,
                      ),
                      decoration: _decoration('kata sandi'),
                    ),

                    const SizedBox(height: 10),

                    TextField(
                      controller: _confirmController,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _simpanPassword(),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        color: reloopGreen,
                      ),
                      decoration: _decoration('Kata sandi baru'),
                    ),

                    const SizedBox(height: 8),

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
                            shape: const CircleBorder(),
                            side: const BorderSide(
                              color: reloopDark,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'tampilkan',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: reloopDark,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _simpanPassword,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: reloopGreen,
                          disabledBackgroundColor:
                              const Color(0xFF95A89D),
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor:
                              reloopGreen.withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'SIMPAN',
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

class _PasswordSuccessDialog extends StatefulWidget 
{
  const _PasswordSuccessDialog();

  @override
  State<_PasswordSuccessDialog> createState() =>
      _PasswordSuccessDialogState();
}

class _PasswordSuccessDialogState extends State<_PasswordSuccessDialog> 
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

      Future.delayed(const Duration(milliseconds: 2300), () 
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
        height: 240,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: 
          [
            Text(
              _success
                  ? 'Kata sandi baru\nberhasil disimpan!'
                  : 'Menyimpan kata sandi baru...',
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
