import 'package:flutter/material.dart';
import 'forgot_password_otp_page.dart';
import '../services/auth_service.dart';

const Color reloopGreen = Color(0xFF009B73);
const Color reloopDark = Color(0xFF173A2F);
const Color reloopBorder = Color(0xFFD8E5DE);

class ForgotPasswordPage extends StatefulWidget 
{
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() =>
      _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> 
{
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;

  @override
  void dispose() 
  {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _kirimKode() async 
  {
  if (!_formKey.currentState!.validate()) return;

  final email = _emailController.text.trim();

  if (!email.toLowerCase().endsWith('@mhs.polines.ac.id')) 
    {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gunakan email mahasiswa Polines.')),
      );
      return;
    }

  setState(() => _isLoading = true);

  final result = await AuthService.forgotPassword(email: email);

  if (!mounted) return;
  setState(() => _isLoading = false);

  if (!result.ok) 
    {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      return;
    }

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ForgotPasswordOtpPage(email: email),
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
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: 
                    [
                      const SizedBox(height: 24),

                      // maskot lupa kata sandi.                  
                      Center(
                        child: SizedBox(
                          width: double.infinity,
                          child: Image.asset(
                            'assets/images/logo_forgot.png',
                            width: 240,
                            height: 270,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) 
                            {
                              return const SizedBox(
                                width: 240,
                                height: 270,
                                child: Icon(
                                  Icons.lock_reset_rounded,
                                  size: 150,
                                  color: reloopGreen,
                                ),
                              );
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 4),

                      const SizedBox(height: 10),

                      const Text(
                        'Lupa Kata Sandi?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          color: reloopGreen,
                        ),
                      ),

                      const SizedBox(height: 16),

                      const Text(
                        'Masukkan alamat email yang terdaftar untuk '
                        'menerima kode verifikasi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          height: 1.55,
                          color: reloopDark,
                        ),
                      ),

                      const SizedBox(height: 26),

                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _kirimKode(),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          color: reloopDark,
                        ),
                        decoration: InputDecoration(
                          hintText: 'email',
                          hintStyle: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            color: Color(0xFF668477),
                          ),
                          filled: true,
                          fillColor: const Color(0xFFFAFCFA),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 19,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFD0D0D0),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: reloopGreen,
                              width: 1.3,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Colors.red,
                            ),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Colors.red,
                            ),
                          ),
                        ),
                        validator: (value) 
                        {
                          final email = value?.trim() ?? '';

                          if (email.isEmpty) 
                            {
                              return 'Email wajib diisi';
                            }

                          if (!RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          ).hasMatch(email)) {
                            return 'Format email tidak valid';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 22),

                      SizedBox(
                        height: 62,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _kirimKode,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00A878),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                const Color(0xFF80CDB5),
                            elevation: 4,
                            shadowColor:
                                reloopGreen.withValues(alpha: 0.25),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 23,
                                  height: 23,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Text(
                                  'KIRIM KODE',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}