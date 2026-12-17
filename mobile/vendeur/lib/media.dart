import 'package:image_picker/image_picker.dart' hide PickedFile;

import 'models.dart';

/// Photos et vidéo prises avec le téléphone. Les photos sont réduites dans le téléphone
/// (réseau cher) ; le serveur les réduit encore.
abstract class MediaPicker {
  Future<PickedFile?> photo({bool camera = true});

  /// Selfie vidéo : caméra avant, quelques secondes.
  Future<PickedFile?> selfieVideo({bool camera = true});
}

class DeviceMediaPicker implements MediaPicker {
  final _picker = ImagePicker();

  @override
  Future<PickedFile?> photo({bool camera = true}) async {
    final x = await _picker.pickImage(source: camera ? ImageSource.camera : ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
    return x == null ? null : _read(x, 'image/jpeg');
  }

  @override
  Future<PickedFile?> selfieVideo({bool camera = true}) async {
    final x = await _picker.pickVideo(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: CameraDevice.front,
      maxDuration: const Duration(seconds: 5),
    );
    return x == null ? null : _read(x, 'video/mp4');
  }

  Future<PickedFile> _read(XFile x, String fallbackMime) async {
    final name = x.name.isEmpty ? (fallbackMime.startsWith('video') ? 'selfie.mp4' : 'photo.jpg') : x.name;
    return PickedFile(name, await x.readAsBytes(), x.mimeType ?? fallbackMime);
  }
}

/// Démo et tests : un petit fichier fabriqué, sans caméra.
class FakeMediaPicker implements MediaPicker {
  @override
  Future<PickedFile?> photo({bool camera = true}) async => const PickedFile('photo.jpg', [0xFF, 0xD8, 0xFF, 0xD9], 'image/jpeg');

  @override
  Future<PickedFile?> selfieVideo({bool camera = true}) async => const PickedFile('selfie.mp4', [0, 0, 0, 0x18], 'video/mp4');
}
