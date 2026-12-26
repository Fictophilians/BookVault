import "package:bookvault/services/token_storage.dart";

/// In-memory TokenStorage for widget tests.
class FakeTokenStorage extends TokenStorage {
  FakeTokenStorage({this.token, this.role, this.name});

  String? token;
  String? role;
  String? name;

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
  Future<void> delete() async {
    token = null;
    role = null;
    name = null;
  }
}
