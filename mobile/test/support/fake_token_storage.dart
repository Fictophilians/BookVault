import "package:bookvault/models/book.dart";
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

/// Paged fetcher stub for logged-in catalog tests: wraps a fixed book list
/// with paging metadata (or an empty page when no books are given).
Future<PagedBooks> Function(String, int, int) fakePagedFetcher(
  List<Book> books,
) {
  return (search, page, limit) async {
    final needle = search.trim().toLowerCase();
    final filtered = needle.isEmpty
        ? books
        : books
              .where(
                (b) =>
                    b.title.toLowerCase().contains(needle) ||
                    b.author.toLowerCase().contains(needle),
              )
              .toList();
    final start = (page - 1) * limit;
    return PagedBooks(
      books: filtered.skip(start).take(limit).toList(),
      page: page,
      limit: limit,
      total: filtered.length,
      totalPages: filtered.isEmpty ? 1 : (filtered.length / limit).ceil(),
    );
  };
}
