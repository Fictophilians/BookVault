import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/services/bookmark_storage.dart";
import "package:bookvault/widgets/saved_books_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "support/fake_token_storage.dart";

class _FakeBookmarkStorage extends BookmarkStorage {
  final Map<String, List<Book>> _store = {};

  @override
  Future<List<Book>> readAll(String ownerKey) async =>
      List<Book>.from(_store[ownerKey] ?? const []);

  @override
  Future<List<Book>> toggle(String ownerKey, Book book) async {
    final current = List<Book>.from(_store[ownerKey] ?? const []);
    final idx = current.indexWhere((item) => item.id == book.id);
    if (idx >= 0) {
      current.removeAt(idx);
    } else {
      current.insert(0, book);
    }
    _store[ownerKey] = current;
    return current;
  }

  @override
  Future<void> clear(String ownerKey) async => _store.remove(ownerKey);
}

const _book = Book(
  id: "b1",
  title: "Negeri 5 Menara",
  author: "A. Fuadi",
  genre: "Novel",
  copiesTotal: 2,
  availableCopies: 1,
);

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("bookmark toggles on card, shows count in Akun, and removes via sheet", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final bookmarks = _FakeBookmarkStorage();
    await tester.pumpWidget(
      BookVaultApp(
        tokenStorage: FakeTokenStorage(),
        bookmarkStorage: bookmarks,
        booksFetcher: (_) async => const [_book],
        genresFetcher: () async => const ["Novel"],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip("Simpan buku"));
    await tester.pumpAndSettle();
    expect(find.text("Buku disimpan."), findsOneWidget);
    expect(find.byTooltip("Hapus simpanan"), findsOneWidget);

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.text("1 buku tersimpan"), findsOneWidget);

    await tester.tap(find.text("Disimpan"));
    await tester.pumpAndSettle();
    expect(find.byType(SavedBooksSheet), findsOneWidget);
    expect(find.text("Negeri 5 Menara"), findsOneWidget);

    await tester.tap(find.byTooltip("Hapus simpanan"));
    await tester.pumpAndSettle();
    expect(find.text("Dihapus dari daftar simpan."), findsOneWidget);
    expect(find.text("Simpan buku untuk dibaca nanti"), findsOneWidget);
  });
}
