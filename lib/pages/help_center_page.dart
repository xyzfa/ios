import 'package:flutter/material.dart';

import 'ai_help_chat_page.dart';
import '../services/profile_service.dart';
import '../services/session.dart';
import '../theme/reloop_theme.dart';

class HelpCenterPage extends StatelessWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        title: const Text(
          'Pusat Bantuan',
          style: TextStyle(fontFamily: 'Poppins', color: Colors.white),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Text(
            'Kategori Bantuan',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 12),

          _buildCategoryTile(
            icon: Icons.account_circle_outlined,
            title: 'Verifikasi Akun',
            subtitle: 'Memastikan bahwa ini Anda',
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const AccountVerificationPage(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          _buildCategoryTile(
            icon: Icons.smart_toy_outlined,
            title: 'Tanya AI Reloop',
            subtitle: 'Tanyakan kendala & keluhan aplikasi',
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const AiHelpChatPage(),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 4. BANNER DUKUNGAN ADMIN
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: const Color(0xFFE6F7F1),
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                color: const Color(0xFF00B074).withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFF00B074),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.headset_mic_outlined,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Masih butuh bantuan?',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Tim Admin Civitas Reloop siap membantu kendalamu.',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // WIDGET KARTU KATEGORI PILIHAN KE BAWAH (VERTICAL TILE)
  Widget _buildCategoryTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F7F1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: const Color(0xFF00B074), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }
}

class AccountVerificationPage extends StatefulWidget {
  const AccountVerificationPage({super.key});

  @override
  State<AccountVerificationPage> createState() =>
      _AccountVerificationPageState();
}

class _AccountVerificationPageState extends State<AccountVerificationPage> {
  String? _error;
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    _verifyAccount();
  }

  Future<void> _verifyAccount() async {
    setState(() {
      _error = null;
      _verified = false;
    });

    try {
      final verifiedUser = await ProfileService.fetchMe();
      final currentUserId = Session.user['id']?.toString();
      final verifiedUserId = verifiedUser['id']?.toString();
      if (currentUserId != null &&
          verifiedUserId != null &&
          currentUserId != verifiedUserId) {
        throw Exception('Sesi login tidak cocok dengan akun yang aktif.');
      }

      Session.perbarui(verifiedUser);
      if (!mounted) return;
      setState(() => _verified = true);
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        title: const Text(
          'Verifikasi Akun',
          style: TextStyle(fontFamily: 'Poppins', color: Colors.white),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null)
                const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.red,
                  size: 72,
                )
              else if (_verified)
                const Icon(
                  Icons.check_circle_rounded,
                  color: reloopGreen,
                  size: 72,
                )
              else
                const CircularProgressIndicator(color: reloopGreen),
              const SizedBox(height: 20),
              Text(
                error != null
                    ? 'Verifikasi belum berhasil'
                    : _verified
                    ? 'Berhasil diverifikasi'
                    : 'Memastikan bahwa ini Anda...',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: darkGreen,
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _verifyAccount,
                  style: FilledButton.styleFrom(
                    backgroundColor: reloopGreen,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Coba Lagi',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ] else if (_verified) ...[
                const SizedBox(height: 8),
                const Text(
                  'Sesi login ini terhubung dengan akun Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.black54,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
