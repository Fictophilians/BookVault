import "dart:convert";
import "dart:io";

import "package:bookvault/main.dart";
import "package:bookvault/models/app_user.dart";
import "package:bookvault/models/book.dart";
import "package:bookvault/pages/login_page.dart";
import "package:bookvault/pages/welcome_page.dart";
import "package:bookvault/services/api_client.dart";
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
  String? savedDataUrl;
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
  Future<String?> saveDataUrl(String dataUrl) async {
    savedDataUrl = dataUrl;
    return pickedPath;
  }
}

class _NullDataUrlAvatarService extends _FakeAvatarService {
  _NullDataUrlAvatarService(super.pickedPath);

  @override
  Future<String?> readAsDataUrl(String path) async => null;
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
    Future<AppUser> Function(String token)? meFetcher,
    String? avatarPath,
  }) async {
    final storage = FakeTokenStorage(
      token: "token",
      role: "STUDENT",
      name: "Adi Setio",
      email: "adi.setio@example.com",
      avatarPath: avatarPath,
    );
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: storage,
        avatarService: avatarService,
        avatarUploader: avatarUploader ?? (_) async {},
        avatarDeleter: avatarDeleter ?? () async {},
        meFetcher: meFetcher,
        loansFetcher: () async => const [],
      ),
    );
    await tester.pumpAndSettle();
    return storage;
  }

  testWidgets(
    "saved session restores the synced avatar when the local file is gone",
    (tester) async {
      final service = _FakeAvatarService(imageFile.path);
      final storage = await pumpLoggedIn(
        tester,
        avatarService: service,
        meFetcher: (token) async => AppUser(
          id: "user-1",
          name: "Adi Setio",
          email: "adi.setio@example.com",
          role: "STUDENT",
          avatarUrl: "data:image/png;base64,iVBORw0KGgo=",
        ),
      );

      expect(service.savedDataUrl, "data:image/png;base64,iVBORw0KGgo=");
      expect(storage.avatarPath, imageFile.path);
      expect(storage.avatarOwnerId, "user-1");

      await tester.tap(find.text("Akun"));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
    },
  );

  testWidgets("saved session keeps initials when /me has no synced avatar", (
    tester,
  ) async {
    final storage = await pumpLoggedIn(
      tester,
      meFetcher: (token) async => AppUser(
        id: "user-1",
        name: "Adi Setio",
        email: "adi.setio@example.com",
        role: "STUDENT",
      ),
    );

    expect(storage.avatarPath, isNull);
    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
  });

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

  testWidgets("tapping the avatar previews the photo without edit options", (
    tester,
  ) async {
    await pumpLoggedIn(tester, avatarPath: imageFile.path);

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    final detector = tester.widget<GestureDetector>(
      find.byKey(const ValueKey("avatar-preview")),
    );
    detector.onTap!.call();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Preview shows the photo large, but no change/remove actions.
    expect(find.byType(Image), findsNWidgets(2));
    expect(find.text("Dari galeri"), findsNothing);
    expect(find.text("Ambil foto"), findsNothing);
    expect(find.text("Hapus foto profil"), findsNothing);
    expect(find.text("Ganti foto profil"), findsNothing);
    final previewSize = tester.getSize(find.byType(Image).last);
    expect(previewSize.width, greaterThan(150));

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets("avatar preview falls back to monogram without a photo", (
    tester,
  ) async {
    await pumpLoggedIn(tester);

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);

    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    final detector = tester.widget<GestureDetector>(
      find.byKey(const ValueKey("avatar-preview")),
    );
    detector.onTap!.call();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsNothing);
    expect(find.text("Adi Setio"), findsWidgets);
    // Hero pill plus the preview dialog pill while the dialog is open.
    expect(find.text("ANGGOTA"), findsWidgets);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text("Adi Setio"), findsOneWidget);
  });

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
        pagedBooksFetcher: fakePagedFetcher([_book]),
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
    // No giant initials watermark behind the hero anymore: the only "AS"
    // text left is the avatar monogram itself.
    expect(find.text("AS"), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byIcon(Icons.photo_camera_outlined), findsNothing);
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
        pagedBooksFetcher: fakePagedFetcher([_book]),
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

  Future<void> loginThroughWelcome(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, "Mulai"));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), "adi@example.com");
    await tester.enterText(fields.at(1), "rahasia123");
    await tester.ensureVisible(find.widgetWithText(FilledButton, "Masuk"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, "Masuk"));
    await tester.pumpAndSettle();
  }

  testWidgets("login restores the backend-synced avatar to local storage", (
    tester,
  ) async {
    final service = _FakeAvatarService(imageFile.path);
    final storage = FakeTokenStorage();
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: storage,
        avatarService: service,
        loansFetcher: () async => const [],
        authenticator:
            ({
              required isRegister,
              required name,
              required email,
              required password,
            }) async => AuthSession(
              token: "tok",
              user: AppUser(
                id: "u1",
                name: "Adi Setio",
                email: email,
                role: "STUDENT",
                avatarUrl: "data:image/png;base64,iVBORw0KGgo=",
              ),
            ),
      ),
    );
    await tester.pumpAndSettle();

    await loginThroughWelcome(tester);

    expect(service.savedDataUrl, "data:image/png;base64,iVBORw0KGgo=");
    expect(storage.avatarPath, imageFile.path);

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets("login retries uploading an unsynced local avatar", (
    tester,
  ) async {
    final service = _FakeAvatarService(imageFile.path);
    final storage = FakeTokenStorage(
      avatarPath: imageFile.path,
      avatarOwnerId: "u1",
    );
    String? uploaded;
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: storage,
        avatarService: service,
        avatarUploader: (dataUrl) async => uploaded = dataUrl,
        loansFetcher: () async => const [],
        authenticator:
            ({
              required isRegister,
              required name,
              required email,
              required password,
            }) async => AuthSession(
              token: "tok",
              user: AppUser(
                id: "u1",
                name: "Adi Setio",
                email: email,
                role: "STUDENT",
              ),
            ),
      ),
    );
    await tester.pumpAndSettle();

    await loginThroughWelcome(tester);

    expect(uploaded, "data:image/png;base64,iVBORw0KGgo=");
  });

  testWidgets("login does not upload another user's unsynced local avatar", (
    tester,
  ) async {
    final service = _FakeAvatarService(imageFile.path);
    final storage = FakeTokenStorage(
      avatarPath: imageFile.path,
      avatarOwnerId: "user-a",
    );
    String? uploaded;
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [_book],
        pagedBooksFetcher: fakePagedFetcher([_book]),
        tokenStorage: storage,
        avatarService: service,
        avatarUploader: (dataUrl) async => uploaded = dataUrl,
        loansFetcher: () async => const [],
        authenticator:
            ({
              required isRegister,
              required name,
              required email,
              required password,
            }) async => AuthSession(
              token: "tok",
              user: AppUser(
                id: "user-b",
                name: "Budi",
                email: email,
                role: "STUDENT",
              ),
            ),
      ),
    );
    await tester.pumpAndSettle();

    await loginThroughWelcome(tester);

    expect(uploaded, isNull);
    expect(storage.avatarPath, isNull);
    expect(storage.avatarOwnerId, isNull);
  });

  testWidgets(
    "unsupported avatar format reports accurately without false success",
    (tester) async {
      var uploadCalled = false;
      final storage = FakeTokenStorage(
        token: "token",
        role: "STUDENT",
        name: "Adi Setio",
        email: "adi.setio@example.com",
      );
      await tester.pumpWidget(
        BookVaultApp(
          key: const ValueKey("unsupported-format-app"),
          booksFetcher: (search) async => [_book],
          pagedBooksFetcher: fakePagedFetcher([_book]),
          tokenStorage: storage,
          avatarService: _NullDataUrlAvatarService(imageFile.path),
          avatarUploader: (_) async => uploadCalled = true,
          loansFetcher: () async => const [],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text("Akun"));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip("Ganti foto profil"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Dari galeri"));
      await tester.pumpAndSettle();

      expect(uploadCalled, isFalse);
      expect(find.textContaining("belum didukung"), findsOneWidget);
      expect(find.text("Foto profil diperbarui."), findsNothing);
    },
  );

  testWidgets("413 upload error reports the 300KB limit message", (
    tester,
  ) async {
    final service = _FakeAvatarService(imageFile.path);
    await pumpLoggedIn(
      tester,
      avatarService: service,
      avatarUploader: (_) async =>
          throw ApiException("Terlalu besar", statusCode: 413),
    );

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip("Ganti foto profil"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Dari galeri"));
    await tester.pumpAndSettle();

    expect(find.textContaining("maks. 300KB"), findsOneWidget);
  });

  test(
    "LocalAvatarService validates magic bytes and writes unique filenames",
    () async {
      final docsDir = await Directory.systemTemp.createTemp("bv-avatar-docs");
      addTearDown(() async {
        if (await docsDir.exists()) await docsDir.delete(recursive: true);
      });
      final service = LocalAvatarService(null, () async => docsDir);

      const tinyPng =
          "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8Xw8AAwMCAO+ip1sAAAAASUVORK5CYII=";
      final firstPath = await service.saveDataUrl(tinyPng);
      expect(firstPath, isNotNull);
      expect(await File(firstPath!).exists(), isTrue);
      expect(await service.readAsDataUrl(firstPath), tinyPng);

      // Wait briefly so microsecond timestamp differs; old file should be pruned.
      await Future<void>.delayed(const Duration(milliseconds: 2));
      final secondPath = await service.saveDataUrl(tinyPng);
      expect(secondPath, isNotNull);
      expect(secondPath, isNot(firstPath));
      expect(await File(firstPath).exists(), isFalse);
      expect(await File(secondPath!).exists(), isTrue);

      // Spoofed MIME and corrupt base64 are rejected.
      expect(
        await service.saveDataUrl("data:image/png;base64,aGVsbG8="),
        isNull,
      );
      expect(await service.saveDataUrl("data:image/png;base64,%%%"), isNull);
      expect(
        await service.readAsDataUrl("${docsDir.path}/missing.jpg"),
        isNull,
      );

      final jpegBytes = [0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10];
      final tinyJpeg = "data:image/jpeg;base64,${base64Encode(jpegBytes)}";
      final jpegPath = await service.saveDataUrl(tinyJpeg);
      expect(jpegPath, endsWith(".jpg"));
      expect(await service.readAsDataUrl(jpegPath!), tinyJpeg);
    },
  );

  testWidgets("failed server-side delete keeps the local photo", (
    tester,
  ) async {
    final storage = await pumpLoggedIn(
      tester,
      avatarPath: imageFile.path,
      avatarDeleter: () async => throw Exception("server down"),
    );

    await tester.tap(find.text("Akun"));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.byTooltip("Ganti foto profil"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Hapus foto profil"));
    await tester.pumpAndSettle();

    expect(find.textContaining("gagal dihapus di server"), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(storage.avatarPath, imageFile.path);
  });
}
