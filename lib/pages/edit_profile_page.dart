import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import '../services/profile_service.dart';
import '../services/session.dart';
import '../theme/reloop_theme.dart';
import 'pages penjual/pages_penjual/seller_product_camera_page.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _nama;
  late final TextEditingController _nim;
  late final TextEditingController _email;
  late final TextEditingController _prodi;
  late final TextEditingController _jurusan;
  late final TextEditingController _noHp;
  late final TextEditingController _alamat;

  String? _jenisKelamin;
  bool _saving = false;
  bool _uploadingPhoto = false;
  Uint8List? _selectedPhotoBytes;

  @override
  void initState() {
    super.initState();
    final u = Session.user;

    _nama = TextEditingController(text: _s(u['nama']));
    _nim = TextEditingController(text: _s(u['nim']));
    _email = TextEditingController(text: _s(u['email']));
    _prodi = TextEditingController(text: _s(u['program_studi']));
    _jurusan = TextEditingController(text: _s(u['jurusan']));
    _noHp = TextEditingController(text: _s(u['no_hp']));
    _alamat = TextEditingController(text: _s(u['alamat']));

    final jk = _s(u['jenis_kelamin']);
    _jenisKelamin = jk.isEmpty ? null : jk;
  }

  String _s(dynamic v) => v?.toString() ?? '';

  Future<void> _pilihFoto(ImageSource source) async {
    Navigator.pop(context);
    try {
      Uint8List? imageBytes;
      String filename;

      if (source == ImageSource.camera) {
        final capture = await Navigator.push<SellerProductCameraResult>(
          context,
          MaterialPageRoute<SellerProductCameraResult>(
            builder: (_) =>
                const SellerProductCameraPage(title: 'Ambil Foto Profil'),
          ),
        );
        imageBytes = capture?.photoBytes;
        filename = 'foto-profil.jpg';
      } else {
        final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
          maxWidth: 1200,
        );
        if (picked == null || !mounted) return;
        imageBytes = await picked.readAsBytes();
        filename = picked.name;
      }

      if (imageBytes == null || !mounted) return;
      setState(() {
        _selectedPhotoBytes = imageBytes;
        _uploadingPhoto = true;
      });
      final data = await ProfileService.uploadProfilePhotoBytes(
        imageBytes,
        filename: filename,
      );
      Session.perbarui(data);
      if (!mounted) return;
      setState(() => _selectedPhotoBytes = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _tampilkanPilihanFoto() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: reloopGreen,
              ),
              title: const Text('Pilih dari Galeri'),
              onTap: () => _pilihFoto(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: reloopGreen,
              ),
              title: const Text('Ambil dengan Kamera'),
              onTap: () => _pilihFoto(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final c in [_nama, _nim, _email, _prodi, _jurusan, _noHp, _alamat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    setState(() => _saving = true);

    try {
      final data = await ProfileService.updateProfile(
        jenisKelamin: _jenisKelamin,
        noHp: _noHp.text.trim(),
        alamat: _alamat.text.trim(),
      );

      Session.perbarui(data);

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec({bool readOnly = false}) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFFD8E5DE)),
    );

    return InputDecoration(
      filled: true,
      fillColor: readOnly ? const Color(0xFFF2F4F3) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: reloopGreen, width: 1.5),
      ),
    );
  }

  Widget _campur(String label, Widget input) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: darkGreen,
            ),
          ),
          const SizedBox(height: 6),
          input,
        ],
      ),
    );
  }

  Widget _fotoPlaceholder() => Container(
    color: sageGreen,
    alignment: Alignment.center,
    child: const Icon(Icons.person, size: 60, color: darkGreen),
  );

  Widget _text(
    TextEditingController c, {
    bool readOnly = false,
    TextInputType? tipe,
    int maxLines = 1,
  }) {
    return TextField(
      controller: c,
      readOnly: readOnly,
      keyboardType: tipe,
      maxLines: maxLines,
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 14,
        color: readOnly ? Colors.black54 : darkGreen,
      ),
      decoration: _dec(readOnly: readOnly),
    );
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
        title: const Text(
          'Edit Profil',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 124,
                        height: 124,
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: reloopGreen,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: _selectedPhotoBytes != null
                              ? Image.memory(
                                  _selectedPhotoBytes!,
                                  fit: BoxFit.cover,
                                )
                              : Session.fotoProfilUrl != null
                              ? Image.network(
                                  Session.fotoProfilUrl!,
                                  fit: BoxFit.cover,
                                  headers: ApiConfig.imageRequestHeaders(
                                    Session.fotoProfilUrl!,
                                  ),
                                  errorBuilder: (_, _, _) => _fotoPlaceholder(),
                                )
                              : _fotoPlaceholder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: OutlinedButton.icon(
                        onPressed: _uploadingPhoto
                            ? null
                            : _tampilkanPilihanFoto,
                        icon: _uploadingPhoto
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.edit_outlined),
                        label: Text(
                          _uploadingPhoto
                              ? 'Mengunggah Foto...'
                              : 'Ganti Foto Profil',
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // data dari KTM, tidak bisa diubah
                    _campur('Nama', _text(_nama, readOnly: true)),
                    _campur('NIM', _text(_nim, readOnly: true)),
                    _campur('Email', _text(_email, readOnly: true)),
                    _campur('Program Studi', _text(_prodi, readOnly: true)),

                    // jenis kelamin dan kontak dapat diisi user
                    _campur(
                      'Jenis Kelamin',
                      DropdownButtonFormField<String>(
                        initialValue: _jenisKelamin,
                        isExpanded: true,
                        decoration: _dec(),
                        items: const [
                          DropdownMenuItem(
                            value: 'L',
                            child: Text('Laki-laki'),
                          ),
                          DropdownMenuItem(
                            value: 'P',
                            child: Text('Perempuan'),
                          ),
                        ],
                        onChanged: (v) => setState(() => _jenisKelamin = v),
                      ),
                    ),
                    _campur('Jurusan', _text(_jurusan, readOnly: true)),
                    _campur(
                      'Nomor Telepon',
                      _text(_noHp, tipe: TextInputType.phone),
                    ),
                    _campur('Alamat', _text(_alamat, maxLines: 3)),

                    const SizedBox(height: 8),

                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _simpan,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: reloopGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'SIMPAN',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600,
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
      ),
    );
  }
}
