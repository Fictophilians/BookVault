import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/widgets/state_panel.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "support/fake_token_storage.dart";

Book _book(int i) => Book(
  id: "$i",
  title: "Buku $i",
  author: "Penulis $i",
  genre: "Novel",
  copiesTotal: 2,
  availableCopies: 1,
);

final _allBooks = [for (var i = 1; i <= 30; i++) _book(i)];

Future<PagedBooks> _fakePaged(String search, int page, int limit) async {
  final needle = search.trim().toLowerCase();
  final filtered = needle.isEmpty
      ? _allBooks
      : _allBooks.where((b) => b.title.toLowerCase().contains(needle)).toList();
  final start = (page - 1) * limit;
  return PagedBooks(
    books: filtered.skip(start).take(limit).toList(),
    page: page,
    limit: limit,
    total: filtered.length,
    totalPages: (filtered.length / limit).ceil(),
  );
}

Future<List<Book>> _fakeFetch(String search) async {
  final needle = search.trim().toLowerCase();
  if (needle.isEmpty) return _allBooks;
  return _allBooks
      .where((b) => b.title.toLowerCase().contains(needle))
      .toList();
}

Future<PagedBooks> _failingPaged(String search, int page, int limit) async {
  throw Exception("network down");
}

Future<List<Book>> _failingFetch(String search) async {
  throw Exception("network down");
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("guest catalog shows the full list without paging controls", (
    tester,
  ) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: _fakeFetch,
        pagedBooksFetcher: _fakePaged,
        tokenStorage: FakeTokenStorage(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    expect(find.text("30 judul"), findsOneWidget);
    expect(find.byTooltip("Berikutnya"), findsNothing);
    expect(find.byTooltip("Sebelumnya"), findsNothing);
    expect(find.text("1"), findsNothing);
  });

  testWidgets("member catalog pages with numbered controls and symbol arrows", (
    tester,
  ) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: _fakeFetch,
        pagedBooksFetcher: _fakePaged,
        tokenStorage: FakeTokenStorage(
          token: "t",
          role: "STUDENT",
          name: "Adi",
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Halaman 1 dari 3 · 30 judul"), findsOneWidget);
    expect(find.text("Buku 1"), findsOneWidget);
    expect(find.byKey(const ValueKey("page-1")), findsOneWidget);
    expect(find.byKey(const ValueKey("page-2")), findsOneWidget);
    expect(find.byKey(const ValueKey("page-3")), findsOneWidget);
    expect(find.byTooltip("Berikutnya"), findsOneWidget);
    expect(find.byTooltip("Sebelumnya"), findsOneWidget);

    // The pager is pinned at the bottom of the Beranda tab: it stays
    // visible without scrolling the catalog, just above the bottom nav.
    final pagerCenter = tester.getCenter(find.byKey(const ValueKey("page-2")));
    final viewport = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(pagerCenter.dy, greaterThan(viewport.height - 220));
    expect(find.text("Beranda"), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey("page-2")));
    await tester.pumpAndSettle();

    expect(find.text("Halaman 2 dari 3 · 30 judul"), findsOneWidget);
    expect(find.text("Buku 13"), findsOneWidget);
    expect(find.text("13"), findsOneWidget);

    await tester.tap(find.byTooltip("Berikutnya"));
    await tester.pumpAndSettle();

    expect(find.text("Halaman 3 dari 3 · 30 judul"), findsOneWidget);
    expect(find.text("Buku 25"), findsOneWidget);

    await tester.tap(find.byTooltip("Sebelumnya"));
    await tester.pumpAndSettle();

    expect(find.text("Halaman 2 dari 3 · 30 judul"), findsOneWidget);
    expect(find.byKey(const ValueKey("page-2")), findsOneWidget);
  });

  testWidgets("member search resets paging to page 1", (tester) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: _fakeFetch,
        pagedBooksFetcher: _fakePaged,
        tokenStorage: FakeTokenStorage(
          token: "t",
          role: "STUDENT",
          name: "Adi",
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey("page-3")));
    await tester.pumpAndSettle();
    expect(find.textContaining("Halaman 3 dari 3"), findsOneWidget);

    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: _fakeFetch,
        pagedBooksFetcher: _fakePaged,
        tokenStorage: FakeTokenStorage(
          token: "t",
          role: "STUDENT",
          name: "Adi",
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), "Buku 3");
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.textContaining("Halaman 1 dari"), findsOneWidget);
    expect(find.text("Buku 3"), findsWidgets);
  });

  testWidgets("guest error state still shows when fetching fails", (
    tester,
  ) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: _failingFetch,
        pagedBooksFetcher: _failingPaged,
        tokenStorage: FakeTokenStorage(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    expect(find.byType(StatePanel), findsOneWidget);
    expect(find.text("Katalog tidak bisa dimuat"), findsOneWidget);
  });

  testWidgets("member error state still shows when paging fetch fails", (
    tester,
  ) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: _failingFetch,
        pagedBooksFetcher: _failingPaged,
        tokenStorage: FakeTokenStorage(
          token: "t",
          role: "STUDENT",
          name: "Adi",
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StatePanel), findsOneWidget);
    expect(find.text("Katalog tidak bisa dimuat"), findsOneWidget);
  });
}
