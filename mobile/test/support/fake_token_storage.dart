import "package:bookvault/services/token_storage.dart";

/// In-memory TokenStorage for widget tests.
class FakeTokenStorage extends TokenStorage {
  FakeTokenStorage({
    this.token,
    this.role,
    this.name,
    this.email,
    this.avatarPath,
    this.avatarOwnerId,
  });

  String? token;
  String? role;
  String? name;
  String? email;
  String? avatarPath;
  String? avatarOwnerId;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<String?> readRole() async => role;

  @override
  Future<void> writeRole(String value) async => role = value;

  @override
  Future<String?> readName() async => name;

  @override
  Future<void> writeName(String value) async => name = value;

  @override
  Future<String?> readEmail() async => email;

  @override
  Future<void> writeEmail(String value) async => email = value;

  @override
  Future<String?> readAvatarPath() async => avatarPath;

  @override
  Future<void> writeAvatarPath(String value) async => avatarPath = value;

  @override
  Future<void> deleteAvatarPath() async => avatarPath = null;

  @override
  Future<String?> readAvatarOwnerId() async => avatarOwnerId;

  @override
  Future<void> writeAvatarOwnerId(String userId) async =>
      avatarOwnerId = userId;

  @override
  Future<void> deleteAvatarOwnerId() async => avatarOwnerId = null;

  @override
  Future<void> delete() async {
    token = null;
    role = null;
    name = null;
    email = null;
    avatarPath = null;
    avatarOwnerId = null;
  }
}
