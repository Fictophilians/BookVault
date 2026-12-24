import "package:flutter_secure_storage/flutter_secure_storage.dart";

class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = "bookvault_token";
  static const _roleKey = "bookvault_role";

  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _key);

  Future<void> write(String token) => _storage.write(key: _key, value: token);

  Future<String?> readRole() => _storage.read(key: _roleKey);

  Future<void> writeRole(String role) => _storage.write(key: _roleKey, value: role);

  Future<void> delete() async {
    await _storage.delete(key: _key);
    await _storage.delete(key: _roleKey);
  }
}
