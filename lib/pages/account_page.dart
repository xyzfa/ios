import 'package:flutter/material.dart';

import '../config/api_config.dart';
import 'my_order.dart';
import '../pages/edit_profile_page.dart';
import 'riwayat_pesanan_page.dart';
import '../services/session.dart';
import '../services/auth_service.dart';
import '../services/push_notification_service.dart';
import '../theme/reloop_theme.dart';
import '../services/profile_service.dart';
import 'help_center_page.dart';
import 'faq_page.dart';
import 'terms_conditions_page.dart';
import 'privacy_policy_page.dart';

class AccountPage extends StatefulWidget {
  final VoidCallback? onOpenFavorites;
  final VoidCallback? onOpenPasswordEditor;
  final VoidCallback? onOpenOrderHistory;
  final VoidCallback? onOpenMyOrders;
  final bool isSeller;
  final bool sellerActivated;
  final VoidCallback? onSwitchRole;

  const AccountPage({
    super.key,
    this.onOpenFavorites,
    this.onOpenPasswordEditor,
    this.onOpenOrderHistory,
    this.onOpenMyOrders,
    this.isSeller = false,
    this.sellerActivated = false,
    this.onSwitchRole,
  });

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _muatUlang();
  }

  Future<void> _muatUlang() async {
    try {
      final user = await ProfileService.fetchMe();
      Session.perbarui(user);
      if (mounted) setState(() {});
    } catch (_) {
      // jika gagal, tetap pakai data dari login
    }
  }

  Future<void> _confirmLogout() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Keluar dari akun?',
          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
        content: const Text(
          'Anda perlu login kembali untuk menggunakan akun ini.',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    final messenger = ScaffoldMessenger.of(context);
    final token = Session.token;
    if (token != null && token.isNotEmpty) {
      await PushNotificationService.unregisterDeviceToken(token);
    }
    final result = token == null || token.isEmpty
        ? null
        : await AuthService.logout(token: token);

    if (!mounted) return;
    await Session.hapus();
    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).pushNamedAndRemoveUntil<void>('/', (route) => false);
    if (result != null && !result.ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${result.message} Sesi di perangkat ini sudah diakhiri.',
            style: const TextStyle(fontFamily: 'Poppins'),
          ),
        ),
      );
    }
  }

  Widget _fotoProfilPlaceholder() {
    return Container(
      color: sageGreen,
      alignment: Alignment.center,
      child: const Icon(Icons.person, size: 90, color: darkGreen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            primary: true,
            pinned: true,
            automaticallyImplyLeading: false,
            toolbarHeight: 48,
            titleSpacing: 16,
            centerTitle: true,
            backgroundColor: reloopGreen,
            foregroundColor: Colors.white,
            surfaceTintColor: reloopGreen,
            scrolledUnderElevation: 0,
            forceElevated: false,
            elevation: 0,
            title: const Text(
              'Akun',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 34),

                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: reloopGreen,
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: Session.fotoProfilUrl != null
                            ? Image.network(
                                Session.fotoProfilUrl!,
                                key: ValueKey(Session.fotoProfilUrl),
                                fit: BoxFit.cover,
                                headers: ApiConfig.imageRequestHeaders(
                                  Session.fotoProfilUrl!,
                                ),
                                errorBuilder: (context, error, stackTrace) =>
                                    _fotoProfilPlaceholder(),
                              )
                            : Image.asset(
                                'assets/images/logo_reloop.png',
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    _fotoProfilPlaceholder(),
                              ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Text(
                  Session.nama.isEmpty ? 'Nama Pengguna' : Session.nama,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: reloopGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 7),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F6EF),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    Session.nim.isEmpty ? 'NIM Pengguna' : 'NIM ${Session.nim}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: reloopGreen,
                      fontSize: 15,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    Session.email.isEmpty ? 'email' : Session.email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: Color(0xFF655D6B),
                      fontSize: 14,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                _buildSection(
                  title: 'AKUN',
                  items: [
                    _AccountMenuItem(
                      icon: Icons.person_outline_rounded,
                      title: 'Edit Profil',
                      onTap: () async {
                        await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EditProfilePage(),
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                    _AccountMenuItem(
                      icon: widget.isSeller
                          ? Icons.shopping_bag_outlined
                          : Icons.storefront_outlined,
                      title: widget.isSeller ? 'Mode Pembeli' : 'Mode Penjual',
                      onTap:
                          widget.onSwitchRole ??
                          () => _showMessage(
                            context,
                            widget.isSeller ? 'Mode Pembeli' : 'Mode Penjual',
                          ),
                    ),
                    _AccountMenuItem(
                      icon: Icons.lock_outline_rounded,
                      title: 'Ubah Kata Sandi',
                      onTap:
                          widget.onOpenPasswordEditor ??
                          () => _showMessage(context, 'Ubah Kata Sandi'),
                    ),
                  ],
                ),

                if (!widget.isSeller)
                  _buildSection(
                    title: 'AKTIVITAS',
                    items: [
                      _AccountMenuItem(
                        icon: Icons.favorite_border_rounded,
                        title: 'Favorit',
                        onTap:
                            widget.onOpenFavorites ??
                            () => _showMessage(context, 'Favorit'),
                      ),
                      _AccountMenuItem(
                        icon: Icons.receipt_long_outlined,
                        title: 'Pesanan Saya',
                        onTap:
                            widget.onOpenMyOrders ??
                            () => Navigator.push<void>(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const PesananSayaPage(),
                              ),
                            ),
                      ),
                      _AccountMenuItem(
                        icon: Icons.history_rounded,
                        title: 'Riwayat Pesanan',
                        onTap:
                            widget.onOpenOrderHistory ??
                            () => Navigator.push<void>(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const RiwayatPesananPage(),
                              ),
                            ),
                      ),
                    ],
                  ),

                _buildSection(
                  title: 'DUKUNGAN',
                  items: [
                    _AccountMenuItem(
                      icon: Icons.help_outline_rounded,
                      title: 'Pusat Bantuan',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const HelpCenterPage(),
                          ),
                        );
                      },
                    ),
                    _AccountMenuItem(
                      icon: Icons.quiz_outlined,
                      title: 'FAQ',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const FaqPage(),
                          ),
                        );
                      },
                    ),
                    _AccountMenuItem(
                      icon: Icons.security_outlined, // Atau ikon kunci/privasi yang kamu pakai
                      title: 'Kebijakan Privasi',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PrivacyPolicyPage(),
                          ),
                        );
                      },
                    ),
                    _AccountMenuItem(
                      icon: Icons.gavel_outlined,
                      title: 'Syarat dan Ketentuan',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TermsConditionsPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: InkWell(
                    onTap: _confirmLogout,
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 22,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF6F6),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          if (_isLoggingOut)
                            const SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.red,
                              ),
                            )
                          else
                            const Icon(
                              Icons.logout_rounded,
                              color: Colors.red,
                              size: 26,
                            ),
                          const SizedBox(width: 16),
                          Text(
                            _isLoggingOut ? 'Memproses...' : 'Keluar',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              color: Colors.red,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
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
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<_AccountMenuItem> items,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 22),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF0ECF2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: reloopGreen,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(
            items.length,
            (index) => items[index]._withDivider(index < items.length - 1),
          ),
        ],
      ),
    );
  }

  void _showMessage(BuildContext context, String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$title akan dibuat berikutnya.',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
      ),
    );
  }
}

class _AccountMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool showDivider;

  const _AccountMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.showDivider = true,
  });

  _AccountMenuItem _withDivider(bool value) => _AccountMenuItem(
    icon: icon,
    title: title,
    onTap: onTap,
    showDivider: value,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 17),
            child: Row(
              children: [
                Icon(icon, color: reloopGreen, size: 27),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: Color(0xFF292929),
                      fontSize: 16,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF88818D),
                  size: 30,
                ),
              ],
            ),
          ),
        ),
        if (showDivider) const Divider(height: 1, color: Color(0xFFEDE8F0)),
      ],
    );
  }
}
