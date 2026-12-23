import 'package:flutter/material.dart';

import '../theme/reloop_theme.dart';

class TermsConditionsPage extends StatelessWidget {
  const TermsConditionsPage({super.key});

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
          'Syarat dan Ketentuan',
          style: TextStyle(fontFamily: 'Poppins', color: Colors.white),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Sub-Header & Tarikh Kemaskini
          const Text(
            'Syarat & Ketentuan Penggunaan',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Terakhir dikemas kini: 5 Oktober 2026',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),

          // KANDUNGAN SYARAT DAN KETENTUAN
          _buildSectionCard(
            title: '1. Ketentuan Umum',
            content: 'Dengan mengakses dan menggunakan platform Reloop, Anda menyetujui untuk terikat oleh Syarat dan Ketentuan ini. Reloop merupakan platform marketplace preloved khusus untuk civitas akademika kampus.',
          ),
          const SizedBox(height: 12),

          _buildSectionCard(
            title: '2. Akun & Verifikasi Pengguna',
            content:
                '• Pengguna wajib merupakan civitas akademika aktif terdaftar.\n'
                '• Pengguna bertanggung jawab penuh atas kerahasiaan akun dan kata sandi.\n'
                '• Admin berhak membekukan akun yang melakukan pelanggaran atau penipuan.',
          ),
          const SizedBox(height: 12),

          _buildSectionCard(
            title: '3. Transaksi & Pembayaran COD',
            content:
                '• Seluruh transaksi dilakukan secara COD (Cash on Delivery) di lokasi titik temu yang disepakati (area kampus).\n'
                '• Pembeli wajib melihat dan memeriksa kondisi barang secara langsung di titik COD sebelum melakukan pembayaran. Penjual wajib memberikan kesempatan untuk pemeriksaan tersebut.\n'
                '• Reloop tidak memungut biaya komisi transaksi dari pembeli maupun penjual.',
          ),
          const SizedBox(height: 12),

          _buildSectionCard(
            title: '4. Barang yang Dilarang',
            content:
                'Pengguna dilarang menjual barang terlarang seperti:\n'
                '• Obat-obatan terlarang & alkohol.\n'
                '• Senjata tajam & barang berbahaya.\n'
                '• Barang bajakan atau melanggar hak cipta.\n'
                '• Barang hasil tindakan kriminal.',
          ),
          const SizedBox(height: 12),

          _buildSectionCard(
            title: '5. Tanggung Jawab & Pembatalan',
            content: 'Reloop berfungsi sebagai penyedia platform perantara dan tidak bertanggung jawab atas kerugian transaksi langsung antar pengguna. Pembatalan dapat dilakukan sebelum kesepakatan titik temu COD dikonfirmasi.',
          ),
          const SizedBox(height: 24),

          // BANNER PERSETUJUAN / MAKLUMAT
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
                const Icon(
                  Icons.verified_user_outlined,
                  color: Color(0xFF00B074),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Patuhi Aturan Kampus',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Jaga keamanan dan kenyamanan bertransaksi antarsesama mahasiswa.',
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

  // WIDGET KARTU SEKSYEN
  Widget _buildSectionCard({required String title, required String content}) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Colors.grey.shade700,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
