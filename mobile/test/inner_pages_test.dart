import "package:bookvault/models/book.dart";
import "package:bookvault/models/loan.dart";
import "package:bookvault/pages/admin_page.dart";
import "package:bookvault/pages/my_loans_page.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

const _book = Book(
  id: "b1",
  title: "Laskar Pelangi",
  author: "Andrea Hirata",
  genre: "Novel",
  copiesTotal: 3,
  availableCopies: 2,
);

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("loans and admin pages use new headers and fit narrow screens", (
    tester,
  ) async {
    final now = DateTime.now();
    final active = Loan(
      id: "l1",
      bookId: "b1",
      userId: "u1",
      borrowedAt: now.subtract(const Duration(days: 9)),
      dueAt: now.subtract(const Duration(days: 2)),
      bookTitle: "Laskar Pelangi",
      bookAuthor: "Andrea Hirata",
      borrowerName: "Siswa Satu",
      borrowerEmail: "siswa@example.com",
    );
    final returned = Loan(
      id: "l2",
      bookId: "b2",
      userId: "u1",
      borrowedAt: now.subtract(const Duration(days: 20)),
      dueAt: now.subtract(const Duration(days: 13)),
      returnedAt: now.subtract(const Duration(days: 11)),
      bookTitle: "Bumi Manusia",
      bookAuthor: "Pramoedya Ananta Toer",
      fineAmount: 2000,
    );

    for (final size in const [
      Size(320, 568),
      Size(360, 640),
      Size(768, 1024),
      Size(1024, 768),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        MaterialApp(
          home: MyLoansPage(
            fetcher: () async => [active, returned],
            onReturn: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("PINJAMAN SAYA"), findsOneWidget);
      expect(find.text("PERLU PERHATIAN"), findsOneWidget);
      expect(find.text("RIWAYAT"), findsOneWidget);
      expect(find.textContaining("Telat"), findsOneWidget);
      expect(find.textContaining("Denda"), findsWidgets);
      expect(tester.takeException(), isNull, reason: "loans at $size");

      await tester.pumpWidget(
        MaterialApp(
          home: AdminPage(
            booksFetcher: (_) async => [_book],
            createBook:
                ({
                  required title,
                  required author,
                  required genre,
                  required copiesTotal,
                }) async {},
            loansFetcher: (_) async => [active, returned],
            onForceReturn: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("PANEL ADMIN"), findsOneWidget);
      expect(find.text("Tambah Buku"), findsOneWidget);
      expect(tester.takeException(), isNull, reason: "admin books at $size");

      await tester.tap(find.text("Pinjaman"));
      await tester.pumpAndSettle();
      expect(find.text("Kembalikan paksa"), findsOneWidget);
      expect(find.textContaining("Denda"), findsOneWidget);
      expect(tester.takeException(), isNull, reason: "admin loans at $size");
    }
    tester.view.reset();
  });

  testWidgets("admin header back button pops to the previous route", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AdminPage(
                      booksFetcher: (_) async => [_book],
                      createBook:
                          ({
                            required title,
                            required author,
                            required genre,
                            required copiesTotal,
                          }) async {},
                      loansFetcher: (_) async => const [],
                      onForceReturn: (_) async {},
                    ),
                  ),
                ),
                child: const Text("Open admin"),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text("Open admin"));
    await tester.pumpAndSettle();
    expect(find.text("PANEL ADMIN"), findsOneWidget);

    await tester.tap(find.byTooltip("Kembali"));
    await tester.pumpAndSettle();
    expect(find.text("Open admin"), findsOneWidget);
    expect(find.text("PANEL ADMIN"), findsNothing);
  });
}
