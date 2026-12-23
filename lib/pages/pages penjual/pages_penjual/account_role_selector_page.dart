import 'package:flutter/material.dart';

import '../../../theme/reloop_theme.dart';

/// Pemilih role yang meminta pengguna memilih dan mengonfirmasi akun tujuan.
class AccountRoleSelectorPage extends StatefulWidget {
  const AccountRoleSelectorPage({super.key, required this.currentIsSeller});

  final bool currentIsSeller;

  @override
  State<AccountRoleSelectorPage> createState() =>
      _AccountRoleSelectorPageState();
}

class _AccountRoleSelectorPageState extends State<AccountRoleSelectorPage> {
  late bool _sellerSelected;

  @override
  void initState() {
    super.initState();
    _sellerSelected = widget.currentIsSeller;
  }

  @override
  Widget build(BuildContext context) {
    final canSwitch = _sellerSelected != widget.currentIsSeller;
    final destination = _sellerSelected ? 'Penjual' : 'Pembeli';
    final title = widget.currentIsSeller ? 'Mode Pembeli' : 'Mode Penjual';

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        title: Text(title, style: const TextStyle(fontFamily: 'Poppins')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
                children: [
                  const Text(
                    'Pilih mode akun',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: darkGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Kamu dapat beralih antara berbelanja dan berjualan kapan saja.',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      height: 1.45,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _RoleOption(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Pembeli',
                    description: 'Jelajahi barang dan hubungi penjual.',
                    selected: !_sellerSelected,
                    current: !widget.currentIsSeller,
                    onTap: () => setState(() => _sellerSelected = false),
                  ),
                  const SizedBox(height: 12),
                  _RoleOption(
                    icon: Icons.storefront_outlined,
                    title: 'Penjual',
                    description: 'Pasang barang dan kelola pesanan.',
                    selected: _sellerSelected,
                    current: widget.currentIsSeller,
                    onTap: () => setState(() => _sellerSelected = true),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: canSwitch
                      ? () => Navigator.pop<bool>(context, _sellerSelected)
                      : null,
                  icon: Icon(
                    canSwitch
                        ? Icons.swap_horiz_rounded
                        : Icons.check_circle_outline,
                  ),
                  label: Text(
                    canSwitch
                        ? 'Beralih ke Mode $destination'
                        : 'Mode $destination Sedang Digunakan',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: reloopGreen,
                    disabledBackgroundColor: const Color(0xFFE5F1EB),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: reloopGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.current,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE8F6EF) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? reloopGreen : const Color(0xFFE2EAE5),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x10193B2B),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: selected ? Colors.white : const Color(0xFFF1F5F2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: reloopGreen, size: 25),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: darkGreen,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      height: 1.35,
                      color: Colors.black54,
                    ),
                  ),
                  if (current) ...[
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F6EF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Mode saat ini',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: reloopGreen,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? reloopGreen : Colors.black26,
            ),
          ],
        ),
      ),
    ),
  );
}
