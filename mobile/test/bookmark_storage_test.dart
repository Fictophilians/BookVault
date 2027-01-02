import "package:bookvault/models/book.dart";
import "package:bookvault/services/bookmark_storage.dart";
import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";

class _InMemorySecureStorage extends FlutterSecureStorage {
  _InMemorySecureStorage();

  final Map<String, String> _data = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _data[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _data.remove(key);
}

void main() {
  const b1 = Book(
    id: "b1",
    title: "Bumi",
    author: "Tere Liye",
    genre: "Fantasi",
    copiesTotal: 3,
    availableCopies: 2,
  );
  const b2 = Book(
    id: "b2",
    title: "Pulang",
    author: "Leila S. Chudori",
    genre: "Novel Sejarah",
    copiesTotal: 2,
    availableCopies: 1,
  );

  test("toggles, persists, and isolates bookmarks per ownerKey", () async {
    final backing = _InMemorySecureStorage();
    final storage = BookmarkStorage(backing);

    expect(await storage.readAll("user-1"), isEmpty);
    await storage.toggle("user-1", b1);
    await storage.toggle("user-1", b2);

    final user1 = await storage.readAll("user-1");
    expect(user1.map((b) => b.id).toList(), ["b2", "b1"]);
    expect(await storage.readAll("guest"), isEmpty);

    await storage.toggle("user-1", b1);
    expect((await storage.readAll("user-1")).map((b) => b.id).toList(), ["b2"]);

    await storage.clear("user-1");
    expect(await storage.readAll("user-1"), isEmpty);
  });

  test("fails soft on corrupt JSON", () async {
    final backing = _InMemorySecureStorage();
    await backing.write(key: "bookvault_bookmarks_guest", value: "{bad json");
    final storage = BookmarkStorage(backing);
    expect(await storage.readAll("guest"), isEmpty);
  });
}
