import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/models/loan.dart";
import "package:bookvault/pages/profile_page.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "support/fake_token_storage.dart";

const _book = Book(
  id: "book-1",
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

  test("maskEmail masks the local part but keeps the domain", () {
    expect(maskEmail("adi.setio.pribadi@example.com"), "ad***@example.com");
    expect(maskEmail("a@x.co"), "a***@x.co");
    expect(maskEmail("ab@x.co"), "a***@x.co");
    expect(maskEmail(null), "Email belum tersedia");
    expect(maskEmail("   "), "Email belum tersedia");
    expect(maskEmail("invalid"), "***");
  });

  testWidgets("loans tab slides in once and does not refetch on revisit", (
    tester,
  ) async {
    final now = DateTime.now();
    final loans = [
      Loan(
        id: "l1",
        bookId: "b1",
        userId: "u1",
        borrowedAt: now.subtract(const Duration(days: 2)),
        dueAt: now.add(const Duration(days: 5)),
        bookTitle: "Laskar Pelangi",
        bookAuthor: "Andrea Hirata",
      ),
      Loan(
        id: "l2",
        bookId: "b2",
        userId: "u1",
        borrowedAt: now.subtract(const Duration(days: 9)),
        dueAt: now.subtract(const Duration(days: 2)),
        bookTitle: "Bumi Manusia",
        bookAuthor: "Pramoedya Ananta Toer",
      ),
      Loan(
        id: "l3",
        bookId: "b3",
        userId: "u1",
        borrowedAt: now.subtract(const Duration(days: 20)),
        dueAt: now.subtract(const Duration(days: 13)),
        returnedAt: now.subtract(const Duration(days: 11)),
        bookTitle: "Sapiens",
        bookAuthor: "Yuval Noah Harari",
        fineAmount: 2000,
      ),
    ];
    var fetchCalls = 0;

    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: FakeTokenStorage(
          token: "token",
          role: "STUDENT",
          name: "Adi Setio",
          email: "adi.setio@example.com",
        ),
        loansFetcher: () async {
          fetchCalls++;
          return loans;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(fetchCalls, 0);

    await tester.tap(find.text("Pinjaman"));
    await tester.pumpAndSettle();
    expect(fetchCalls, 1);
    expect(find.text("PINJAMAN"), findsOneWidget);
    expect(find.text("PERLU PERHATIAN"), findsOneWidget);
    expect(find.text("SEDANG DIBACA"), findsOneWidget);
    expect(find.text("RIWAYAT"), findsOneWidget);
    expect(find.textContaining("Telat"), findsOneWidget);

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(fetchCalls, 1);
    expect(find.text("ad***@example.com"), findsOneWidget);
    expect(find.text("SEDANG DIPINJAM"), findsOneWidget);
    expect(find.text("2"), findsWidgets);

    await tester.tap(find.text("Beranda"));
    await tester.pumpAndSettle();
    expect(find.text("Halo, Adi Setio"), findsOneWidget);

    await tester.tap(find.text("Pinjaman"));
    await tester.pumpAndSettle();
    expect(fetchCalls, 1);
    expect(find.text("PINJAMAN"), findsOneWidget);
  });

  testWidgets("returning a loan from the tab calls the returner and reloads", (
    tester,
  ) async {
    final now = DateTime.now();
    final loan = Loan(
      id: "loan-1",
      bookId: "book-1",
      userId: "user-1",
      borrowedAt: now.subtract(const Duration(days: 2)),
      dueAt: now.add(const Duration(days: 5)),
      bookTitle: "Laskar Pelangi",
      bookAuthor: "Andrea Hirata",
    );
    Loan? returned;
    var fetchCalls = 0;

    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: FakeTokenStorage(
          token: "token",
          role: "STUDENT",
          name: "Adi",
        ),
        loansFetcher: () async {
          fetchCalls++;
          return [loan];
        },
        loanReturner: (item) async => returned = item,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("Pinjaman"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(OutlinedButton, "Kembalikan"),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, "Kembalikan"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, "Kembalikan"));
    await tester.pumpAndSettle();

    expect(returned?.id, "loan-1");
    expect(fetchCalls, 2);
  });
}
