import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/models/loan.dart";
import "package:bookvault/widgets/book_detail_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "support/fake_token_storage.dart";

const _book = Book(
  id: "b1",
  title: "Filosofi Teras",
  author: "Henry Manampiring",
  genre: "Pengembangan Diri",
  copiesTotal: 3,
  availableCopies: 2,
);

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("guest tapping book card opens detail sheet and prompts login on borrow", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BookVaultApp(
        tokenStorage: FakeTokenStorage(),
        booksFetcher: (_) async => [_book],
        genresFetcher: () async => ["Pengembangan Diri"],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Filosofi Teras"));
    await tester.pumpAndSettle();
    expect(find.byType(BookDetailSheet), findsOneWidget);

    await tester.ensureVisible(find.text("Pinjam buku ini"));
    await tester.tap(find.text("Pinjam buku ini"));
    await tester.pumpAndSettle();
    expect(find.byType(BookDetailSheet), findsNothing);
    expect(find.text("Masuk dulu untuk meminjam"), findsOneWidget);
  });

  testWidgets("member tapping book card can open borrow confirmation from detail sheet", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Book? borrowed;
    await tester.pumpWidget(
      BookVaultApp(
        tokenStorage: FakeTokenStorage(
          token: "tok",
          role: "STUDENT",
          name: "Adi",
        ),
        loansFetcher: () async => const [],
        booksFetcher: (_) async => [_book],
        pagedBooksFetcher: (q, p, l) async => const PagedBooks(
          books: [_book],
          page: 1,
          limit: 12,
          total: 1,
          totalPages: 1,
        ),
        genresFetcher: () async => ["Pengembangan Diri"],
        borrowBookOverride: (book) async => borrowed = book,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("Filosofi Teras"));
    await tester.pumpAndSettle();
    expect(find.byType(BookDetailSheet), findsOneWidget);

    await tester.ensureVisible(find.text("Pinjam buku ini"));
    await tester.tap(find.text("Pinjam buku ini"));
    await tester.pumpAndSettle();
    expect(find.text("Pinjam buku?"), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Pinjam").last);
    await tester.pumpAndSettle();
    expect(borrowed?.id, "b1");
  });

  testWidgets("borrowed book shows Dipinjam on card and jumps to Pinjaman tab", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    var bookFetches = 0;
    final activeLoan = Loan(
      id: "l1",
      bookId: "b1",
      userId: "u1",
      borrowedAt: now.subtract(const Duration(days: 1)),
      dueAt: now.add(const Duration(days: 6)),
      bookTitle: _book.title,
      bookAuthor: _book.author,
    );

    await tester.pumpWidget(
      BookVaultApp(
        tokenStorage: FakeTokenStorage(
          token: "tok",
          role: "STUDENT",
          name: "Adi",
        ),
        loansFetcher: () async => [activeLoan],
        booksFetcher: (_) async => [_book],
        pagedBooksFetcher: (q, p, l) async {
          bookFetches += 1;
          return const PagedBooks(
            books: [_book],
            page: 1,
            limit: 12,
            total: 1,
            totalPages: 1,
          );
        },
        genresFetcher: () async => ["Pengembangan Diri"],
        borrowBookOverride: (_) async {},
      ),
    );
    await tester.pumpAndSettle();

    // Visiting Pinjaman loads active loans.
    await tester.tap(find.text("Pinjaman"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Beranda"));
    await tester.pumpAndSettle();

    expect(find.text("Dipinjam"), findsOneWidget);
    await tester.tap(find.text("Filosofi Teras"));
    await tester.pumpAndSettle();
    expect(find.text("SEDANG DIPINJAM"), findsOneWidget);

    await tester.ensureVisible(find.text("Lihat di Pinjaman"));
    await tester.tap(find.text("Lihat di Pinjaman"));
    await tester.pumpAndSettle();
    expect(find.text("PINJAMAN"), findsOneWidget);

    // Pull-to-refresh on Beranda triggers a fresh catalog load.
    await tester.tap(find.text("Beranda"));
    await tester.pumpAndSettle();
    final beforeRefresh = bookFetches;
    await tester.fling(find.byType(ListView).first, const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(bookFetches, greaterThan(beforeRefresh));
  });
}
