import "package:bookvault/models/book.dart";
import "package:bookvault/models/loan.dart";
import "package:bookvault/pages/my_loans_page.dart";
import "package:bookvault/theme.dart";
import "package:bookvault/widgets/book_card.dart";
import "package:bookvault/widgets/catalog_skeleton_card.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const book = Book(
    id: "b1",
    title: "Bumi Manusia Dengan Judul Panjang Sekali",
    author: "Pramoedya Ananta Toer",
    genre: "Novel Sejarah",
    copiesTotal: 3,
    availableCopies: 1,
  );

  for (final size in const [
    Size(320, 640),
    Size(360, 800),
    Size(800, 600),
  ]) {
    testWidgets(
      "BookCard with bookmark and borrowed badge fits ${size.width.toInt()}x${size.height.toInt()}",
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final cols = size.width >= 352 ? 2 : 1;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildBookVaultTheme(),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: GridView.count(
                  crossAxisCount: cols,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.45,
                  children: [
                    BookCard(
                      book: book,
                      index: 0,
                      fillHeight: true,
                      isBorrowed: true,
                      isBookmarked: true,
                      onBookmarkTap: () {},
                      onBorrowTap: () {},
                    ),
                    const CatalogSkeletonCard(),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      "MyLoansTab with search and filter chips fits ${size.width.toInt()}x${size.height.toInt()}",
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final now = DateTime(2027, 1, 10, 12);
        final loan = Loan(
          id: "l1",
          bookId: "b1",
          userId: "u1",
          borrowedAt: now.subtract(const Duration(days: 10)),
          dueAt: now.subtract(const Duration(days: 3)),
          bookTitle: book.title,
          bookAuthor: book.author,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: buildBookVaultTheme(),
            home: Scaffold(
              body: MyLoansTab(
                loans: [loan],
                isLoading: false,
                hasError: false,
                onRetry: () {},
                onRefresh: () async {},
                onReturnLoan: (_) async {},
                onRenewLoan: (_) async {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
