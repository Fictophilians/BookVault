import "dart:convert";

import "package:flutter_secure_storage/flutter_secure_storage.dart";

import "../models/book.dart";

/// Local per-account bookmark storage backed by `flutter_secure_storage`.
/// Uses a scoped key (`guest` or `userId`) so saved books never leak across
/// accounts and require zero backend/database changes.
class BookmarkStorage {
  BookmarkStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _prefix = "bookvault_bookmarks_";

  final FlutterSecureStorage _storage;

  String _keyFor(String ownerKey) {
    final trimmed = ownerKey.trim();
    return "$_prefix${trimmed.isEmpty ? "guest" : trimmed}";
  }

  Future<List<Book>> readAll(String ownerKey) async {
    try {
      final raw = await _storage.read(key: _keyFor(ownerKey));
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((item) => Book.fromJson(Map<String, dynamic>.from(item)))
          .where((book) => book.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> writeAll(String ownerKey, List<Book> books) async {
    final encoded = jsonEncode([
      for (final book in books)
        {
          "id": book.id,
          "title": book.title,
          "author": book.author,
          "genre": book.genre,
          "copiesTotal": book.copiesTotal,
          "availableCopies": book.availableCopies,
        },
    ]);
    await _storage.write(key: _keyFor(ownerKey), value: encoded);
  }

  /// Toggles [book] in [ownerKey]'s saved list and returns the updated list.
  Future<List<Book>> toggle(String ownerKey, Book book) async {
    final current = List<Book>.from(await readAll(ownerKey));
    final idx = current.indexWhere((item) => item.id == book.id);
    if (idx >= 0) {
      current.removeAt(idx);
    } else {
      current.insert(0, book);
    }
    await writeAll(ownerKey, current);
    return current;
  }

  Future<void> clear(String ownerKey) =>
      _storage.delete(key: _keyFor(ownerKey));
}
