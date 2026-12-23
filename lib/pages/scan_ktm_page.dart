// import 'dart:io';
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:image/image.dart' as img;
import 'package:webview_flutter/webview_flutter.dart';

// import 'dart:convert';
import '../services/camera_service.dart';
// import 'package:flutter/foundation.dart';
// import 'package:flutter/services.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'login_page.dart';
import '../services/simadu_html_reader.dart';

import 'package:reloop_mobile/config/api_config.dart';

const Color reloopGreen = Color(0xFF009B73);
const Color reloopDark = Color(0xFF173A2F);
const Color reloopBorder = Color(0xFFD8E5DE);
const Color reloopMint = Color(0xFFC5E5D6);

Uint8List _compressKtmForUpload(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return bytes;

  var image = decoded;
  if (image.width > 2200) {
    image = img.copyResize(image, width: 2200);
  }

  var compressed = img.encodeJpg(image, quality: 82);
  for (final quality in [76, 70, 64]) {
    if (compressed.length <= 4 * 1024 * 1024) break;
    compressed = img.encodeJpg(image, quality: quality);
  }

  if (compressed.length > 4 * 1024 * 1024 && image.width > 1600) {
    image = img.copyResize(image, width: 1600);
    compressed = img.encodeJpg(image, quality: 68);
  }

  return Uint8List.fromList(compressed);
}

class ScanKtmPage extends StatefulWidget {
  final String email;

  const ScanKtmPage({super.key, required this.email});

  @override
  State<ScanKtmPage> createState() => _ScanKtmPageState();
}

class _ScanKtmPageState extends State<ScanKtmPage> {
  CameraController? _cameraController;

  Uint8List? _ktmImage;
  String _recognizedText = '';
  String? _qrUrl;
  bool _isCameraReady = false;
  bool _isProcessing = false;
  bool _isUploading = false;
  bool _isReadable = false;
  bool _showTransition = false;
  String? _cameraError;
  final SimaduHtmlReader _simaduHtmlReader = SimaduHtmlReader();

  // static const String _verifyKtmUrl =
  //   'http://127.0.0.1:8000/api/auth/register/verify-ktm';

  static final String _verifyKtmUrl = ApiConfig.verifyKtm;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    debugPrint('Memulai inisialisasi kamera...');

