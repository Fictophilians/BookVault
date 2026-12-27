import "dart:convert";
import "dart:io";

import "package:image_picker/image_picker.dart";
import "package:path_provider/path_provider.dart";

enum AvatarSource { gallery, camera }

/// Profile photo storage: picks or restores a JPEG/PNG image into the app
/// documents directory with a unique filename per write (so Flutter's
/// `FileImage` cache never serves a stale bitmap) and encodes it as a base64
/// data URL for backend sync (`PUT/DELETE /api/auth/avatar`).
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
  LocalAvatarService([
    ImagePicker? picker,
    Future<Directory> Function()? directoryProvider,
  ]) : _picker = picker ?? ImagePicker(),
       _directoryProvider =
           directoryProvider ?? getApplicationDocumentsDirectory;

  final ImagePicker _picker;
  final Future<Directory> Function() _directoryProvider;

  static const _filePrefix = "profile_avatar_";
  static const maxAvatarBytes = 300 * 1024;
  static const maxAvatarDataUrlLength = 410000;

  @override
  Future<String?> pickAndSave(AvatarSource source) async {
    final picked = await _picker.pickImage(
      source: source == AvatarSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked == null) return null;
    final bytes = await File(picked.path).readAsBytes();
    final ext = _mimeForBytes(bytes) == "png" ? "png" : "jpg";
    return _writeUnique(bytes, ext);
  }

  Future<String> _writeUnique(List<int> bytes, String ext) async {
    final documents = await _directoryProvider();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final fileName = "$_filePrefix$stamp.$ext";
    final destination = File(
      "${documents.path}${Platform.pathSeparator}$fileName",
    );
    await destination.writeAsBytes(bytes, flush: true);
    await _pruneOldAvatars(documents, keepFileName: fileName);
    return destination.path;
  }

  Future<void> _pruneOldAvatars(
    Directory documents, {
    required String keepFileName,
  }) async {
    try {
      await for (final entity in documents.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        final isOldAvatar =
            name == "profile_avatar.jpg" || name.startsWith(_filePrefix);
        if (isOldAvatar && name != keepFileName) {
          await entity.delete();
        }
      }
    } catch (_) {
      // Best effort cleanup only.
    }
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
    late final List<int> bytes;
    try {
      bytes = base64Decode(match.group(2)!);
    } on FormatException {
      return null;
    }
    final detectedMime = _mimeForBytes(bytes);
    if (detectedMime == null || detectedMime != match.group(1)) return null;
    return _writeUnique(bytes, detectedMime == "png" ? "png" : "jpg");
  }

  String? _mimeForBytes(List<int> bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return "jpeg";
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a) {
      return "png";
    }
    return null;
  }
}
