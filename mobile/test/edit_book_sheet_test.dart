import "package:bookvault/models/book.dart";
import "package:bookvault/services/api_client.dart";
import "package:bookvault/widgets/edit_book_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const book = Book(
    id: "b1",
    title: "Laskar Pelangi",
    author: "Andrea Hirata",
    genre: "Novel",
    copiesTotal: 3,
    availableCopies: 2,
  );

  testWidgets("EditBookSheet prefills book fields, validates, and submits", (
    tester,
  ) async {
    Map<String, Object?>? captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditBookSheet(
            book: book,
            onSubmit:
                ({
                  required title,
                  required author,
                  required genre,
                  required copiesTotal,
                }) async {
                  captured = {
                    "title": title,
                    "author": author,
                    "genre": genre,
                    "copiesTotal": copiesTotal,
                  };
                },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), "   ");
    await tester.tap(find.text("Simpan perubahan"));
    await tester.pumpAndSettle();
    expect(find.text("Judul wajib diisi."), findsOneWidget);
    expect(captured, isNull);

    await tester.enterText(fields.at(0), "Laskar Pelangi Edisi Baru");
    await tester.enterText(fields.at(3), "5");
    await tester.tap(find.text("Simpan perubahan"));
    await tester.pumpAndSettle();

    expect(captured, {
      "title": "Laskar Pelangi Edisi Baru",
      "author": "Andrea Hirata",
      "genre": "Novel",
      "copiesTotal": 5,
    });
  });

  testWidgets("EditBookSheet shows 409 error inline", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditBookSheet(
            book: book,
            onSubmit:
                ({
                  required title,
                  required author,
                  required genre,
                  required copiesTotal,
                }) async {
                  throw ApiException("Judul buku sudah ada.", statusCode: 409);
                },
          ),
        ),
      ),
    );

    await tester.tap(find.text("Simpan perubahan"));
    await tester.pumpAndSettle();
    expect(find.text("Judul buku sudah ada."), findsOneWidget);
  });
}
