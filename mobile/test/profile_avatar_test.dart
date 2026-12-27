import "dart:convert";
import "dart:io";

import "package:bookvault/main.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/pages/login_page.dart";
import "package:bookvault/pages/welcome_page.dart";
import "package:bookvault/services/avatar_service.dart";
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

class _FakeAvatarService implements AvatarService {
  _FakeAvatarService(this.pickedPath);

  final String? pickedPath;
  String? deletedPath;
  AvatarSource? lastSource;

  @override
  Future<String?> pickAndSave(AvatarSource source) async {
    lastSource = source;
    return pickedPath;
  }

  @override
  Future<void> deleteAvatar(String path) async {
    deletedPath = path;
  }

  @override
  Future<String?> readAsDataUrl(String path) async =>
      path == pickedPath ? "data:image/png;base64,iVBORw0KGgo=" : null;

  @override
  Future<String?> saveDataUrl(String dataUrl) async => pickedPath;
}

void main() {
  late Directory tempDir;
  late File imageFile;

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tempDir = await Directory.systemTemp.createTemp("bookvault_avatar_test");
    imageFile = File("${tempDir.path}/avatar.png");
    await imageFile.writeAsBytes(
      base64Decode(
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8Xw8AAwMCAO+ip1sAAAAASUVORK5CYII=",
      ),
    );
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<FakeTokenStorage> pumpLoggedIn(
    WidgetTester tester, {
    AvatarService? avatarService,
    Future<void> Function(String dataUrl)? avatarUploader,
    Future<void> Function()? avatarDeleter,
  }) async {
    final storage = FakeTokenStorage(
      token: "token",
      role: "STUDENT",
      name: "Adi Setio",
      email: "adi.setio@example.com",
    );
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        tokenStorage: storage,
        avatarService: avatarService,
        avatarUploader: avatarUploader ?? (_) async {},
        avatarDeleter: avatarDeleter ?? () async {},
        loansFetcher: () async => const [],
      ),
    );
    await tester.pumpAndSettle();
    return storage;
  }

  testWidgets(
    "picking a gallery photo shows it on the profile and persists the path",
    (tester) async {
      final service = _FakeAvatarService(imageFile.path);
      String? uploadedDataUrl;
      var deletedSynced = false;
      final storage = await pumpLoggedIn(
        tester,
        avatarService: service,
        avatarUploader: (dataUrl) async => uploadedDataUrl = dataUrl,
        avatarDeleter: () async => deletedSynced = true,
      );

      await tester.tap(find.text("Akun"));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);

      await tester.tap(find.byTooltip("Ganti foto profil"));
      await tester.pumpAndSettle();
      expect(find.text("Dari galeri"), findsOneWidget);
      expect(find.text("Ambil foto"), findsOneWidget);
      expect(find.text("Hapus foto profil"), findsNothing);

      await tester.tap(find.text("Dari galeri"));
      await tester.pumpAndSettle();

      expect(service.lastSource, AvatarSource.gallery);
      expect(storage.avatarPath, imageFile.path);
      expect(uploadedDataUrl, "data:image/png;base64,iVBORw0KGgo=");
      expect(find.byType(Image), findsOneWidget);

      await tester.tap(find.byTooltip("Ganti foto profil"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Hapus foto profil"));
      await tester.pumpAndSettle();

      expect(deletedSynced, isTrue);
      expect(service.deletedPath, imageFile.path);
      expect(storage.avatarPath, isNull);
      expect(find.byType(Image), findsNothing);
    },
  );

  testWidgets("cancelling the logout dialog keeps the session", (tester) async {
    final storage = await pumpLoggedIn(tester);

    await tester.tap(find.byTooltip("Keluar"));
    await tester.pumpAndSettle();
    expect(find.text("Keluar dari BookVault?"), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, "Batal"));
    await tester.pumpAndSettle();

    expect(find.text("Halo, Adi Setio"), findsOneWidget);
    expect(storage.token, "token");
  });

  testWidgets("public-library copy has no school wording", (tester) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        tokenStorage: FakeTokenStorage(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("perpustakaan umum"), findsOneWidget);
    expect(find.textContaining("sekolah"), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: WelcomePage(onStart: () {}, onBrowse: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("sekolah"), findsNothing);

    await tester.pumpWidget(
      MaterialApp(home: LoginPage(onSuccess: (_) async {})),
    );
    await tester.pumpAndSettle();
    expect(
      find.text("Rak perpustakaan umum, sekarang di ujung jempol."),
      findsOneWidget,
    );
    expect(find.textContaining("sekolah"), findsNothing);
  });

  testWidgets("profile Tentang describes a public library and Anggota tag", (
    tester,
  ) async {
    await pumpLoggedIn(tester);
    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();

    expect(find.text("ANGGOTA"), findsOneWidget);
    expect(
      find.textContaining("perpustakaan umum untuk semua pembaca"),
      findsOneWidget,
    );
    await tester.ensureVisible(find.textContaining("perpustakaan umum"));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets("catalog cover is portrait with a 2:3 ratio", (tester) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        tokenStorage: FakeTokenStorage(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    final cover = find.byKey(const ValueKey("book-cover"));
    expect(cover, findsOneWidget);
    final size = tester.getSize(cover);
    expect(size.width, closeTo(88, 0.5));
    expect(size.height, closeTo(132, 0.5));
    expect(size.height / size.width, closeTo(1.5, 0.02));
    expect(tester.takeException(), isNull);
  });
}
