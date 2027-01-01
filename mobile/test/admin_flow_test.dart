import "package:bookvault/main.dart";
import "package:bookvault/models/admin_stats.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/models/loan.dart";
import "package:bookvault/pages/admin_books_page.dart";
import "package:bookvault/pages/admin_loans_page.dart";
import "package:bookvault/pages/admin_page.dart";
import "package:bookvault/services/token_storage.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "support/fake_token_storage.dart";

class _FakeTokenStorage extends TokenStorage {
  _FakeTokenStorage(this.token, this.role);

  String? token;
  String? role;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<String?> readRole() async => role;

  @override
  Future<void> writeRole(String value) async => role = value;

  @override
  Future<String?> readName() async => "Admin";

  @override
  Future<void> writeName(String value) async {}

  @override
  Future<String?> readEmail() async => "admin@bookvault.sch.id";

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

  testWidgets("admin books page submits the add-book form", (tester) async {
    Map<String, Object?>? captured;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminBooksPage(
            fetcher: (search) async => [_book],
            onCreate:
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

    await tester.tap(find.widgetWithText(FilledButton, "Tambah Buku"));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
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
    expect(find.text("Buku berhasil ditambahkan."), findsOneWidget);
  });

  testWidgets("admin loans page force-returns after confirmation", (
    tester,
  ) async {
    final now = DateTime.now();
    final loan = Loan(
      id: "loan-1",
      bookId: "book-1",
      userId: "student-1",
      borrowedAt: now.subtract(const Duration(days: 9)),
      dueAt: now.subtract(const Duration(days: 2)),
      bookTitle: "Laskar Pelangi",
      bookAuthor: "Andrea Hirata",
      borrowerName: "Siswa Satu",
      borrowerEmail: "siswa@example.com",
    );
    Loan? returned;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminLoansPage(
            fetcher: (status) async => [loan],
            onForceReturn: (item) async => returned = item,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining("Telat"), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, "Kembalikan paksa"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, "Kembalikan"));
    await tester.pumpAndSettle();

    expect(returned?.id, "loan-1");
  });

  testWidgets("admin entry point is visible only for admins", (tester) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: _FakeTokenStorage("token", "ADMIN"),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip("Panel Admin"), findsOneWidget);

    await tester.tap(find.byTooltip("Panel Admin"));
    await tester.pumpAndSettle();
    expect(find.text("PANEL ADMIN"), findsOneWidget);
    expect(find.text("Tambah Buku"), findsOneWidget);
  });

  testWidgets("students do not see the admin entry point", (tester) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: _FakeTokenStorage("token", "STUDENT"),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip("Panel Admin"), findsNothing);
  });

  testWidgets("admin books page updates stock copies and reloads catalog", (
    tester,
  ) async {
    var fetchCount = 0;
    String? updatedId;
    int? updatedCopies;
    var currentCopies = 3;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminBooksPage(
            fetcher: (_) async {
              fetchCount += 1;
              return [
                Book(
                  id: _book.id,
                  title: _book.title,
                  author: _book.author,
                  genre: _book.genre,
                  copiesTotal: currentCopies,
                  availableCopies: currentCopies - 1,
                ),
              ];
            },
            onCreate:
                ({
                  required title,
                  required author,
                  required genre,
                  required copiesTotal,
                }) async {},
            onUpdateCopies: (bookId, copiesTotal) async {
              updatedId = bookId;
              updatedCopies = copiesTotal;
              currentCopies = copiesTotal;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("2/3 tersedia"), findsOneWidget);

    await tester.ensureVisible(find.text("Ubah stok"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Ubah stok"));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip("Tambah salinan"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Simpan"));
    await tester.pumpAndSettle();

    expect(updatedId, _book.id);
    expect(updatedCopies, 4);
    expect(fetchCount, 2);
    expect(find.text("Stok buku diperbarui."), findsOneWidget);
    expect(find.text("3/4 tersedia"), findsOneWidget);
  });

  testWidgets("admin page loads and refreshes stats banner after stock edit", (
    tester,
  ) async {
    var statsCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: AdminPage(
          booksFetcher: (_) async => const [_book],
          createBook:
              ({
                required title,
                required author,
                required genre,
                required copiesTotal,
              }) async {},
          updateBookCopies: (_, _) async {},
          loansFetcher: (_) async => const [],
          onForceReturn: (_) async {},
          statsFetcher: () async {
            statsCalls += 1;
            return AdminStats(
              totalBooks: 1,
              totalCopies: statsCalls == 1 ? 3 : 4,
              availableCopies: statsCalls == 1 ? 2 : 3,
              activeLoans: 1,
              overdueLoans: 0,
              totalFines: 0,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("2/3"), findsOneWidget);
    expect(statsCalls, 1);

    await tester.ensureVisible(find.text("Ubah stok"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Ubah stok"));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip("Tambah salinan"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Simpan"));
    await tester.pumpAndSettle();

    expect(statsCalls, 2);
    // Scroll the NestedScrollView header back down to verify the refreshed banner.
    await tester.drag(find.byType(NestedScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text("3/4"), findsOneWidget);
  });

  testWidgets("admin books page searches, edits metadata, and deletes with confirmation", (
    tester,
  ) async {
    final queries = <String>[];
    String? editedTitle;
    String? deletedId;
    var blockDelete = true;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminBooksPage(
            fetcher: (query) async {
              queries.add(query);
              return const [_book];
            },
            onCreate:
                ({
                  required title,
                  required author,
                  required genre,
                  required copiesTotal,
                }) async {},
            onUpdateBook:
                (
                  bookId, {
                  required title,
                  required author,
                  required genre,
                  required copiesTotal,
                }) async {
                  editedTitle = title;
                },
            onDeleteBook: (bookId) async {
              if (blockDelete) {
                throw Exception("Buku sudah memiliki riwayat pinjaman.");
              }
              deletedId = bookId;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), "Laskar");
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(queries.last, "Laskar");

    await tester.ensureVisible(find.text("Edit"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Edit"));
    await tester.pumpAndSettle();
    final sheetFields = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(sheetFields.at(0), "Laskar Revisi");
    await tester.tap(find.text("Simpan perubahan"));
    await tester.pumpAndSettle();
    expect(editedTitle, "Laskar Revisi");
    expect(find.text("Buku berhasil diperbarui."), findsOneWidget);

    await tester.ensureVisible(find.byTooltip("Hapus buku"));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip("Hapus buku"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, "Hapus"));
    await tester.pumpAndSettle();
    expect(
      find.textContaining("Buku sudah memiliki riwayat pinjaman."),
      findsOneWidget,
    );
    expect(deletedId, isNull);

    blockDelete = false;
    await tester.tap(find.byTooltip("Hapus buku"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, "Hapus"));
    await tester.pumpAndSettle();
    expect(deletedId, _book.id);
    expect(find.text("Buku berhasil dihapus."), findsOneWidget);
  });
}
