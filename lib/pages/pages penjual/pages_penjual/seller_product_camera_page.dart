import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../services/camera_service.dart';
import '../../../theme/reloop_theme.dart';

class SellerProductCameraPage extends StatefulWidget {
  final String title;

  const SellerProductCameraPage({super.key, this.title = 'Ambil Foto Barang'});

  @override
  State<SellerProductCameraPage> createState() =>
      _SellerProductCameraPageState();
}

class _SellerProductCameraPageState extends State<SellerProductCameraPage> {
  CameraController? _camera;
  bool _loading = true;
  bool _takingPhoto = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _openCamera();
  }

  Future<void> _openCamera() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    CameraController? nextCamera;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException('NoCamera', 'Kamera tidak ditemukan.');
      }
      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      nextCamera = await initializeCameraWithFallback(
        backCamera,
        presets: const [
          ResolutionPreset.high,
          ResolutionPreset.medium,
          ResolutionPreset.low,
        ],
        enableAudio: false,
      );
      if (!mounted) {
        await releaseCameraController(nextCamera);
        return;
      }
      setState(() {
        _camera = nextCamera;
        _loading = false;
      });
    } on CameraException catch (error) {
      await releaseCameraController(nextCamera);
      if (!mounted) return;
      setState(() {
        _error = error.code == 'CameraAccessDenied'
            ? 'Izin kamera ditolak. Aktifkan izin kamera untuk Reloop di pengaturan HP.'
            : 'Kamera tidak dapat dibuka. ${error.description ?? ''}';
        _loading = false;
      });
    } catch (_) {
      await releaseCameraController(nextCamera);
      if (!mounted) return;
      setState(() {
        _error = 'Kamera tidak dapat dibuka. Periksa izin kamera perangkat.';
        _loading = false;
      });
    }
  }

  Future<void> _capture() async {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized || _takingPhoto) return;

    setState(() => _takingPhoto = true);
    try {
      final image = await camera.takePicture();
      final photoBytes = await image.readAsBytes();
      if (mounted) {
        Navigator.pop<SellerProductCameraResult>(
          context,
          SellerProductCameraResult(photoBytes: photoBytes),
        );
      }
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(() => _takingPhoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengambil foto: ${error.description ?? error.code}',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _takingPhoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto gagal diambil. Silakan coba lagi.')),
      );
    }
  }

  void _cancelCapture() => Navigator.pop(context);

  @override
  void dispose() {
    final camera = _camera;
    if (camera != null) unawaited(releaseCameraController(camera));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator(color: reloopGreen)
                  : _error != null
                  ? Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.no_photography_outlined,
                            color: Colors.white70,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: _openCamera,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    )
                  : camera != null && camera.value.isInitialized
                  ? CameraPreview(camera)
                  : const SizedBox.shrink(),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _cancelCapture,
                    icon: const Icon(Icons.close, color: Colors.white),
                    tooltip: 'Batal',
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 68,
                    height: 68,
                    child: Material(
                      color: _error == null && !_loading
                          ? Colors.white
                          : Colors.white38,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _error == null && !_loading && !_takingPhoto
                            ? _capture
                            : null,
                        child: Center(
                          child: _takingPhoto
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: reloopGreen,
                                  ),
                                )
                              : Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: reloopGreen,
                                      width: 3,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SellerProductCameraResult {
  const SellerProductCameraResult({required this.photoBytes});
  final Uint8List? photoBytes;
}
