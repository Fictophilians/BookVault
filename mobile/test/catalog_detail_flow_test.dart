import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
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
}
