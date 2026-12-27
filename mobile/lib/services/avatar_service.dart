import "dart:convert";
import "dart:io";

import "package:image_picker/image_picker.dart";
import "package:path_provider/path_provider.dart";

enum AvatarSource { gallery, camera }

/// Local-first profile photo storage: the backend has no avatar column or
/// upload endpoint yet, so the picked image lives in the app documents
/// directory and only its path is kept in secure storage.
abstract class AvatarService {
  /// Picks an image, copies it into app storage, and returns the saved path.
  /// Returns null when the user cancels the picker.
  Future<String?> pickAndSave(AvatarSource source);

  Future<void> deleteAvatar(String path);

  /// Encodes a saved photo file as a base64 data URL for backend sync.
  /// Returns null when the file is missing or is not JPEG/PNG.
  Future<String?> readAsDataUrl(String path);

  /// Decodes a synced data URL back into local storage and returns its path.
  /// Returns null when the payload is not a JPEG/PNG data URL.
  Future<String?> saveDataUrl(String dataUrl);
}

class LocalAvatarService implements AvatarService {
  LocalAvatarService([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const _fileName = "profile_avatar.jpg";

  @override
  Future<String?> pickAndSave(AvatarSource source) async {
    final picked = await _picker.pickImage(
      source: source == AvatarSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null) return null;
    final documents = await getApplicationDocumentsDirectory();
    final destination = File("${documents.path}/$_fileName");
    await File(picked.path).copy(destination.path);
    return destination.path;
  }

  @override
  Future<void> deleteAvatar(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<String?> readAsDataUrl(String path) async {
    final file = File(path);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    final mime = _mimeForBytes(bytes);
    if (mime == null) return null;
    return "data:image/$mime;base64,${base64Encode(bytes)}";
  }

  @override
  Future<String?> saveDataUrl(String dataUrl) async {
    final match = RegExp(
      r"^data:image/(jpeg|png);base64,([A-Za-z0-9+/=]+)$",
    ).firstMatch(dataUrl);
    if (match == null) return null;
    final bytes = base64Decode(match.group(2)!);
    if (_mimeForBytes(bytes) == null) return null;
    final documents = await getApplicationDocumentsDirectory();
    final destination = File("${documents.path}/$_fileName");
    await destination.writeAsBytes(bytes, flush: true);
    return destination.path;
  }

  String? _mimeForBytes(List<int> bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return "jpeg";
    }
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47) {
      return "png";
    }
    return null;
  }
}
