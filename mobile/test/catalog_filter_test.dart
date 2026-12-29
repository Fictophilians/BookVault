import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/models/book_filter.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "support/fake_token_storage.dart";

const _sampleBooks = [
  Book(
    id: "1",
    title: "Bumi Manusia",
    author: "Pramoedya Ananta Toer",
    genre: "Novel Sejarah",
    copiesTotal: 2,
    availableCopies: 0,
  ),
  Book(
    id: "2",
    title: "Laskar Pelangi",
    author: "Andrea Hirata",
    genre: "Novel",
    copiesTotal: 3,
    availableCopies: 2,
  ),
  Book(
    id: "3",
    title: "Doraemon",
    author: "Fujiko F. Fujio",
    genre: "Fantasi",
    copiesTotal: 2,
    availableCopies: 1,
  ),
];

List<Book> _filterBooks(String search, BookFilter filter) {
  final needle = search.trim().toLowerCase();
  final genre = filter.normalizedGenre?.toLowerCase();
  var list = _sampleBooks.where((book) {
    final matchesSearch =
        needle.isEmpty ||
        book.title.toLowerCase().contains(needle) ||
        book.author.toLowerCase().contains(needle);
    final matchesGenre = genre == null || book.genre.toLowerCase() == genre;
    final matchesAvail = !filter.availableOnly || book.isAvailable;
    return matchesSearch && matchesGenre && matchesAvail;
  }).toList();
  switch (filter.sort) {
    case BookSort.titleDesc:
      list.sort((a, b) => b.title.compareTo(a.title));
    case BookSort.availableDesc:
      list.sort(
        (a, b) =>
            b.availableCopies.compareTo(a.availableCopies) == 0
            ? a.title.compareTo(b.title)
            : b.availableCopies.compareTo(a.availableCopies),
      );
    case BookSort.newest:
    case BookSort.titleAsc:
      list.sort((a, b) => a.title.compareTo(b.title));
  }
  return list;
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("guest catalog filters by genre, availability, and resets empty state", (
    tester,
  ) async {
    await tester.pumpWidget(
      BookVaultApp(
        tokenStorage: FakeTokenStorage(),
        genresFetcher: () async => ["Fantasi", "Novel", "Novel Sejarah"],
        filteredBooksFetcher: (search, filter) async =>
            _filterBooks(search, filter),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    expect(find.text("Bumi Manusia"), findsOneWidget);
    expect(find.text("Laskar Pelangi"), findsOneWidget);
    expect(find.text("Doraemon"), findsOneWidget);

    await tester.tap(find.text("Novel Sejarah").first);
    await tester.pumpAndSettle();
    expect(find.text("Bumi Manusia"), findsOneWidget);
    expect(find.text("Laskar Pelangi"), findsNothing);
    expect(find.textContaining("Genre: Novel Sejarah"), findsOneWidget);

    // Combining Novel Sejarah (0 available) + Tersedia yields empty state.
    await tester.tap(find.text("Tersedia"));
    await tester.pumpAndSettle();
    expect(find.text("Tidak ada buku yang cocok"), findsOneWidget);
    expect(find.text("Hapus filter"), findsOneWidget);

    await tester.ensureVisible(find.text("Hapus filter"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Hapus filter"));
    await tester.pumpAndSettle();
    expect(find.text("Laskar Pelangi"), findsOneWidget);
    expect(find.text("Bumi Manusia"), findsOneWidget);
  });

  testWidgets("member filter change resets paging to page 1 and passes sort", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <({int page, BookFilter filter})>[];

    await tester.pumpWidget(
      BookVaultApp(
        tokenStorage: FakeTokenStorage(
          token: "tok",
          role: "STUDENT",
          name: "Adi",
        ),
        loansFetcher: () async => const [],
        genresFetcher: () async => ["Fantasi", "Novel"],
        filteredPagedBooksFetcher: (search, page, limit, filter) async {
          calls.add((page: page, filter: filter));
          final items = _filterBooks(search, filter);
          return PagedBooks(
            books: items,
            page: page,
            limit: limit,
            total: items.length,
            totalPages: 2,
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text("2").last);
    await tester.tap(find.text("2").last);
    await tester.pumpAndSettle();
    expect(calls.last.page, 2);

    await tester.ensureVisible(find.text("Filter"));
    await tester.tap(find.text("Filter"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text("Terbaru"));
    await tester.tap(find.text("Terbaru"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text("Terapkan"));
    await tester.tap(find.text("Terapkan"));
    await tester.pumpAndSettle();

    expect(calls.last.page, 1);
    expect(calls.last.filter.sort, BookSort.newest);
    expect(find.textContaining("Urutan: Terbaru"), findsOneWidget);
  });

  testWidgets("derives genres from loaded books when genresFetcher fails", (
    tester,
  ) async {
    await tester.pumpWidget(
      BookVaultApp(
        tokenStorage: FakeTokenStorage(),
        genresFetcher: () async => throw Exception("offline"),
        filteredBooksFetcher: (search, filter) async =>
            _filterBooks(search, filter),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    expect(find.text("Fantasi"), findsWidgets);
    expect(find.text("Novel"), findsWidgets);
  });
}
