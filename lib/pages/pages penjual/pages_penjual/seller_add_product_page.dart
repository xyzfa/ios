import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../models/kategori.dart';
import '../../../services/kategori_service.dart';
import '../../../services/seller_produk_service.dart';
import '../../../services/seller_product_draft_service.dart';
import '../../../theme/reloop_theme.dart';
import 'seller_product_camera_page.dart';

class SellerJualBarangPage extends StatefulWidget {
  const SellerJualBarangPage({super.key});

  @override
  State<SellerJualBarangPage> createState() => _SellerJualBarangPageState();
}

class _SellerJualBarangPageState extends State<SellerJualBarangPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _customCategory = TextEditingController();
  final _customSize = TextEditingController();
  final _customMaterial = TextEditingController();
  late Future<List<Kategori>> _categoriesFuture;
  int? _categoryId;
  String? _selectedSize;
  String? _selectedMaterial;
  String _condition = 'baik';
  bool _submitted = false;
  bool _isSubmitting = false;
  bool _allowPop = false;
  final List<Uint8List> _photos = [];
  bool _pickingMedia = false;
  bool _tunaiTersedia = true;
  bool _qrisTersedia = false;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = KategoriService.fetchKategori();
    _restoreDraft();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _customCategory.dispose();
    _customSize.dispose();
    _customMaterial.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges =>
      _name.text.trim().isNotEmpty ||
      _description.text.trim().isNotEmpty ||
      _price.text.trim().isNotEmpty ||
      _customCategory.text.trim().isNotEmpty ||
      _customSize.text.trim().isNotEmpty ||
      _customMaterial.text.trim().isNotEmpty ||
      _categoryId != null ||
      _condition != 'baik' ||
      _selectedSize != null ||
      _selectedMaterial != null ||
      _photos.isNotEmpty ||
      !_tunaiTersedia ||
      _qrisTersedia;

  Future<void> _confirmLeaveForm() async {
    if (_isSubmitting) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'Simpan sebagai draft?',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text(
                'Kamu bisa melanjutkan mengisi produk ini nanti.',
                textAlign: TextAlign.center,
              ),
            ),
            const Divider(height: 1, thickness: 0.6),
            _draftAction(
              label: 'Buang',
              color: Colors.redAccent,
              onPressed: () => Navigator.pop(dialogContext, 'discard'),
            ),
            const Divider(height: 1, thickness: 0.6),
            _draftAction(
              label: 'Simpan draft',
              onPressed: () => Navigator.pop(dialogContext, 'save'),
            ),
            const Divider(height: 1, thickness: 0.6),
            _draftAction(
              label: 'Lanjut isi',
              onPressed: () => Navigator.pop(dialogContext, 'continue'),
            ),
          ],
        ),
      ),
    );
    if (choice == 'save') {
      try {
        await _saveDraft();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Draft produk berhasil disimpan.')),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Draft gagal disimpan: $error')),
        );
        return;
      }
    }
    if ((choice == 'discard' || choice == 'save') && mounted) {
      if (choice == 'discard') {
        await SellerProductDraftService.delete();
      }
      setState(() => _allowPop = true);
      Navigator.of(context).pop();
    }
  }

  Widget _draftAction({
    required String label,
    required VoidCallback onPressed,
    Color? color,
  }) =>
      SizedBox(
        height: 48,
        width: double.infinity,
        child: TextButton(
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: const RoundedRectangleBorder(),
          ),
          onPressed: onPressed,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
        ),
      );

  Future<void> _saveDraft() async {
    final draft = <String, dynamic>{
      'nama': _name.text,
      'deskripsi': _description.text,
      'harga': _price.text,
      'kategori_id': _categoryId,
      'kategori_lainnya': _customCategory.text,
      'kondisi': _condition,
      'ukuran_pilihan': _selectedSize,
      'ukuran_lainnya': _customSize.text,
      'bahan_pilihan': _selectedMaterial,
      'bahan_lainnya': _customMaterial.text,
      'tunai_tersedia': _tunaiTersedia,
      'qris_tersedia': _qrisTersedia,
      'updated_at': DateTime.now().toIso8601String(),
      'foto': _photos.map(base64Encode).toList(),
    };
    await SellerProductDraftService.save(draft);
  }

  Future<void> _restoreDraft() async {
    try {
      final draft = await SellerProductDraftService.load();
      if (!mounted || draft == null) return;
      setState(() {
        _name.text = draft['nama']?.toString() ?? '';
        _description.text = draft['deskripsi']?.toString() ?? '';
        _price.text = draft['harga']?.toString() ?? '';
        _categoryId = (draft['kategori_id'] as num?)?.toInt();
        _customCategory.text = draft['kategori_lainnya']?.toString() ?? '';
        _condition = draft['kondisi']?.toString() ?? 'baik';
        _selectedSize = draft['ukuran_pilihan']?.toString();
        _customSize.text = draft['ukuran_lainnya']?.toString() ?? '';
        _selectedMaterial = draft['bahan_pilihan']?.toString();
        _customMaterial.text = draft['bahan_lainnya']?.toString() ?? '';
        _tunaiTersedia = draft['tunai_tersedia'] as bool? ?? true;
        _qrisTersedia = draft['qris_tersedia'] as bool? ?? false;
        final photos = draft['foto'];
        if (photos is List) {
          _photos
            ..clear()
            ..addAll(photos.map((photo) => base64Decode(photo as String)));
        }
      });
    } catch (_) {
      await SellerProductDraftService.delete();
    }
  }

  void _handleBackAttempt(bool didPop) {
    if (didPop || _allowPop || _submitted) return;
    if (_hasUnsavedChanges) {
      _confirmLeaveForm();
      return;
    }
    setState(() => _allowPop = true);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        title: Text(
          _submitted ? 'Status Pengajuan' : 'Jual Barang',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
      ),
      body: PopScope<Object?>(
        canPop: _allowPop || _submitted,
        onPopInvokedWithResult: (didPop, _) => _handleBackAttempt(didPop),
        child: _submitted ? _successContent() : _formContent(),
      ),
    );
  }

  Widget _formContent() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _FieldLabel('Foto Barang'),
                const SizedBox(height: 6),
                const Text(
                  'Ambil foto langsung dengan kamera. Maksimal hingga 5 foto.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 96,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ...List.generate(_photos.length, _photoThumbnail),
                      _addMediaTile(),
                    ],
                  ),
                ),
                if (_photos.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${_photos.length} dari 5 foto siap diunggah',
                    style: const TextStyle(
                      fontSize: 12,
                      color: reloopGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _FieldLabel('Nama Barang'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: _inputDecoration('Nama barang'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama barang wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 16),
                const _FieldLabel('Kategori'),
                const SizedBox(height: 6),
                _categoryField(),
                if (_categoryId == 5) ...[
                  const SizedBox(height: 12),
                  const _FieldLabel('Kategori yang dimaksud'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _customCategory,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _inputDecoration(
                      'Tuliskan kategori yang dimaksud',
                    ),
                    validator: (value) =>
                        _categoryId == 5 &&
                            (value == null || value.trim().isEmpty)
                        ? 'Tuliskan kategori barang yang dimaksud.'
                        : null,
                  ),
                ],
                const SizedBox(height: 16),
                const _FieldLabel('Kondisi Barang'),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _condition,
                  decoration: _inputDecoration('Pilih kondisi barang'),
                  items: const [
                    DropdownMenuItem(value: 'baru', child: Text('Baru')),
                    DropdownMenuItem(
                      value: 'sangat baik',
                      child: Text('Sangat baik'),
                    ),
                    DropdownMenuItem(value: 'baik', child: Text('Baik')),
                    DropdownMenuItem(
                      value: 'cukup_baik',
                      child: Text('Cukup baik'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _condition = value);
                  },
                ),
                if (_categoryId == 1) ..._fashionFields(),
                const SizedBox(height: 16),
                const _FieldLabel('Harga Jual (Rp)'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration('Contoh: 50000'),
                  validator: (value) {
                    final amount = int.tryParse(
                      value?.replaceAll('.', '').trim() ?? '',
                    );
                    if (amount == null || amount <= 0) {
                      return 'Masukkan harga yang valid.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                const _FieldLabel('Deskripsi'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _description,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _inputDecoration(
                    'Jelaskan produk yang ingin anda jual',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Deskripsi produk wajib diisi.'
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _FieldLabel('Metode Pembayaran'),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tunai saat COD'),
                  value: _tunaiTersedia,
                  onChanged: (value) {
                    if (!value && !_qrisTersedia) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Pilih minimal satu metode pembayaran.'),
                        ),
                      );
                      return;
                    }
                    setState(() => _tunaiTersedia = value);
                  },
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('QRIS pribadi'),
                  value: _qrisTersedia,
                  onChanged: (value) async {
                    if (value) {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('QRIS milik penjual'),
                          content: const Text(
                            'Reloop tidak memproses pembayaran QRIS melalui Midtrans. '
                            'Jika mengaktifkan QRIS, penjual perlu menyiapkan QRIS '
                            'pribadi dan menunjukkannya saat bertemu/COD. Pembayaran '
                            'diterima langsung oleh penjual.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Batal'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Mengerti, aktifkan'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true && mounted) {
                        setState(() => _qrisTersedia = true);
                      }
                    } else {
                      if (!_tunaiTersedia) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Pilih minimal satu metode pembayaran.',
                            ),
                          ),
                        );
                        return;
                      }
                      setState(() => _qrisTersedia = false);
                    }
                  },
                ),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.qr_code_2_rounded, color: reloopGreen, size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pembeli hanya dapat memilih metode yang diaktifkan. '
                        'Untuk QRIS, penjual menyiapkan QRIS pribadi dan '
                        'menunjukkannya saat bertemu/COD. Reloop tidak '
                        'memproses pembayaran QRIS dengan Midtrans; dana '
                        'diterima langsung oleh penjual.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: darkGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F6EF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD5EBDD)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: reloopGreen, size: 19),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Barang yang dikirim akan menunggu pemeriksaan admin. '
                    'Barang baru tampil setelah disetujui.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: darkGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: reloopGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Unggah Barang',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryField() => FutureBuilder<List<Kategori>>(
    future: _categoriesFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: CircularProgressIndicator(color: reloopGreen)),
        );
      }
      if (snapshot.hasError) {
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2EAE5)),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Kategori gagal dimuat dari server.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
              TextButton(
                onPressed: () => setState(
                  () => _categoriesFuture = KategoriService.fetchKategori(),
                ),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        );
      }

      final categoriesFromApi = snapshot.data ?? const <Kategori>[];
      final categories = [
        ...categoriesFromApi.where((category) => category.id == 1),
        ...categoriesFromApi.where((category) => category.id != 1),
      ];
      if (_categoryId != null &&
          !categories.any((category) => category.id == _categoryId)) {
        _categoryId = null;
      }
      return DropdownButtonFormField<int>(
        initialValue: _categoryId,
        isExpanded: true,
        decoration: _inputDecoration('Pilih kategori'),
        items: categories
            .map(
              (category) => DropdownMenuItem<int>(
                value: category.id,
                child: Text(category.nama),
              ),
            )
            .toList(),
        onChanged: (value) => setState(() {
          _categoryId = value;
          if (value != 1) {
            _selectedSize = null;
            _selectedMaterial = null;
            _customSize.clear();
            _customMaterial.clear();
          }
          if (value != 5) _customCategory.clear();
        }),
        validator: (value) => value == null ? 'Pilih kategori barang.' : null,
      );
    },
  );

  Widget _sectionCard({required Widget child}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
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

  List<Widget> _fashionFields() => [
    const SizedBox(height: 16),
    const _FieldLabel('Bahan'),
    const SizedBox(height: 6),
    DropdownButtonFormField<String>(
      initialValue: _selectedMaterial,
      decoration: _inputDecoration('Pilih bahan'),
      items: const [
        DropdownMenuItem(value: 'Katun', child: Text('Katun')),
        DropdownMenuItem(value: 'Polyester', child: Text('Polyester')),
        DropdownMenuItem(value: 'Denim', child: Text('Denim')),
        DropdownMenuItem(value: 'Linen', child: Text('Linen')),
        DropdownMenuItem(value: 'Kanvas', child: Text('Kanvas')),
        DropdownMenuItem(value: 'Kulit', child: Text('Kulit')),
        DropdownMenuItem(value: 'Nilon', child: Text('Nilon')),
        DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
      ],
      onChanged: (value) => setState(() => _selectedMaterial = value),
      validator: (value) =>
          value == null ? 'Pilih bahan produk fashion.' : null,
    ),
    if (_selectedMaterial == 'Lainnya') ...[
      const SizedBox(height: 8),
      TextFormField(
        controller: _customMaterial,
        textCapitalization: TextCapitalization.words,
        decoration: _inputDecoration('Masukkan bahan'),
        validator: (value) => value == null || value.trim().isEmpty
            ? 'Bahan produk wajib diisi.'
            : null,
      ),
    ],
    const SizedBox(height: 16),
    const _FieldLabel('Ukuran'),
    const SizedBox(height: 6),
    DropdownButtonFormField<String>(
      initialValue: _selectedSize,
      decoration: _inputDecoration('Pilih ukuran'),
      items: const [
        DropdownMenuItem(value: 'S', child: Text('S')),
        DropdownMenuItem(value: 'M', child: Text('M')),
        DropdownMenuItem(value: 'L', child: Text('L')),
        DropdownMenuItem(value: 'XL', child: Text('XL')),
        DropdownMenuItem(value: 'XXL', child: Text('XXL')),
        DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
      ],
      onChanged: (value) => setState(() => _selectedSize = value),
      validator: (value) =>
          value == null ? 'Pilih ukuran produk fashion.' : null,
    ),
    if (_selectedSize == 'Lainnya') ...[
      const SizedBox(height: 8),
      TextFormField(
        controller: _customSize,
        textCapitalization: TextCapitalization.words,
        decoration: _inputDecoration('Masukkan ukuran'),
        validator: (value) => value == null || value.trim().isEmpty
            ? 'Ukuran produk wajib diisi.'
            : null,
      ),
    ],
  ];

  Widget _successContent() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pengajuan barang berhasil dikirim',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: darkGreen,
              ),
            ),
            const SizedBox(height: 20),
            const Icon(
              Icons.check_circle_outline,
              color: reloopGreen,
              size: 72,
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E4E1)),
              ),
              child: Column(
                children: [
                  const Text(
                    'Status barang',
                    style: TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF2D8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Menunggu verifikasi admin',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF9B6500),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '“${_name.text.trim()}” akan tampil di toko setelah admin menyetujui pengajuan.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: darkGreen,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: reloopGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Kembali',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ambil setidaknya satu foto barang.')),
      );
      return;
    }
    if (_photos.length > 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal 5 foto untuk satu produk.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final kategoriId = _categoryId;
      if (kategoriId == null) {
        throw StateError('Pilih kategori barang terlebih dahulu.');
      }
      await SellerProdukService.tambahProduk(
        kategoriId: kategoriId,
        namaBarang: _name.text.trim(),
        kondisi: _condition,
        harga: double.parse(_price.text.replaceAll('.', '').trim()),
        deskripsi: _description.text.trim(),
        tunaiTersedia: _tunaiTersedia,
        qrisTersedia: _qrisTersedia,
        kategoriLainnya: kategoriId == 5 ? _customCategory.text.trim() : null,
        ukuranPilihan: kategoriId == 1 ? _selectedSize : null,
        ukuranLainnya: _customSize.text,
        bahanPilihan: kategoriId == 1 ? _selectedMaterial : null,
        bahanLainnya: _customMaterial.text,
        foto: _photos,
      );
      await SellerProductDraftService.delete();
      if (mounted) setState(() => _submitted = true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _photoThumbnail(int index) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            _photos[index],
            width: 88,
            height: 88,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          right: 4,
          top: 4,
          child: _removeMediaButton(
            () => setState(() => _photos.removeAt(index)),
          ),
        ),
        Positioned(
          left: 5,
          bottom: 5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${index + 1}',
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _addMediaTile() => InkWell(
    onTap: _pickingMedia || _photos.length >= 5 ? null : _takePhoto,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: 88,
      height: 88,
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD9E8DF)),
      ),
      child: _pickingMedia
          ? const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      _photos.length >= 5
                          ? Icons.check_circle_outline
                          : Icons.photo_camera_outlined,
                      color: reloopGreen,
                      size: 25,
                    ),
                    if (_photos.length < 5)
                      const Positioned(
                        right: -7,
                        top: -5,
                        child: Icon(
                          Icons.add_circle,
                          color: reloopGreen,
                          size: 14,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _photos.length >= 5 ? 'Maksimal 5' : 'Tambah foto',
                  style: const TextStyle(fontSize: 10, color: darkGreen),
                ),
              ],
            ),
    ),
  );

  Widget _removeMediaButton(VoidCallback onPressed) => Material(
    color: Colors.black54,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onPressed,
      child: const SizedBox(
        width: 22,
        height: 22,
        child: Icon(Icons.close, size: 14, color: Colors.white),
      ),
    ),
  );

  Future<void> _takePhoto() async {
    if (_photos.length >= 5) return;
    setState(() => _pickingMedia = true);
    try {
      final capture = await Navigator.push<SellerProductCameraResult>(
        context,
        MaterialPageRoute<SellerProductCameraResult>(
          builder: (_) => const SellerProductCameraPage(),
        ),
      );
      if (capture?.photoBytes != null && mounted) {
        setState(() => _photos.add(capture!.photoBytes!));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Kamera tidak dapat dibuka. Periksa izin kamera lalu coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingMedia = false);
    }
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: darkGreen,
    ),
  );
}

InputDecoration _inputDecoration(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(fontSize: 13, color: Colors.black54),
  filled: true,
  fillColor: Colors.white,
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(7),
    borderSide: const BorderSide(color: Color(0xFFD9DDD9)),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(7),
    borderSide: const BorderSide(color: Color(0xFFD9DDD9)),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(7),
    borderSide: const BorderSide(color: reloopGreen),
  ),
);
