import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/models/loan.dart";
import "package:bookvault/pages/my_loans_page.dart";
import "package:bookvault/services/token_storage.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

class FakeTokenStorage extends TokenStorage {
  FakeTokenStorage(this.token);

  String? token;
  String? role = "STUDENT";

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<String?> readRole() async => role;

  @override
  Future<void> writeRole(String value) async => role = value;

  @override
  Future<String?> readName() async => "Adi";

  @override
  Future<void> writeName(String value) async {}

  @override
  Future<String?> readEmail() async => "adi@example.com";

  @override
  Future<void> writeEmail(String value) async {}

  @override
  Future<String?> readAvatarPath() async => null;

  @override
  Future<void> writeAvatarPath(String value) async {}

  @override
  Future<String?> readAvatarOwnerId() async => null;

  @override
  Future<void> writeAvatarOwnerId(String userId) async {}

  @override
  Future<void> deleteAvatarOwnerId() async {}

  @override
  Future<void> deleteAvatarPath() async {}

  @override
  Future<void> delete() async {
    token = null;
    role = null;
  }
}

const _availableBook = Book(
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

  testWidgets("tapping Pinjam confirms and calls the borrow callback", (
    tester,
  ) async {
    Book? borrowed;
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_availableBook],
        pagedBooksFetcher: (search, page, limit) async => PagedBooks(
          books: [_availableBook],
          page: page,
          limit: limit,
          total: 1,
          totalPages: 1,
        ),
        tokenStorage: FakeTokenStorage("test-token"),
        borrowBookOverride: (book) async => borrowed = book,
      ),
    );
    await tester.pumpAndSettle();

    final pinjamButton = find.widgetWithText(FilledButton, "Pinjam").first;
    await tester.ensureVisible(pinjamButton);
    await tester.pumpAndSettle();
    await tester.tap(pinjamButton);
    await tester.pumpAndSettle();
    expect(find.text("Pinjam buku?"), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Pinjam").last);
    await tester.pumpAndSettle();

    expect(borrowed?.id, "book-1");
    expect(find.text("Buku berhasil dipinjam."), findsOneWidget);
  });

  testWidgets("my loans page returns an active loan after confirmation", (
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

    await tester.pumpWidget(
      MaterialApp(
        home: MyLoansPage(
          fetcher: () async => [loan],
          onReturn: (item) async => returned = item,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Laskar Pelangi"), findsOneWidget);
    expect(find.textContaining("Batas kembali"), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, "Kembalikan"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, "Kembalikan"));
    await tester.pumpAndSettle();

    expect(returned?.id, "loan-1");
  });

  testWidgets("my loans page renews an eligible loan and badges renewed loans", (
    tester,
  ) async {
    final now = DateTime.now();
    final freshLoan = Loan(
      id: "loan-fresh",
      bookId: "book-1",
      userId: "user-1",
      borrowedAt: now.subtract(const Duration(days: 2)),
      dueAt: now.add(const Duration(days: 5)),
      bookTitle: "Bumi",
      bookAuthor: "Tere Liye",
    );
    final renewedLoan = Loan(
      id: "loan-renewed",
      bookId: "book-2",
      userId: "user-1",
      borrowedAt: now.subtract(const Duration(days: 8)),
      dueAt: now.add(const Duration(days: 6)),
      bookTitle: "Bulan",
      bookAuthor: "Tere Liye",
    );
    Loan? renewedTarget;

    await tester.pumpWidget(
      MaterialApp(
        home: MyLoansPage(
          fetcher: () async => [freshLoan, renewedLoan],
          onReturn: (_) async {},
          onRenew: (item) async => renewedTarget = item,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("DIPERPANJANG"), findsOneWidget);
    expect(find.text("Perpanjang 7 hari"), findsOneWidget);

    await tester.tap(find.text("Perpanjang 7 hari"));
    await tester.pumpAndSettle();
    expect(find.text("Perpanjang 7 hari?"), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, "Perpanjang"));
    await tester.pumpAndSettle();

    expect(renewedTarget?.id, "loan-fresh");
    expect(find.text("Pinjaman diperpanjang 7 hari."), findsOneWidget);
  });
}
