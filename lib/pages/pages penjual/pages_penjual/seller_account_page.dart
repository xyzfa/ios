import 'package:flutter/material.dart';

import '../../../theme/reloop_theme.dart';

/// Tampilan akun penjual setelah mode penjual diaktifkan.
class SellerAccountPage extends StatefulWidget {
  const SellerAccountPage({super.key, this.onSwitchToBuyer});

  final VoidCallback? onSwitchToBuyer;

  @override
  State<SellerAccountPage> createState() => _SellerAccountPageState();
}

class _SellerAccountPageState extends State<SellerAccountPage> {
  bool _sellerSelected = true;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: const Text('Mode Penjual')),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  children: [
                    const Row(children: [
                      CircleAvatar(radius: 20, backgroundColor: sageGreen, child: Icon(Icons.person, color: reloopGreen)),
                      SizedBox(width: 10),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Muhammad Dimas', style: TextStyle(color: reloopGreen, fontSize: 13, fontWeight: FontWeight.w600)),
                        SizedBox(height: 2),
                        Text('3.4.2.13.18', style: TextStyle(color: Colors.black54, fontSize: 10)),
                      ]),
                    ]),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: _boxDecoration(),
                      child: const Row(children: [
                        Icon(Icons.check_circle, color: reloopGreen, size: 18),
                        SizedBox(width: 8),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Mode penjual berhasil diaktifkan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: darkGreen)),
                          SizedBox(height: 3),
                          Text('Persetujuan syarat dan ketentuan telah diterima. Akunmu siap untuk berjualan.', style: TextStyle(fontSize: 10, color: Colors.black54)),
                        ])),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: _boxDecoration(),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Beralih akun', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: darkGreen)),
                        const SizedBox(height: 4),
                        const Text('Pilih akun yang ingin kamu gunakan.', style: TextStyle(fontSize: 10, color: Colors.black54)),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                            child: _RoleTile(
                              icon: Icons.shopping_bag_outlined,
                              label: 'Pembeli',
                              detail: _sellerSelected ? 'Ketuk untuk memilih' : 'Dipilih',
                              selected: !_sellerSelected,
                              onTap: () => setState(() => _sellerSelected = false),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _RoleTile(
                              icon: Icons.storefront_outlined,
                              label: 'Penjual',
                              detail: _sellerSelected ? 'Sedang digunakan' : 'Ketuk untuk memilih',
                              selected: _sellerSelected,
                              onTap: () => setState(() => _sellerSelected = true),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 38,
                          child: FilledButton(
                            onPressed: _sellerSelected ? null : widget.onSwitchToBuyer,
                            style: FilledButton.styleFrom(
                              backgroundColor: reloopGreen,
                              disabledBackgroundColor: const Color(0xFFE8F1ED),
                              foregroundColor: Colors.white,
                              disabledForegroundColor: reloopGreen,
                            ),
                            child: Text(
                              _sellerSelected ? 'Akun Penjual Sedang Digunakan' : 'Beralih ke Akun Pembeli',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({required this.icon, required this.label, required this.detail, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFE7F6EF) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: selected ? reloopGreen : const Color(0xFFE8E8E8), width: selected ? 1.5 : 1),
              boxShadow: selected
                  ? [BoxShadow(color: reloopGreen.withValues(alpha: .10), blurRadius: 10, offset: const Offset(0, 3))]
                  : const [],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 17, color: reloopGreen),
                const Spacer(),
                if (selected) const Icon(Icons.check_circle, size: 14, color: reloopGreen),
              ]),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: darkGreen)),
              Text(detail, style: const TextStyle(fontSize: 9, color: reloopGreen)),
            ]),
          ),
        ),
      );
}

BoxDecoration _boxDecoration() => BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFEAEAEA)),
      borderRadius: BorderRadius.circular(12),
    );