    try {
      final cameras = await availableCameras();

      debugPrint('Jumlah kamera ditemukan: ${cameras.length}');

      if (cameras.isEmpty) {
        throw Exception('Kamera tidak ditemukan.');
      }

      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = await initializeCameraWithFallback(
        backCamera,
        presets: const [
          ResolutionPreset.max,
          ResolutionPreset.high,
          ResolutionPreset.medium,
          ResolutionPreset.low,
        ],
        enableAudio: false,
      );

      if (!mounted) {
        await releaseCameraController(controller);
        return;
      }

      setState(() {
        _cameraController = controller;
        _isCameraReady = true;
        _cameraError = null;
      });
    } catch (e, stackTrace) {
      debugPrint('Gagal inisialisasi kamera: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _cameraError =
            'Kamera tidak dapat dibuka. Periksa izin kamera perangkat.';
        _isCameraReady = false;
      });
    }
  }

  Future<void> _retryCamera() async {
    if (_isProcessing) return;

    final oldController = _cameraController;
    setState(() {
      _cameraController = null;
      _isCameraReady = false;
      _cameraError = null;
    });

    if (oldController != null) {
      await releaseCameraController(oldController);
    }

    if (mounted) await _initializeCamera();
  }

  Future<void> _scanKtm() async {
    final controller = _cameraController;

    if (controller == null ||
        !controller.value.isInitialized ||
        _isProcessing) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _isReadable = false;
      _recognizedText = '';
    });

    try {
      // ambil foto KTM.
      final XFile photo = await controller.takePicture();
      final Uint8List newBytes = await photo.readAsBytes();

      // Baca payload QR KTM dari foto. Data mahasiswa tetap diambil server
      // dari halaman SIMADU, bukan dari teks yang tercetak di foto.
      final scanner = BarcodeScanner(formats: const [BarcodeFormat.qrCode]);
      late final List<Barcode> barcodes;
      try {
        barcodes = await scanner.processImage(
          InputImage.fromFilePath(photo.path),
        );
      } finally {
        await scanner.close();
      }

      final qrCandidates = barcodes
          .map((barcode) => barcode.rawValue?.trim())
          .whereType<String>()
          .where((value) => value.isNotEmpty)
          .toList(growable: false);
      var qrPayload = qrCandidates.isNotEmpty ? qrCandidates.first : '';
      String? normalizedQrUrl;
      for (final candidate in qrCandidates) {
        final candidateUrl = _normalizeSimaduKtmUrl(candidate);
        if (candidateUrl != null) {
          qrPayload = candidate;
          normalizedQrUrl = candidateUrl;
          break;
        }
      }
      final readable = normalizedQrUrl != null;
      final parsedQrPayload = Uri.tryParse(qrPayload);
      final maskedPath = parsedQrPayload?.path.replaceAll(RegExp(r'\d'), '•');
      debugPrint(
        'QR KTM shape: scheme=${parsedQrPayload?.scheme}, '
        'host=${parsedQrPayload?.host}, path=$maskedPath, '
        'query=${parsedQrPayload?.hasQuery}',
      );
      final newText = readable ? normalizedQrUrl : '';
      debugPrint(
        'QR KTM ditemukan: ${barcodes.length}; format SIMADU valid: $readable',
      );

      if (!mounted) return;

      // simpan foto dan payload QR untuk dikirim ke server
      setState(() {
        _ktmImage = newBytes;
        _recognizedText = newText;
        _qrUrl = normalizedQrUrl;
        _isReadable = readable;
      });

      // hentikan kamera setelah foto berhasil diambil
      await releaseCameraController(controller);

      if (!mounted) return;

      setState(() {
        _cameraController = null;
        _isCameraReady = false;
        _isProcessing = false;
      });

      _showMessage(
        readable
            ? 'QR KTM SIMADU berhasil dibaca.'
            : barcodes.isEmpty || qrPayload.isEmpty
            ? 'QR belum terdeteksi. Dekatkan KTM sampai QR terlihat tajam, pastikan tidak silau, lalu scan ulang.'
            : 'QR terbaca, tetapi bukan tautan KTM SIMADU yang didukung. Pastikan QR mengarah ke halaman detail KTM SIMADU.',
      );
    } catch (e, stackTrace) {
      debugPrint('Gagal memindai KTM: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        setState(() {
          _isProcessing = false;
        });

        _showMessage('Gagal memindai KTM. Silakan coba kembali.');
      }
    }
  }

  String? _normalizeSimaduKtmUrl(String payload) {
    final uri = Uri.tryParse(payload.trim());
    if (uri == null ||
        !const ['http', 'https'].contains(uri.scheme.toLowerCase()) ||
        !const {
          'simadu.polines.ac.id',
          'www.simadu.polines.ac.id',
        }.contains(uri.host.toLowerCase()) ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && uri.port != 443) ||
        !RegExp(r'^/ktm/detail/\d{1,20}/?$').hasMatch(uri.path)) {
      return null;
    }

    // Sebagian QR lama menyimpan URL HTTP atau garis miring di akhir.
    // Ubah ke URL HTTPS kanonis agar validasi backend tetap ketat.
    final canonicalPath = uri.path.endsWith('/')
        ? uri.path.substring(0, uri.path.length - 1)
        : uri.path;
    return Uri(
      scheme: 'https',
      host: 'simadu.polines.ac.id',
      path: canonicalPath,
      query: uri.hasQuery ? uri.query : null,
    ).toString();
  }

  Future<void> _retakeKtm() async {
    if (_isProcessing) return;

    debugPrint('========== SCAN ULANG KTM ==========');

    final oldController = _cameraController;

    setState(() {
      _ktmImage = null;
      _recognizedText = '';
      _qrUrl = null;
      _isReadable = false;
      _isProcessing = true;

      _cameraController = null;
      _isCameraReady = false;
      _cameraError = null;
      _showTransition = false;
    });

    try {
      if (oldController != null) {
        await releaseCameraController(oldController);
      }

      if (!mounted) return;

      await _initializeCamera();

      if (!mounted) return;

      debugPrint('Status kamera setelah scan ulang: $_isCameraReady');

      if (!_isCameraReady) {
        _showMessage('Kamera gagal dibuka kembali. Silakan coba lagi.');
      }
    } catch (e, stackTrace) {
      debugPrint('Gagal membuka kamera ulang: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _cameraError = 'Kamera gagal dibuka kembali.';
        _isCameraReady = false;
      });

      _showMessage('Gagal membuka kamera kembali.');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _uploadKtm() async {
    if (_ktmImage == null || !_isReadable || _qrUrl == null || _isProcessing) {
      _showMessage('Silakan scan KTM sampai terbaca terlebih dahulu.');
      return;
    }

    setState(() {
      _isProcessing = true;
      _isUploading = true;
      _showTransition = false;
    });

    try {
      final simaduHtml = await _simaduHtmlReader.capture(_qrUrl!);

      if (!mounted) return;
      if (simaduHtml.isEmpty) {
        setState(() {
          _isProcessing = false;
          _isUploading = false;
          _showTransition = false;
        });
        return;
      }

      final uri = Uri.parse(_verifyKtmUrl);
      final uploadImage = await compute(_compressKtmForUpload, _ktmImage!);

      if (uploadImage.length > 4 * 1024 * 1024) {
        throw Exception(
          'Ukuran foto KTM masih terlalu besar. Silakan scan ulang dengan pencahayaan cukup.',
        );
      }

      debugPrint('========== UPLOAD KTM ==========');
      debugPrint('URL API: $uri');
      debugPrint('Ukuran foto setelah kompresi: ${uploadImage.length} bytes');
      debugPrint(
        'Mengirim foto, URL QR, dan HTML halaman SIMADU ke Laravel...',
      );

      final request = http.MultipartRequest('POST', uri);

      request.fields['email'] = widget.email;
      request.fields['qr_url'] = _qrUrl!;
      request.fields['simadu_html'] = simaduHtml;

      request.files.add(
        http.MultipartFile.fromBytes(
          'ktm_image',
          uploadImage,
          filename: 'ktm.jpg',
        ),
      );

      request.headers['Accept'] = 'application/json';
      if (ApiConfig.target == 'ngrok') {
        request.headers['ngrok-skip-browser-warning'] = 'true';
      }

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 90),
      );

      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('STATUS API: ${response.statusCode}');
      debugPrint('================================');

      dynamic decoded;

      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = null;
      }

      final Map<String, dynamic> result = decoded is Map<String, dynamic>
          ? decoded
          : {};

      if (!mounted) return;

      if (response.statusCode == 200 && result['data'] is Map) {
        final serverData = Map<String, dynamic>.from(result['data'] as Map);

        if (serverData['next'] != 'complete-registration') {
          setState(() {
            _isProcessing = false;
            _isUploading = false;
            _showTransition = false;
          });

          _showMessage('Respons API tidak sesuai dengan alur registrasi.');
          return;
        }

        debugPrint('Data KTM SIMADU berhasil diproses oleh server.');

        await Future.delayed(const Duration(milliseconds: 500));

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => RegistrationNextPage(
              email: widget.email,
              ktmImage: _ktmImage!,
              recognizedText: _recognizedText,
              serverData: serverData,
            ),
          ),
        );

        return;
      }

      final errors = result['errors'];
      final messages = <String>[];

      if (errors is Map) {
        for (final value in errors.values) {
          if (value is List) {
            messages.addAll(value.map((e) => e.toString()));
          } else {
            messages.add(value.toString());
          }
        }
      }

      final message = [
        result['message']?.toString(),
        ...messages,
      ].where((s) => s != null && s.isNotEmpty).join('\n');

      setState(() {
        _isProcessing = false;
        _isUploading = false;
        _showTransition = false;
      });

      _showMessage(
        message.isNotEmpty
            ? 'HTTP ${response.statusCode}: $message'
            : 'Upload gagal. HTTP ${response.statusCode}.',
      );
    } on TimeoutException catch (e) {
      debugPrint('UPLOAD KTM TIMEOUT: $e');

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _isUploading = false;
        _showTransition = false;
      });

      _showMessage(
        e.message ?? 'Waktu membaca atau mengirim data KTM habis. Coba lagi.',
      );
    } catch (e, stackTrace) {
      debugPrint('UPLOAD KTM GAGAL: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _isUploading = false;
        _showTransition = false;
      });

      _showMessage('Gagal membaca atau mengirim data KTM: $e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 12),
        ),
      ),
    );
  }

  Widget _buildTransitionPage() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),

                    const Text(
                      'Verifikasi Identitas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        color: reloopDark,
                      ),
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Scan kartu mahasiswa kamu sebagai bukti '
                      'identitas. Pastikan data terlihat jelas dan tidak '
                      'buram.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15,
                        height: 1.55,
                        color: reloopDark,
                      ),
                    ),

                    const SizedBox(height: 28),

                    Center(
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 360),
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                        decoration: BoxDecoration(
                          color: reloopMint,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            SizedBox(
                              height: 340,
                              width: double.infinity,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.memory(_ktmImage!, fit: BoxFit.contain),

                                  const _ScanCorners(),
                                ],
                              ),
                            ),

                            const SizedBox(height: 26),

                            const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.crop_free_rounded,
                                  size: 22,
                                  color: Color(0xFF638675),
                                ),
                                SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    'Posisikan KTM dalam bingkai',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: reloopDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 26),

                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: reloopGreen,
                          ),
                        ),
                        SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            'Menyiapkan data mahasiswa...',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: reloopDark,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    final controller = _cameraController;
    if (controller != null) unawaited(releaseCameraController(controller));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_showTransition) {
      return _buildTransitionPage();
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 12),
                        const Text(
                          'Verifikasi Identitas',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: reloopDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Scan kartu mahasiswa kamu sebagai bukti\n'
                          'identitas. Dekatkan QR sampai terlihat tajam,\n'
                          'gunakan cahaya cukup, dan hindari pantulan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            height: 1.45,
                            color: reloopDark,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Bingkai kamera vertikal.
                        Center(
                          child: Container(
                            width: 250,
                            height: 340,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: reloopMint,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (_ktmImage != null)
                                    Image.memory(
                                      _ktmImage!,
                                      fit: BoxFit.contain,
                                      key: ObjectKey(_ktmImage),
                                    )
                                  else if (_isCameraReady &&
                                      _cameraController != null &&
                                      _cameraController!.value.isInitialized)
                                    CameraPreview(
                                      _cameraController!,
                                      key: const ValueKey(
                                        'live-camera-preview',
                                      ),
                                    )
                                  else
                                    Container(
                                      color: const Color(0xFFEAE9E5),
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.all(16),
                                      child: Text(
                                        _cameraError ?? 'Menyiapkan kamera...',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 12,
                                          color: reloopDark,
                                        ),
                                      ),
                                    ),

                                  const _ScanCorners(),

                                  if (_isProcessing && !_isUploading)
                                    Container(
                                      color: Colors.white.withValues(
                                        alpha: 0.78,
                                      ),
                                      child: const Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            CircularProgressIndicator(
                                              color: reloopGreen,
                                            ),
                                            SizedBox(height: 10),
                                            Text(
                                              'Membaca KTM...',
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 11,
                                                color: reloopDark,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),
                        if (_cameraError != null && _ktmImage == null) ...[
                          OutlinedButton.icon(
                            onPressed: _isProcessing ? null : _retryCamera,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba buka kamera lagi'),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isReadable
                                  ? Icons.check_circle_outline
                                  : Icons.center_focus_weak,
                              size: 16,
                              color: _isReadable
                                  ? reloopGreen
                                  : const Color(0xFF638675),
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                _isReadable
                                    ? 'KTM berhasil terbaca'
                                    : _ktmImage == null
                                    ? 'Posisikan KTM dalam bingkai'
                                    : 'KTM belum memenuhi pemeriksaan',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: reloopDark,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // if (_recognizedText.isNotEmpty) ...[
                        //   const SizedBox(height: 12),
                        //   Container(
                        //     padding: const EdgeInsets.all(12),
                        //     decoration: BoxDecoration(
                        //       color: const Color(0xFFF6FAF8),
                        //       border: Border.all(color: reloopBorder),
                        //       borderRadius: BorderRadius.circular(8),
                        //     ),
                        //     child: Column(
                        //       crossAxisAlignment: CrossAxisAlignment.start,
                        //       children: [
                        //         const Text(
                        //           'Hasil pembacaan',
                        //           style: TextStyle(
                        //             fontFamily: 'Poppins',
                        //             fontSize: 11,
                        //             fontWeight: FontWeight.w800,
                        //             color: reloopDark,
                        //           ),
                        //         ),
                        //         const SizedBox(height: 6),
                        //         Text(
                        //           _recognizedText,
                        //           maxLines: 5,
                        //           overflow: TextOverflow.ellipsis,
                        //           style: const TextStyle(
                        //             fontFamily: 'Poppins',
                        //             fontSize: 10,
                        //             color: reloopDark,
                        //           ),
                        //         ),
                        //       ],
                        //     ),
                        //   ),
                        // ],
                        const SizedBox(height: 18),

                        if (_ktmImage == null) ...[
                          SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: _isCameraReady && !_isProcessing
                                  ? _scanKtm
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: reloopGreen,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: Colors.grey.shade300,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: const Text(
                                'SCAN KTM',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ] else ...[
                          SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: _isProcessing ? null : _retakeKtm,
                              icon: const Icon(
                                Icons.camera_alt_outlined,
                                color: reloopGreen,
                              ),
                              label: const Text(
                                'SCAN ULANG KTM',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: reloopGreen,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: reloopGreen),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: _isReadable && !_isProcessing
                                  ? _uploadKtm
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: reloopGreen,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: _isUploading
                                    ? reloopGreen
                                    : Colors.grey.shade300,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: _isUploading
                                  ? const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 17,
                                          height: 17,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        ),
                                        SizedBox(width: 9),
                                        Text(
                                          'MEMBACA DATA KTM...',
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    )
                                  : const Text(
                                      'UPLOAD FOTO KTM',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),
                        const Text(
                          'Foto KTM dan QR SIMADU harus terlihat jelas. '
                          'Nama, NIM, dan prodi akan diambil dari SIMADU.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 9,
                            height: 1.4,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: SizedBox(
                width: 1,
                height: 1,
                child: WebViewWidget(controller: _simaduHtmlReader.controller),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanCorners extends StatelessWidget {
  const _ScanCorners();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: const [
        _Corner(top: 0, left: 0, topSide: true, leftSide: true),
        _Corner(top: 0, right: 0, topSide: true, rightSide: true),
        _Corner(bottom: 0, left: 0, bottomSide: true, leftSide: true),
        _Corner(bottom: 0, right: 0, bottomSide: true, rightSide: true),
      ],
    );
  }
}

class _Corner extends StatelessWidget {
  final double? top;
  final double? bottom;
  final double? left;
  final double? right;
  final bool topSide;
  final bool bottomSide;
  final bool leftSide;
  final bool rightSide;

  const _Corner({
    this.top,
    this.bottom,
    this.left,
    this.right,
    this.topSide = false,
    this.bottomSide = false,
    this.leftSide = false,
    this.rightSide = false,
  });

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: reloopGreen, width: 3);

    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: SizedBox(
        width: 20,
        height: 20,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: topSide ? side : BorderSide.none,
              bottom: bottomSide ? side : BorderSide.none,
              left: leftSide ? side : BorderSide.none,
              right: rightSide ? side : BorderSide.none,
            ),
          ),
        ),
      ),
    );
  }
}

