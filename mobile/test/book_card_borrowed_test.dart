import "package:bookvault/models/book.dart";
import "package:bookvault/widgets/book_card.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("BookCard shows Dipinjam indicator when already borrowed", (
    tester,
  ) async {
    var borrowed = false;
    const book = Book(
      id: "b1",
      title: "Bumi",
      author: "Tere Liye",
      genre: "Fantasi",
      copiesTotal: 3,
      availableCopies: 2,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 180,
            child: BookCard(
              book: book,
              index: 0,
              isBorrowed: true,
              onBorrowTap: () => borrowed = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Dipinjam"), findsOneWidget);
    expect(find.text("Pinjam"), findsNothing);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    await tester.tap(find.text("Dipinjam"));
    expect(borrowed, isFalse);
  });
}
