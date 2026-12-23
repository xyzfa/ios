import 'package:flutter/material.dart';

import '../../../config/api_config.dart';
import '../../../services/profile_service.dart';
import '../../../services/session.dart';
import '../../../theme/reloop_theme.dart';

/// Alur aktivasi mode penjual untuk akun yang belum pernah mengaktifkannya.
class SellerActivationPage extends StatefulWidget {
  const SellerActivationPage({super.key, required this.onActivated});

  final Future<void> Function() onActivated;

  @override
  State<SellerActivationPage> createState() => _SellerActivationPageState();
}

class _SellerActivationPageState extends State<SellerActivationPage> {
  bool _showTerms = false;
  bool _accepted = false;
  bool _isActivating = false;
  bool _isLoadingProfile = true;
  String? _profileError;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = await ProfileService.fetchMe();
      Session.perbarui(user);
      if (!mounted) return;
      setState(() {
        _isLoadingProfile = false;
        _profileError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingProfile = false;
        _profileError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      title: Text(
        _showTerms ? 'Syarat dan Ketentuan' : 'Mode Penjual',
        style: const TextStyle(fontFamily: 'Poppins'),
      ),
      leading: IconButton(
        tooltip: 'Kembali',
        onPressed: _isActivating
            ? null
            : () {
                if (_showTerms) {
                  setState(() => _showTerms = false);
                } else {
                  Navigator.pop(context);
                }
              },
        icon: const Icon(Icons.arrow_back),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(child: _showTerms ? _termsContent() : _introContent()),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _isActivating
                    ? null
                    : _showTerms
                    ? (_accepted ? _activateSeller : null)
                    : _confirmActivation,
                style: FilledButton.styleFrom(
                  backgroundColor: reloopGreen,
                  disabledBackgroundColor: const Color(0xFFE5F1EB),
                  foregroundColor: Colors.white,
                  disabledForegroundColor: reloopGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isActivating
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _showTerms
                            ? 'Setuju & Aktifkan'
                            : 'Aktifkan Mode Penjual',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _introContent() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
    children: [
      _ProfileCard(
        isLoading: _isLoadingProfile,
        error: _profileError,
        onRetry: _loadProfile,
      ),
      const SizedBox(height: 16),
      _panel(
        child: Row(
          children: [
            const Icon(Icons.storefront_outlined, color: reloopGreen, size: 22),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Mode Penjual',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: darkGreen,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE7F6EF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                Session.user['active_mode']?.toString() == 'penjual'
                    ? 'Aktif'
                    : 'Belum aktif',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: reloopGreen,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _panel(
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aktifkan mode penjual untuk mulai menawarkan barang dan menjangkau pembeli.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                height: 1.45,
                color: Colors.black54,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Mulai jualan hari ini',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: darkGreen,
              ),
            ),
            SizedBox(height: 4),
            _Benefit(
              icon: Icons.add_circle_outline,
              title: 'Jual barangmu',
              detail: 'Unggah foto, tentukan harga, dan kelola produk.',
            ),
            _Benefit(
              icon: Icons.handshake_outlined,
              title: 'Atur COD dengan pembeli',
              detail: 'Sepakati titik temu dan pantau pesanan.',
            ),
            _Benefit(
              icon: Icons.receipt_long_outlined,
              title: 'Kelola pesanan',
              detail: 'Pantau pesanan dari dikemas hingga selesai.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _panel(
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: reloopGreen, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Akun pembeli tetap tersedia. Setelah aktivasi, kamu dapat beralih kapan saja melalui halaman akun.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  height: 1.4,
                  color: Colors.black54,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _termsContent() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
    children: [
      const Text(
        'Ketentuan Mode Penjual',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: darkGreen,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Baca dan setujui ketentuan berikut sebelum mengaktifkan mode penjual.',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          height: 1.4,
          color: Colors.black54,
        ),
      ),
      const SizedBox(height: 16),
      _panel(
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Term(
              title: '1. Informasi produk yang jujur',
              body: 'Cantumkan foto asli, harga, kondisi, ukuran, dan kekurangan barang secara jelas. Hanya jual barang yang kamu miliki dan berhak diperjualbelikan.',
            ),
            _Term(
              title: '2. Tanggung jawab penjual',
              body: 'Siapkan barang sesuai deskripsi dan tanggapi pesan pembeli dengan sopan. Jangan meminta data pribadi yang tidak diperlukan.',
            ),
            _Term(
              title: '3. Kesepakatan dan keamanan COD',
              body: 'Sepakati tempat, tanggal, dan jam bertemu. Pilih tempat umum yang ramai. Beri tahu teman jika perlu dan jangan membagikan kode verifikasi.',
            ),
            _Term(
              title: '4. Lokasi selama pertemuan',
              body: 'Berbagi lokasi merupakan pilihan dan hanya digunakan untuk membantu menjaga keamanan saat COD.',
            ),
            _Term(
              title: '5. Penyelesaian transaksi',
              body: 'Konfirmasi setelah transaksi selesai dan hubungi bantuan jika terjadi kendala. Penjual bertanggung jawab atas kondisi barang.',
            ),
            _Term(
              title: '6. Penggunaan mode penjual',
              body: 'Pelanggaran ketentuan dapat membatasi akses akun. Kamu dapat beralih kembali ke akun pembeli kapan saja.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2EAE5)),
        ),
        child: CheckboxListTile(
          value: _accepted,
          onChanged: (value) => setState(() => _accepted = value ?? false),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: reloopGreen,
          title: const Text(
            'Saya telah membaca dan menyetujui Syarat dan Ketentuan Mode Penjual.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              height: 1.35,
              color: darkGreen,
            ),
          ),
        ),
      ),
    ],
  );

  Future<void> _confirmActivation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.storefront_outlined, color: reloopGreen),
        title: const Text('Aktifkan mode penjual?'),
        content: const Text(
          'Kamu akan diminta membaca dan menyetujui syarat mode penjual.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: reloopGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) setState(() => _showTerms = true);
  }

  Future<void> _activateSeller() async {
    setState(() => _isActivating = true);
    try {
      await widget.onActivated();
    } finally {
      if (mounted) setState(() => _isActivating = false);
    }
  }

  Widget _panel({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2EAE5)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0C193B2B),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    this.isLoading = false,
    required this.error,
    required this.onRetry,
  });

  final bool? isLoading;
  final String? error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final photoUrl = Session.fotoProfilUrl;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2EAE5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10193B2B),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: sageGreen,
                  shape: BoxShape.circle,
                ),
                child: photoUrl == null
                    ? const Icon(Icons.person, color: reloopGreen, size: 32)
                    : ClipOval(
                        child: Image.network(
                          photoUrl,
                          fit: BoxFit.cover,
                          headers: ApiConfig.imageRequestHeaders(photoUrl),
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.person,
                                color: reloopGreen,
                                size: 32,
                              ),
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Profil',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.black54,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      Session.nama.isEmpty
                          ? 'Nama belum tersedia'
                          : Session.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: darkGreen,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Session.nim.isEmpty
                          ? 'NIM belum tersedia'
                          : 'NIM ${Session.nim}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (isLoading == true)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: reloopGreen,
                  ),
                ),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFF9A5A00),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Profil belum berhasil diperbarui dari server. '
                      '$error',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: Color(0xFF795500),
                        fontSize: 11,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: isLoading == true ? null : onRetry,
                    child: const Text(
                      'Coba lagi',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: reloopGreen,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: reloopGreen, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: darkGreen,
                ),
              ),
              Text(
                detail,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  height: 1.35,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Term extends StatelessWidget {
  const _Term({required this.title, required this.body});
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: darkGreen,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          body,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            height: 1.45,
            color: Colors.black54,
          ),
        ),
      ],
    ),
  );
}
