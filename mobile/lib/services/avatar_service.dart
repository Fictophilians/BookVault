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
}
