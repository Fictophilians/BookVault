import "package:bookvault/models/book.dart";
import "package:bookvault/theme.dart";
import "package:bookvault/widgets/book_detail_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("BookDetailSheet shows full metadata, stock counts, and borrows", (
    tester,
  ) async {
    var borrowed = 0;
    const book = Book(
      id: "b1",
      title: "Petualangan Sherlock Holmes Edisi Lengkap Kolektor",
      author: "Sir Arthur Conan Doyle",
      genre: "Misteri",
      copiesTotal: 4,
      availableCopies: 3,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: Scaffold(
          body: BookDetailSheet(book: book, onBorrowTap: () => borrowed++),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(book.title), findsOneWidget);
    expect(find.text(book.author), findsOneWidget);
    expect(find.text("MISTERI"), findsOneWidget);
    expect(find.text("3"), findsOneWidget);
    expect(find.text("1"), findsOneWidget);
    expect(find.text("4"), findsOneWidget);

    await tester.ensureVisible(find.text("Pinjam buku ini"));
    await tester.tap(find.text("Pinjam buku ini"));
    expect(borrowed, 1);
  });

  testWidgets("BookDetailSheet disables borrow when out of stock and fits 320px", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var borrowed = 0;
    const book = Book(
      id: "b2",
      title: "Judul Buku Sangat Panjang Sekali Untuk Menguji Wrapping Di Layar Sempit",
      author: "Penulis Dengan Nama Lengkap Panjang",
      genre: "Pengembangan Diri",
      copiesTotal: 2,
      availableCopies: 0,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: Scaffold(
          body: BookDetailSheet(book: book, onBorrowTap: () => borrowed++),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Stok sedang habis"), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, "Stok sedang habis"),
    );
    expect(button.onPressed, isNull);
    expect(borrowed, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets("BookDetailSheet shows borrowed shortcut and copies book info", (
    tester,
  ) async {
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == "Clipboard.setData") {
          copiedText = (call.arguments as Map)["text"]?.toString();
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    var openedLoans = false;
    const book = Book(
      id: "b3",
      title: "Bumi",
      author: "Tere Liye",
      genre: "Fantasi",
      copiesTotal: 3,
      availableCopies: 2,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: Scaffold(
          body: BookDetailSheet(
            book: book,
            isBorrowed: true,
            onOpenLoans: () => openedLoans = true,
            onBorrowTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("SEDANG DIPINJAM"), findsOneWidget);
    expect(find.text("Pinjam buku ini"), findsNothing);
    await tester.ensureVisible(find.text("Lihat di Pinjaman"));
    await tester.tap(find.text("Lihat di Pinjaman"));
    expect(openedLoans, isTrue);

    await tester.ensureVisible(find.text("Salin info"));
    await tester.tap(find.text("Salin info"));
    await tester.pumpAndSettle();
    expect(copiedText, "Bumi — Tere Liye (Fantasi)");
    expect(find.text("Info buku disalin."), findsOneWidget);
  });

  testWidgets("BookDetailSheet toggles bookmark button label", (tester) async {
    var toggled = 0;
    const book = Book(
      id: "b4",
      title: "Hujan",
      author: "Tere Liye",
      genre: "Novel",
      copiesTotal: 2,
      availableCopies: 1,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: Scaffold(
          body: BookDetailSheet(
            book: book,
            isBookmarked: false,
            onBookmarkTap: () => toggled += 1,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text("Simpan"));
    await tester.tap(find.text("Simpan"));
    expect(toggled, 1);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: Scaffold(
          body: BookDetailSheet(
            book: book,
            isBookmarked: true,
            onBookmarkTap: () => toggled += 1,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Tersimpan"), findsOneWidget);
  });
}
