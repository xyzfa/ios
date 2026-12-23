import 'package:camera/camera.dart';

Future<CameraController> initializeCameraWithFallback(
  CameraDescription camera, {
  required List<ResolutionPreset> presets,
  bool enableAudio = false,
}) async {
  CameraException? lastError;

  for (final preset in presets) {
    final controller = CameraController(
      camera,
      preset,
      enableAudio: enableAudio,
    );
    try {
      await controller.initialize();
      return controller;
    } on CameraException catch (error) {
      lastError = error;
      await releaseCameraController(controller);

      // Changing resolution cannot fix a permission denial; let the page
      // show the permission-specific error without retrying every preset.
      if (error.code.startsWith('CameraAccess')) rethrow;
    } catch (error) {
      lastError = CameraException(
        'CameraInitializationFailed',
        error.toString(),
      );
      await releaseCameraController(controller);
    }
  }

  throw lastError ??
      CameraException(
        'CameraInitializationFailed',
        'Kamera tidak dapat dibuka dengan resolusi yang tersedia.',
      );
}

Future<void> releaseCameraController(CameraController? controller) async {
  if (controller == null) return;

  try {
    await controller.dispose();
  } catch (_) {
    // A failed initialization may already have released its platform stream.
  }
}
