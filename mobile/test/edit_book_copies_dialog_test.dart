import "package:bookvault/models/book.dart";
import "package:bookvault/services/api_client.dart";
import "package:bookvault/theme.dart";
import "package:bookvault/widgets/edit_book_copies_dialog.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

const _book = Book(
  id: "b1",
  title: "Bumi Manusia",
  author: "Pramoedya Ananta Toer",
  genre: "Novel Sejarah",
  copiesTotal: 3,
  availableCopies: 1,
);

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("EditBookCopiesDialog steps copies up/down and saves", (
    tester,
  ) async {
    int? saved;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: Scaffold(
          body: EditBookCopiesDialog(
            book: _book,
            onSave: (copies) async => saved = copies,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("1 tersedia · 2 sedang dipinjam"), findsOneWidget);

    await tester.tap(find.byTooltip("Tambah salinan"));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip("Tambah salinan"));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip("Kurangi salinan"));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Simpan"));
    await tester.pumpAndSettle();
    expect(saved, 4);
  });

  testWidgets("EditBookCopiesDialog keeps open and shows inline 409 error", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: Scaffold(
          body: EditBookCopiesDialog(
            book: _book,
            onSave: (_) async => throw ApiException(
              "Jumlah salinan tidak boleh kurang dari 2 pinjaman aktif.",
              statusCode: 409,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), "1");
    await tester.tap(find.text("Simpan"));
    await tester.pumpAndSettle();

    expect(
      find.text("Jumlah salinan tidak boleh kurang dari 2 pinjaman aktif."),
      findsOneWidget,
    );
    expect(find.text("Ubah stok buku"), findsOneWidget);
  });
}
