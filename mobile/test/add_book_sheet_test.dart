import "package:bookvault/widgets/add_book_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("AddBookSheet validates required fields and submits valid book", (
    tester,
  ) async {
    Map<String, Object?>? captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddBookSheet(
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

    await tester.tap(find.widgetWithText(FilledButton, "Tambah buku"));
    await tester.pumpAndSettle();
    expect(find.text("Judul wajib diisi."), findsOneWidget);
    expect(captured, isNull);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), "Bumi Manusia");
    await tester.enterText(fields.at(1), "Pramoedya Ananta Toer");
    await tester.enterText(fields.at(2), "Novel Sejarah");
    await tester.enterText(fields.at(3), "2");
    await tester.tap(find.widgetWithText(FilledButton, "Tambah buku"));
    await tester.pumpAndSettle();

    expect(captured, {
      "title": "Bumi Manusia",
      "author": "Pramoedya Ananta Toer",
      "genre": "Novel Sejarah",
      "copiesTotal": 2,
    });
  });

  testWidgets("AddBookSheet surfaces backend error inline", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddBookSheet(
            onSubmit:
                ({
                  required title,
                  required author,
                  required genre,
                  required copiesTotal,
                }) async {
                  throw Exception("Judul buku sudah ada.");
                },
          ),
        ),
      ),
    );

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), "Laskar Pelangi");
    await tester.enterText(fields.at(1), "Andrea Hirata");
    await tester.enterText(fields.at(2), "Novel");
    await tester.enterText(fields.at(3), "1");
    await tester.tap(find.widgetWithText(FilledButton, "Tambah buku"));
    await tester.pumpAndSettle();

    expect(find.textContaining("Judul buku sudah ada."), findsOneWidget);
  });
}
