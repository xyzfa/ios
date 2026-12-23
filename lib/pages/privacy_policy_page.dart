import 'package:flutter/material.dart';

import '../theme/reloop_theme.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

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
          'Kebijakan Privasi',
          style: TextStyle(fontFamily: 'Poppins', color: Colors.white),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Sub-Header & Tanggal Pengkinian
          const Text(
            'Kebijakan Privasi Reloop',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Terakhir diperbarui: 5 Oktober 2026',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),

          // KONTEN KEBIJAKAN PRIVASI
          _buildSectionCard(
            title: '1. Informasi yang Kami Kumpulkan',
            content: 'Kami mengumpulkan informasi pribadi yang Anda berikan saat mendaftar akun, seperti nama lengkap, NIM/NIP, email institusi kampus, foto identitas (KTM), dan nomor telepon untuk keperluan verifikasi civitas.',
          ),
          const SizedBox(height: 12),

          _buildSectionCard(
            title: '2. Penggunaan Informasi',
            content:
                'Informasi Anda digunakan untuk:\n'
                '• Memverifikasi status civitas akademika aktif.\n'
                '• Memfasilitasi komunikasi titik temu transaksi COD.\n'
                '• Menjaga keamanan serta mencegah penipuan di lingkungan kampus.',
          ),
          const SizedBox(height: 12),

          _buildSectionCard(
            title: '3. Perlindungan & Keamanan Data',
            content: 'Reloop berkomitmen untuk melindungi data pribadi Anda. Kami menerapkan enkripsi dan standar keamanan digital untuk mencegah akses, pengungkapan, atau perubahan data tanpa izin.',
          ),
          const SizedBox(height: 12),

          _buildSectionCard(
            title: '4. Pembagian Data ke Pihak Ketiga',
            content: 'Kami tidak menjual atau menyewakan data pribadi Anda kepada pihak ketiga. Data hanya dapat diakses oleh tim Admin Reloop Kampus untuk keperluan verifikasi dan penanganan laporan kendala.',
          ),
          const SizedBox(height: 12),

          _buildSectionCard(
            title: '5. Hak Pengguna',
            content: 'Anda berhak untuk memperbarui data profil, meminta penghapusan akun, atau mengajukan pertanyaan mengenai penggunaan data pribadi Anda melalui tim Pusat Bantuan Reloop.',
          ),
          const SizedBox(height: 12),

          _buildSectionCard(
            title: '6. Privasi Penjual & Pemeriksaan Barang',
            content:
                'Saat memilih menjual, penjual hanya membagikan informasi yang diperlukan untuk transaksi COD, seperti nama, detail barang, dan titik temu yang disepakati. Nomor telepon, data identitas, dan lokasi real-time tidak boleh dibagikan di luar kebutuhan transaksi. Sebelum pembayaran dilakukan, pembeli wajib melihat dan memeriksa barang secara langsung di titik COD. Penjual perlu memberi kesempatan pemeriksaan tersebut agar kondisi barang sesuai dengan informasi pada iklan.',
          ),
          const SizedBox(height: 24),

          // BANNER INFORMASI / HAK PRIVASI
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
                  Icons.lock_outline,
                  color: Color(0xFF00B074),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Privasi Anda Terjaga',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Data identitas Anda aman dan hanya digunakan untuk komunitas Civitas Reloop.',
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

  // WIDGET KARTU SEKSI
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
