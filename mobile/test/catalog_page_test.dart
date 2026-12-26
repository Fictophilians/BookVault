import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/widgets/brand_mark.dart";
import "package:bookvault/widgets/state_panel.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "support/fake_token_storage.dart";

const _books = [
  Book(id: "1", title: "Laskar Pelangi", author: "Andrea Hirata", genre: "Novel", copiesTotal: 3, availableCopies: 2),
  Book(id: "2", title: "Bumi Manusia", author: "Pramoedya Ananta Toer", genre: "Novel Sejarah", copiesTotal: 2, availableCopies: 0),
];

Future<List<Book>> _fakeFetch(String search) async {
  final needle = search.trim().toLowerCase();
  if (needle.isEmpty) return _books;
  return _books.where((b) => b.title.toLowerCase().contains(needle)).toList();
}

Future<List<Book>> _failingFetch(String search) async {
  throw Exception("network down");
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("shows books with availability badges", (tester) async {
    await tester.pumpWidget(BookVaultApp(booksFetcher: _fakeFetch, tokenStorage: FakeTokenStorage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    expect(find.text("MAU BACA APA HARI INI?"), findsOneWidget);
    expect(find.text("KATALOG BUKU"), findsOneWidget);
    expect(find.text("2 judul"), findsOneWidget);
    expect(find.byType(BrandMark), findsOneWidget);
    expect(find.text("Laskar Pelangi"), findsOneWidget);
    expect(find.text("01"), findsOneWidget);
    expect(find.text("02"), findsOneWidget);
    expect(find.textContaining("Tersedia"), findsOneWidget);
    expect(find.textContaining("Habis"), findsOneWidget);
    for (final label in ["Beranda", "Pinjaman", "Akun"]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets("search filters books through the fetcher", (tester) async {
    await tester.pumpWidget(BookVaultApp(booksFetcher: _fakeFetch, tokenStorage: FakeTokenStorage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), "bumi");
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text("Bumi Manusia"), findsOneWidget);
    expect(find.text("Laskar Pelangi"), findsNothing);
  });

  testWidgets("shows an error state when fetching fails", (tester) async {
    await tester.pumpWidget(BookVaultApp(booksFetcher: _failingFetch, tokenStorage: FakeTokenStorage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    expect(find.byType(StatePanel), findsOneWidget);
    expect(find.text("Katalog tidak bisa dimuat"), findsOneWidget);
    expect(find.text("Coba lagi"), findsOneWidget);
  });
}
