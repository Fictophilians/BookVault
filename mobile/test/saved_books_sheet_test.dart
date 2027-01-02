import "package:bookvault/models/book.dart";
import "package:bookvault/widgets/saved_books_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("SavedBooksSheet renders empty state when list is empty", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SavedBooksSheet(books: const [], onRemove: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Belum ada buku disimpan"), findsOneWidget);
  });

  testWidgets("SavedBooksSheet lists saved books, opens detail, and removes", (
    tester,
  ) async {
    Book? opened;
    Book? removed;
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
          body: SavedBooksSheet(
            books: const [book],
            onOpenBook: (item) => opened = item,
            onRemove: (item) => removed = item,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Bumi"), findsOneWidget);
    expect(find.text("1 judul"), findsOneWidget);

    await tester.tap(find.text("Bumi"));
    expect(opened?.id, "b1");

    await tester.tap(find.byTooltip("Hapus simpanan"));
    expect(removed?.id, "b1");
  });
}
