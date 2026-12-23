import 'package:flutter/material.dart';

import '../theme/reloop_theme.dart';

class FaqPage extends StatelessWidget {
  const FaqPage({super.key});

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
          'FAQ',
          style: TextStyle(fontFamily: 'Poppins', color: Colors.white),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Sub-Header Informasi Singkat
          const Text(
            'Pertanyaan Sering Diajukan',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Temukan jawaban cepat terkait penggunaan platform Reloop.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),

          // DAFTAR FAQ (ACCORDION EXPANSION TILE)
          _buildFaqItem(
            question: 'Apa itu Reloop?',
            answer: 'Reloop adalah platform marketplace preloved khusus civitas akademika kampus yang memudahkan mahasiswa menjual dan membeli barang bekas layak pakai dengan metode pembayaran tunai saat COD.',
          ),
          const SizedBox(height: 10),

          _buildFaqItem(
            question: 'Bagaimana cara melakukan transaksi COD?',
            answer: 'Setelah pembeli membuat pesanan, penjual dan pembeli akan menyetujui lokasi titik temu (seperti gerbang utama kampus) dan waktu pertemuan. Pembayaran dilakukan secara tunai langsung di tempat.',
          ),
          const SizedBox(height: 10),

          _buildFaqItem(
            question: 'Bagaimana cara memverifikasi akun civitas?',
            answer: 'Kamu dapat mengunggah foto Kartu Tanda Mahasiswa (KTM) atau memasukkan NIM terdaftar pada menu Akun untuk diverifikasi oleh tim admin kampus.',
          ),
          const SizedBox(height: 10),

          _buildFaqItem(
            question: 'Apakah ada biaya admin saat bertransaksi?',
            answer: 'Tidak ada biaya tambahan atau potongan untuk pembeli maupun penjual. Semua transaksi COD antar mahasiswa bebas dari biaya admin.',
          ),
          const SizedBox(height: 10),

          _buildFaqItem(
            question: 'Bagaimana jika penjual tidak datang saat janji COD?',
            answer: 'Kamu dapat membatalkan pesanan atau melaporkan kendala melalui fitur Pusat Bantuan agar tim admin civitas dapat memberikan teguran kepada akun terkait.',
          ),
          const SizedBox(height: 24),

          // BANNER BANTUAN LAINNYA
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
                  Icons.info_outline,
                  color: Color(0xFF00B074),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Punya pertanyaan lain?',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Kamu dapat bertanya langsung dengan AI Reloop kami, melalui Pusat Bantuan.',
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

  // WIDGET EXPANSION TILE (ACCORDION FAQ)
  Widget _buildFaqItem({required String question, required String answer}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Theme(
        data: ThemeData(
          dividerColor: Colors.transparent,
        ), // Menghilangkan garis pembatas default
        child: ExpansionTile(
          iconColor: const Color(0xFF00B074),
          collapsedIconColor: Colors.grey.shade400,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Text(
            question,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F2937),
            ),
          ),
          children: [
            Text(
              answer,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
