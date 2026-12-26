import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/pages/welcome_page.dart";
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

  testWidgets("WelcomePage offers start and guest browse actions", (tester) async {
    var started = 0;
    var browsed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: WelcomePage(
          onStart: () => started++,
          onBrowse: () => browsed++,
        ),
      ),
    );

    expect(find.text("BookVault"), findsOneWidget);
    expect(find.text("PINJAM BUKU\nTANPA ANTRE."), findsOneWidget);
    expect(find.text("Jelajahi katalog dulu"), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Mulai"));
    await tester.tap(find.widgetWithText(TextButton, "Jelajahi katalog dulu"));
    expect(started, 1);
    expect(browsed, 1);
  });

  testWidgets("logged-out app opens on Welcome and guest browse shows catalog", (tester) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        tokenStorage: FakeTokenStorage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.text("Laskar Pelangi"), findsNothing);

    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsNothing);
    expect(find.text("Laskar Pelangi"), findsOneWidget);
  });

  testWidgets("logging out returns the app to Welcome", (tester) async {
    final storage = FakeTokenStorage(token: "token", role: "STUDENT", name: "Adi");
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        tokenStorage: storage,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsNothing);
    expect(find.byTooltip("Keluar"), findsOneWidget);

    await tester.tap(find.byTooltip("Keluar"));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(storage.token, isNull);
  });
}
