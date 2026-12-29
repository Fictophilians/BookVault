import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/pages/login_page.dart";
import "package:bookvault/pages/welcome_page.dart";
import "package:bookvault/widgets/book_card.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "support/fake_token_storage.dart";

const _books = [
  Book(
    id: "1",
    title: "Laskar Pelangi",
    author: "Andrea Hirata",
    genre: "Novel",
    copiesTotal: 3,
    availableCopies: 2,
  ),
  Book(
    id: "2",
    title: "Bumi Manusia",
    author: "Pramoedya Ananta Toer",
    genre: "Novel Sejarah",
    copiesTotal: 2,
    availableCopies: 0,
  ),
];

Future<List<Book>> _fakeFetch(String search) async => _books;

var _appKey = 0;

Future<void> _pumpGuestHome(WidgetTester tester, {Size? size}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    BookVaultApp(
      key: ValueKey("home-app-${_appKey++}"),
      booksFetcher: _fakeFetch,
      pagedBooksFetcher: fakePagedFetcher(_books),
      tokenStorage: FakeTokenStorage(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text("Jelajahi katalog dulu"));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("catalog grid follows responsive breakpoints without overflow", (
    tester,
  ) async {
    final cases = <double, double>{
      320: 288,
      360: 158,
      375: 165.5,
      768: 354,
      1024: (1024 - 48 - 24) / 3,
    };
    for (final entry in cases.entries) {
      await _pumpGuestHome(tester, size: Size(entry.key, 900));
      expect(find.byType(BookCard), findsNWidgets(2));
      expect(
        tester.getSize(find.byType(BookCard).first).width,
        closeTo(entry.value, 0.6),
        reason: "card width at ${entry.key}dp",
      );
      expect(
        tester.takeException(),
        isNull,
        reason: "overflow at ${entry.key}dp",
      );
    }
  });

  testWidgets("guest home header, numbered cards, and bottom nav render", (
    tester,
  ) async {
    await _pumpGuestHome(tester);

    expect(find.text("Halo, Pembaca"), findsOneWidget);
    expect(find.text("Perpustakaan BookVault"), findsOneWidget);
    expect(find.text("MAU BACA APA HARI INI?"), findsOneWidget);
    expect(find.text("KATALOG BUKU"), findsOneWidget);
    expect(find.text("2 judul"), findsOneWidget);
    expect(find.text("01"), findsOneWidget);
    expect(find.text("02"), findsOneWidget);
    for (final label in ["Beranda", "Pinjaman", "Akun"]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byTooltip("Masuk"), findsOneWidget);
    expect(find.byTooltip("Keluar"), findsNothing);
  });

  testWidgets("guest profile tab and loans prompt stay in the catalog", (
    tester,
  ) async {
    await _pumpGuestHome(tester);

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.text("Tamu"), findsOneWidget);
    expect(find.text("Belum masuk sebagai pembaca"), findsOneWidget);
    expect(find.text("Masuk / Daftar"), findsOneWidget);
    expect(find.text("Panel Admin"), findsNothing);
    expect(find.text("Keluar"), findsNothing);
    expect(find.text("ATURAN PINJAM"), findsOneWidget);

    await tester.tap(find.text("Masuk / Daftar"));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.tap(find.byTooltip("Kembali"));
    await tester.pumpAndSettle();
    expect(find.text("Tamu"), findsOneWidget);

    await tester.tap(find.text("Beranda"));
    await tester.pumpAndSettle();
    expect(find.text("Halo, Pembaca"), findsOneWidget);

    await tester.tap(find.text("Pinjaman"));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
    expect(find.text("Masuk dulu untuk melihat pinjaman"), findsOneWidget);
    expect(find.text("Masuk / Daftar"), findsOneWidget);

    await tester.tap(find.text("Nanti saja"));
    await tester.pumpAndSettle();
    expect(find.text("Masuk dulu untuk melihat pinjaman"), findsNothing);
    expect(find.text("Halo, Pembaca"), findsOneWidget);
  });

  testWidgets("guest Pinjam shows the guest prompt instead of borrowing", (
    tester,
  ) async {
    await _pumpGuestHome(tester, size: const Size(800, 1000));

    final pinjam = find.widgetWithText(FilledButton, "Pinjam").first;
    await tester.ensureVisible(pinjam);
    await tester.pumpAndSettle();
    await tester.tap(pinjam);
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsNothing);
    expect(find.text("Masuk dulu untuk meminjam"), findsOneWidget);
    expect(find.textContaining("Laskar Pelangi"), findsWidgets);
    expect(find.text("Pinjam buku?"), findsNothing);

    await tester.tap(find.text("Masuk / Daftar"));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets("logged-in profile tab shows name, masked email, and logout", (
    tester,
  ) async {
    final storage = FakeTokenStorage(
      token: "test-token",
      role: "STUDENT",
      name: "Adi Setio",
      email: "adi.setio.pribadi@example.com",
    );
    await tester.pumpWidget(
      BookVaultApp(
        key: ValueKey("home-app-${_appKey++}"),
        booksFetcher: _fakeFetch,
        pagedBooksFetcher: fakePagedFetcher(_books),
        tokenStorage: storage,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Halo, Adi Setio"), findsOneWidget);
    expect(find.byTooltip("Keluar"), findsOneWidget);
    expect(find.byTooltip("Panel Admin"), findsNothing);

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.text("Adi Setio"), findsOneWidget);
    expect(find.text("ANGGOTA"), findsOneWidget);
    expect(find.text("ad***@example.com"), findsOneWidget);
    expect(find.text("adi.setio.pribadi@example.com"), findsNothing);
    expect(find.text("Panel Admin"), findsNothing);
    expect(find.text("SEDANG DIPINJAM"), findsOneWidget);

    await tester.ensureVisible(find.text("Keluar"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Keluar"));
    await tester.pumpAndSettle();
    expect(find.text("Keluar dari BookVault?"), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Keluar"));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(storage.token, isNull);
    expect(storage.name, isNull);
    expect(storage.email, isNull);
  });

  testWidgets("logged-in session without a saved name falls back to Pembaca", (
    tester,
  ) async {
    await tester.pumpWidget(
      BookVaultApp(
        key: ValueKey("home-app-${_appKey++}"),
        booksFetcher: _fakeFetch,
        pagedBooksFetcher: fakePagedFetcher(_books),
        tokenStorage: FakeTokenStorage(token: "test-token", role: "STUDENT"),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Halo, Pembaca"), findsOneWidget);
    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.text("Pembaca"), findsOneWidget);
    expect(find.text("ANGGOTA"), findsOneWidget);
    expect(find.text("Email belum tersedia"), findsOneWidget);
  });

  testWidgets("admin profile tab exposes Panel Admin and opens it", (
    tester,
  ) async {
    await tester.pumpWidget(
      BookVaultApp(
        key: ValueKey("home-app-${_appKey++}"),
        booksFetcher: _fakeFetch,
        pagedBooksFetcher: fakePagedFetcher(_books),
        tokenStorage: FakeTokenStorage(
          token: "admin-token",
          role: "ADMIN",
          name: "Admin Utama",
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Halo, Admin Utama"), findsOneWidget);
    expect(find.byTooltip("Panel Admin"), findsOneWidget);

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.text("Admin Utama"), findsOneWidget);
    expect(find.text("ADMIN"), findsOneWidget);
    expect(find.text("Panel Admin"), findsOneWidget);

    await tester.ensureVisible(find.text("Panel Admin"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Panel Admin"));
    await tester.pumpAndSettle();
    expect(find.text("PANEL ADMIN"), findsOneWidget);
    expect(find.text("Tambah Buku"), findsOneWidget);
  });
}
