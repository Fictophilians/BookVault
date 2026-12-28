import "package:bookvault/main.dart";
import "package:bookvault/models/app_user.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/pages/login_page.dart";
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

  testWidgets("WelcomePage offers start and guest browse actions", (
    tester,
  ) async {
    var started = 0;
    var browsed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: WelcomePage(onStart: () => started++, onBrowse: () => browsed++),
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

  testWidgets(
    "logged-out app opens on Welcome and guest browse shows catalog",
    (tester) async {
      await tester.pumpWidget(
        BookVaultApp(
          booksFetcher: (search) async => [_book],
          pagedBooksFetcher: fakePagedFetcher([_book]),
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
    },
  );

  testWidgets("Mulai opens Login and Kembali returns to Welcome", (
    tester,
  ) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: FakeTokenStorage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, "Mulai"));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text("TEMUKAN BACAANMU"), findsOneWidget);

    await tester.tap(find.byTooltip("Kembali"));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(WelcomePage), findsOneWidget);
  });

  testWidgets(
    "registering from guest flow persists session and greets by name",
    (tester) async {
      final storage = FakeTokenStorage();
      Map<String, Object?>? captured;

      await tester.pumpWidget(
        BookVaultApp(
          booksFetcher: (search) async => [_book],
          pagedBooksFetcher: fakePagedFetcher([_book]),
          tokenStorage: storage,
          authenticator:
              ({
                required bool isRegister,
                required String name,
                required String email,
                required String password,
              }) async {
                captured = {
                  "isRegister": isRegister,
                  "name": name,
                  "email": email,
                  "password": password,
                };
                return AuthSession(
                  token: "session-token",
                  user: AppUser(
                    id: "user-1",
                    name: name,
                    email: email,
                    role: "STUDENT",
                  ),
                );
              },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text("Jelajahi katalog dulu"));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip("Masuk"));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      await tester.tap(find.text("Daftar"));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(4));
      await tester.enterText(fields.at(0), "Adi Setio");
      await tester.enterText(fields.at(1), "adi@example.com");
      await tester.enterText(fields.at(2), "rahasia123");
      await tester.enterText(fields.at(3), "rahasia123");
      await tester.ensureVisible(find.widgetWithText(FilledButton, "Daftar"));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, "Daftar"));
      await tester.pumpAndSettle();

      expect(captured, {
        "isRegister": true,
        "name": "Adi Setio",
        "email": "adi@example.com",
        "password": "rahasia123",
      });
      expect(find.byType(LoginPage), findsNothing);
      expect(find.text("Halo, Adi Setio"), findsOneWidget);
      expect(find.byTooltip("Keluar"), findsOneWidget);
      expect(storage.token, "session-token");
      expect(storage.role, "STUDENT");
      expect(storage.name, "Adi Setio");
      expect(storage.email, "adi@example.com");
    },
  );

  testWidgets("logging out returns the app to Welcome", (tester) async {
    final storage = FakeTokenStorage(
      token: "token",
      role: "STUDENT",
      name: "Adi",
      email: "adi@example.com",
    );
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: storage,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsNothing);
    expect(find.byTooltip("Keluar"), findsOneWidget);

    await tester.tap(find.byTooltip("Keluar"));
    await tester.pumpAndSettle();
    expect(find.text("Keluar dari BookVault?"), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Keluar"));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(storage.token, isNull);
    expect(storage.name, isNull);
    expect(storage.email, isNull);
  });
}