class RegistrationNextPage extends StatefulWidget {
  final String email;
  final Uint8List ktmImage;
  final String recognizedText;
  final Map<String, dynamic> serverData;

  const RegistrationNextPage({
    super.key,
    required this.email,
    required this.ktmImage,
    required this.recognizedText,
    required this.serverData,
  });

  @override
  State<RegistrationNextPage> createState() => _RegistrationNextPageState();
}

class _RegistrationNextPageState extends State<RegistrationNextPage> {
  final _formKey = GlobalKey<FormState>();

  final _namaController = TextEditingController();
  final _nimController = TextEditingController();
  final _jurusanController = TextEditingController();
  final _prodiController = TextEditingController();
  final _teleponController = TextEditingController();

  String? _jenisKelamin;
  // bool _showPhoto = true;
  bool _isSaving = false;
  bool _saveSuccess = false;

  @override
  void initState() {
    super.initState();

    _isiDataDariSimadu();
  }

  void _isiDataDariSimadu() {
    _namaController.text = widget.serverData['nama']?.toString().trim() ?? '';
    _nimController.text = widget.serverData['nim']?.toString().trim() ?? '';
    _prodiController.text =
        widget.serverData['program_studi']?.toString().trim() ?? '';
    _jurusanController.text =
        widget.serverData['jurusan']?.toString().trim() ?? '';
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nimController.dispose();
    _jurusanController.dispose();
    _prodiController.dispose();
    _teleponController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      hintText: label,
      hintStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 12,
        color: Colors.black38,
      ),
      filled: true,
      fillColor: const Color(0xFFF9FBFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: reloopBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: reloopBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: reloopGreen, width: 1.5),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint, {
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: keyboardType,
        validator: validator,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: reloopDark,
        ),
        decoration: _decoration(hint),
      ),
    );
  }

  Widget _jenisKelaminField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return DropdownButtonFormField<String>(
            initialValue: _jenisKelamin,
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 19,
              color: reloopGreen,
            ),
            borderRadius: BorderRadius.circular(10),
            elevation: 2,
            menuMaxHeight: 120,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: reloopDark,
            ),
            decoration: _decoration('Jenis kelamin').copyWith(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'L',
                child: Text('Laki-laki', style: TextStyle(fontSize: 12)),
              ),
              DropdownMenuItem(
                value: 'P',
                child: Text('Perempuan', style: TextStyle(fontSize: 12)),
              ),
            ],
            onChanged: (value) {
              setState(() {
                _jenisKelamin = value;
              });
            },
            // validator: (value) =>
            //     value == null ? 'Pilih jenis kelamin' : null,
          );
        },
      ),
    );
  }

  Future<void> _simpanData({bool lewati = false}) async {
    if (lewati) {
      _teleponController.clear();
      setState(() => _jenisKelamin = null);
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _saveSuccess = false;
    });

    try {
      final response = await http.post(
        Uri.parse(ApiConfig.completeRegistration),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': widget.email,
          'jenis_kelamin': _jenisKelamin,
          'no_hp': _teleponController.text.trim(),
        }),
      );

      debugPrint('STATUS COMPLETE REGISTRATION: ${response.statusCode}');
      debugPrint('BODY: ${response.body}');

      final decoded = jsonDecode(response.body);
      final data = decoded is Map ? decoded['data'] : null;

      // anggap berhasil hanya jika server benar-benar mengaktifkan akun
      final berhasil =
          response.statusCode == 200 &&
          data is Map &&
          data['status_akun'] == 'aktif';

      if (!mounted) return;

      if (berhasil) {
        setState(() => _saveSuccess = true);

        await Future.delayed(const Duration(milliseconds: 800));
        if (!mounted) return;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => LoginPage()),
          (route) => false,
        );
        return;
      }

      setState(() => _isSaving = false);

      final message = decoded is Map
          ? decoded['message']?.toString() ?? 'Registrasi gagal.'
          : 'Registrasi gagal.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('HTTP ${response.statusCode}: $message')),
      );
    } catch (e, stackTrace) {
      debugPrint('Gagal menyelesaikan registrasi: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghubungi server. Coba lagi.')),
      );
    }
  }

  Future<bool> _konfirmasiKeluarSebelumSimpan() async {
    final keluar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Simpan data profil terlebih dahulu'),
        content: const Text(
          'Data hasil scan KTM sudah tersimpan. Lengkapi lalu tekan SIMPAN untuk mengaktifkan akun. Jika keluar sekarang, Anda dapat melanjutkan data ini saat login kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('LANJUTKAN ISI'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('KELUAR'),
          ),
        ],
      ),
    );

    return keluar ?? false;
  }

  Widget _buildSavingPage() {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Container(
            width: 340,
            height: 400,
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _saveSuccess
                      ? 'Data Berhasil\ndisimpan'
                      : 'Menyimpan Data...',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                    color: reloopDark,
                  ),
                ),
                const SizedBox(height: 38),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _saveSuccess
                      ? const Icon(
                          Icons.check_circle,
                          key: ValueKey('success'),
                          size: 76,
                          color: reloopGreen,
                        )
                      : const SizedBox(
                          key: ValueKey('loading'),
                          width: 48,
                          height: 48,
                          child: CircularProgressIndicator(
                            strokeWidth: 5,
                            color: reloopGreen,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isSaving) {
      return _buildSavingPage();
    }

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop ||
            !await _konfirmasiKeluarSebelumSimpan() ||
            !context.mounted) {
          return;
        }
        Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  Center(
                    child: Image.asset(
                      'assets/images/logo_reloop.png',
                      width: 68,
                      height: 68,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Reloop',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: reloopGreen,
                    ),
                  ),
                  const SizedBox(height: 38),
                  const Text(
                    'Periksa dan lengkapi data anda',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: reloopDark,
                    ),
                  ),
                  const SizedBox(height: 12),

                  _field(
                    _namaController,
                    'Nama lengkap',
                    readOnly: true,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Nama wajib diisi'
                        : null,
                  ),

                  _jenisKelaminField(),

                  // Padding(
                  //   padding: const EdgeInsets.only(bottom: 9),
                  //   child: DropdownButtonFormField<String>(
                  //     initialValue: _jenisKelamin,
                  //     isExpanded: true,
                  //     menuMaxHeight: 120,
                  //     icon: const Icon(
                  //       Icons.keyboard_arrow_down_rounded,
                  //       size: 19,
                  //       color: reloopGreen,
                  //     ),
                  //     borderRadius: BorderRadius.circular(10),
                  //     elevation: 2,
                  //     style: const TextStyle(
                  //       fontFamily: 'Poppins',
                  //       fontSize: 12,
                  //       color: reloopDark,
                  //     ),
                  //     decoration: _decoration(
                  //       'Jenis kelamin',
                  //     ).copyWith(
                  //       contentPadding: const EdgeInsets.symmetric(
                  //         horizontal: 16,
                  //         vertical: 4,
                  //       ),
                  //     ),
                  //   items: const
                  //   [
                  //     DropdownMenuItem(
                  //       value: 'L',
                  //       child: Padding(
                  //         padding: EdgeInsets.symmetric(horizontal: 12),
                  //         child: Text(
                  //           'Laki-laki',
                  //           style: TextStyle(fontSize: 12),
                  //         ),
                  //       ),
                  //     ),
                  //     DropdownMenuItem(
                  //       value: 'P',
                  //       child: Padding(
                  //         padding: EdgeInsets.symmetric(horizontal: 12),
                  //         child: Text(
                  //           'Perempuan',
                  //           style: TextStyle(fontSize: 12),
                  //         ),
                  //       ),
                  //     ),
                  //   ],
                  //     onChanged: (value)
                  //     {
                  //       setState(()
                  //         {
                  //           _jenisKelamin = value;
                  //         });
                  //     },
                  //     validator: (value) =>
                  //         value == null
                  //             ? 'Pilih jenis kelamin'
                  //             : null,
                  //   ),
                  // ),
                  _field(
                    _nimController,
                    'Nomor induk mahasiswa (NIM)',
                    readOnly: true,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'NIM wajib diisi'
                        : null,
                  ),

                  _field(
                    _jurusanController,
                    'Jurusan',
                    readOnly: true,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Jurusan tidak ditemukan pada data SIMADU'
                        : null,
                  ),

                  _field(
                    _prodiController,
                    'Program studi',
                    readOnly: true,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Program studi wajib diisi'
                        : null,
                  ),

                  _field(
                    _teleponController,
                    'Nomor telepon',
                    keyboardType: TextInputType.phone,
                  ),

                  const SizedBox(height: 8),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => _simpanData(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: reloopGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(7),
                        ),
                        elevation: 3,
                      ),
                      child: const Text(
                        'SIMPAN',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => _simpanData(lewati: true),
                      child: const Text(
                        'Lewati >',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: reloopDark,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
