import "package:bookvault/models/book.dart";
import "package:bookvault/widgets/admin_book_tile.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("AdminBookTile displays metadata, stock pill, and triggers actions", (
    tester,
  ) async {
    var copiesTapped = false;
    var editTapped = false;
    var deleteTapped = false;

    const book = Book(
      id: "b1",
      title: "Laskar Pelangi",
      author: "Andrea Hirata",
      genre: "Novel",
      copiesTotal: 3,
      availableCopies: 2,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: AdminBookTile(
              book: book,
              index: 0,
              onEditCopies: () => copiesTapped = true,
              onEdit: () => editTapped = true,
              onDelete: () => deleteTapped = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("01"), findsOneWidget);
    expect(find.text("NOVEL"), findsOneWidget);
    expect(find.text("Laskar Pelangi"), findsOneWidget);
    expect(find.text("2/3 tersedia"), findsOneWidget);
    expect(find.text("Pinjam"), findsNothing);

    await tester.tap(find.text("Ubah stok"));
    await tester.tap(find.text("Edit"));
    await tester.tap(find.byTooltip("Hapus buku"));
    expect(copiesTapped, isTrue);
    expect(editTapped, isTrue);
    expect(deleteTapped, isTrue);
  });

  testWidgets("AdminBookTile shows Habis state cleanly at 320px width", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const book = Book(
      id: "b2",
      title: "Bumi Manusia Dengan Judul Panjang Sekali",
      author: "Pramoedya Ananta Toer",
      genre: "Novel Sejarah",
      copiesTotal: 2,
      availableCopies: 0,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: AdminBookTile(
              book: book,
              onEditCopies: () {},
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Habis (0/2)"), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
