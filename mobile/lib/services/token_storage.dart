import "package:flutter_secure_storage/flutter_secure_storage.dart";

class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = "bookvault_token";
  static const _roleKey = "bookvault_role";
  static const _nameKey = "bookvault_name";
  static const _emailKey = "bookvault_email";
  static const _avatarPathKey = "bookvault_avatar_path";
  static const _avatarOwnerIdKey = "bookvault_avatar_owner_id";

  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _key);

  Future<void> write(String token) => _storage.write(key: _key, value: token);

  Future<String?> readRole() => _storage.read(key: _roleKey);

  Future<void> writeRole(String role) =>
      _storage.write(key: _roleKey, value: role);

  Future<String?> readName() => _storage.read(key: _nameKey);

  Future<void> writeName(String name) =>
      _storage.write(key: _nameKey, value: name);

  Future<String?> readEmail() => _storage.read(key: _emailKey);

  Future<void> writeEmail(String email) =>
      _storage.write(key: _emailKey, value: email);

  Future<String?> readAvatarPath() => _storage.read(key: _avatarPathKey);

  Future<void> writeAvatarPath(String path) =>
      _storage.write(key: _avatarPathKey, value: path);

  Future<void> deleteAvatarPath() => _storage.delete(key: _avatarPathKey);

  Future<String?> readAvatarOwnerId() => _storage.read(key: _avatarOwnerIdKey);

  Future<void> writeAvatarOwnerId(String userId) =>
      _storage.write(key: _avatarOwnerIdKey, value: userId);

  Future<void> deleteAvatarOwnerId() => _storage.delete(key: _avatarOwnerIdKey);

  Future<void> delete() async {
    await _storage.delete(key: _key);
    await _storage.delete(key: _roleKey);
    await _storage.delete(key: _nameKey);
    await _storage.delete(key: _emailKey);
    await _storage.delete(key: _avatarPathKey);
    await _storage.delete(key: _avatarOwnerIdKey);
  }
}
