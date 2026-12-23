import 'package:flutter/material.dart';

import '../models/produk.dart';
import '../services/pesanan_service.dart';
import '../theme/reloop_theme.dart';
import '../widgets/product_image.dart';
import 'order_success_page.dart';

class CheckoutPage extends StatefulWidget {
  final Produk produk;
  final VoidCallback? onGoHome;

  const CheckoutPage({super.key, required this.produk, this.onGoHome});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  bool _isSubmitting = false;
  String _metodePembayaran = 'tunai';

  @override
  void initState() {
    super.initState();
    if (!widget.produk.tunaiTersedia && widget.produk.qrisTersedia) {
      _metodePembayaran = 'qris';
    }
  }

  Widget _gambarProduk() {
    return ProductImage(product: widget.produk);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        title: const Text('Checkout', style: TextStyle(fontFamily: 'Poppins')),
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: pageBg,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _card(
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 95,
                            height: 95,
                            color: const Color(0xFFE8E5DF),
                            alignment: Alignment.center,
                            child: _gambarProduk(),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.produk.nama,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 18,
                                  color: darkGreen,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                formatRupiah(widget.produk.harga),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: reloopGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Text(
                          'x1',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Metode Pembayaran',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: darkGreen,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _metodeOption(
                          value: 'tunai',
                          label: 'Tunai',
                          icon: Icons.payments_outlined,
                          enabled: widget.produk.tunaiTersedia,
                        ),
                        const SizedBox(height: 8),
                        _metodeOption(
                          value: 'qris',
                          label: 'QRIS',
                          icon: Icons.qr_code_2,
                          enabled: widget.produk.qrisTersedia,
                        ),
                        if (_metodePembayaran == 'qris') ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3D9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'QRIS disiapkan penjual sendiri. Reloop tidak memproses QRIS melalui Midtrans; pembayaran dilakukan langsung saat COD.',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                color: Color(0xFF795500),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Rincian Pembayaran',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: darkGreen,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _line(
                          'Subtotal Pesanan',
                          formatRupiah(widget.produk.harga),
                          valueBold: true,
                        ),
                        const SizedBox(height: 12),
                        _line(
                          'Metode Pembayaran',
                          _metodePembayaran == 'qris' ? 'QRIS' : 'Tunai',
                          valueBold: true,
                        ),
                        const SizedBox(height: 12),
                        _line(
                          'Total 1 Produk',
                          formatRupiah(widget.produk.harga),
                          valueBold: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  Center(
                    child: SizedBox(
                      width: 240,
                      height: 46,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: reloopGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isSubmitting ? null : _konfirmasiPesanan,
                        child: const Text(
                          'Buat Pesanan',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metodeOption({
    required String value,
    required String label,
    required IconData icon,
    bool enabled = true,
    String? helperText,
  }) {
    final selected = _metodePembayaran == value;
    return InkWell(
      onTap: enabled ? () => setState(() => _metodePembayaran = value) : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected && enabled
              ? const Color(0xFFE8F6EF)
              : enabled
              ? Colors.white
              : const Color(0xFFF7F8F7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected && enabled ? reloopGreen : const Color(0xFFD9E8DF),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: enabled ? reloopGreen : Colors.black38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      color: enabled ? darkGreen : Colors.black45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (helperText != null)
                    Text(
                      helperText,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: enabled ? Colors.black54 : Colors.black38,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              selected && enabled
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: selected && enabled ? reloopGreen : Colors.black38,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _konfirmasiPesanan() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Buat pesanan?',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
        content: Text(
          '${_metodePembayaran == 'qris' ? 'Pembayaran langsung ke QRIS pribadi penjual saat COD.' : 'Pembayaran tunai langsung kepada penjual saat COD.'}\n'
          'Total: ${formatRupiah(widget.produk.harga)}',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Kembali',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Konfirmasi',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await PesananService.buatPesanan(
        produkId: widget.produk.id,
        quantity: 1,
        metodePembayaran: _metodePembayaran,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderSuccessPage(onGoHome: widget.onGoHome),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      boxShadow: const [
        BoxShadow(
          color: Color(0x22000000),
          blurRadius: 14,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );

  Widget _line(
    String label,
    String value, {
    bool bold = false,
    bool valueBold = false,
  }) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: darkGreen,
          ),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16,
          fontWeight: bold || valueBold ? FontWeight.bold : FontWeight.normal,
          color: darkGreen,
        ),
      ),
    ],
  );
}
