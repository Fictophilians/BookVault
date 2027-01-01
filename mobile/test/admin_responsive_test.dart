import "package:bookvault/models/admin_stats.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/models/loan.dart";
import "package:bookvault/pages/admin_page.dart";
import "package:bookvault/pages/profile_page.dart";
import "package:bookvault/theme.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final sampleBook = const Book(
    id: "b1",
    title: "Bumi Manusia Dengan Judul Panjang",
    author: "Pramoedya Ananta Toer",
    genre: "Novel Sejarah",
    copiesTotal: 3,
    availableCopies: 1,
  );

  final sampleLoan = Loan(
    id: "l1",
    bookId: "b1",
    userId: "u1",
    borrowedAt: DateTime(2027, 1, 1),
    dueAt: DateTime(2027, 1, 3),
    bookTitle: "Bumi Manusia Dengan Judul Panjang",
    borrowerName: "Adi Setio Nugroho",
    borrowerEmail: "adi.nugroho@example.com",
  );

  const sampleStats = AdminStats(
    totalBooks: 30,
    totalCopies: 64,
    availableCopies: 50,
    activeLoans: 14,
    overdueLoans: 3,
    totalFines: 12000,
  );

  for (final size in [
    const Size(320, 640),
    const Size(360, 800),
    const Size(800, 600),
  ]) {
    testWidgets(
      "AdminPage renders Books and Loans tabs without overflow at ${size.width.toInt()}x${size.height.toInt()}",
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildBookVaultTheme(),
            home: AdminPage(
              booksFetcher: (_) async => [sampleBook],
              createBook:
                  ({
                    required title,
                    required author,
                    required genre,
                    required copiesTotal,
                  }) async {},
              updateBookCopies: (_, _) async {},
              updateBook:
                  (
                    _, {
                    required title,
                    required author,
                    required genre,
                    required copiesTotal,
                  }) async {},
              deleteBook: (_) async {},
              loansFetcher: (_) async => [sampleLoan],
              onForceReturn: (_) async {},
              statsFetcher: () async => sampleStats,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text("Pinjaman"));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets("ProfileTab uses brass for ADMIN and teal for ANGGOTA/TAMU", (
    tester,
  ) async {
    Future<void> pumpProfile({required bool isLoggedIn, required bool isAdmin}) {
      return tester.pumpWidget(
        MaterialApp(
          theme: buildBookVaultTheme(),
          home: Scaffold(
            body: ProfileTab(
              isLoggedIn: isLoggedIn,
              userName: "Adi",
              userEmail: "adi@example.com",
              isAdmin: isAdmin,
              activeCount: 0,
              overdueCount: 0,
              returnedCount: 0,
              loansLoading: false,
              onOpenLoans: () {},
            ),
          ),
        ),
      );
    }

    await pumpProfile(isLoggedIn: true, isAdmin: true);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text("ADMIN")).style?.color,
      BookVaultColors.brassBright,
    );

    await pumpProfile(isLoggedIn: true, isAdmin: false);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text("ANGGOTA")).style?.color,
      BookVaultColors.primaryBright,
    );

    await pumpProfile(isLoggedIn: false, isAdmin: false);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text("TAMU").last).style?.color,
      BookVaultColors.primaryBright,
    );
  });
}
