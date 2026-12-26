import "package:bookvault/models/app_user.dart";
import "package:bookvault/pages/login_page.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<AuthSession> unusedAuth({
    required bool isRegister,
    required String name,
    required String email,
    required String password,
  }) async {
    return AuthSession(
      token: "unused",
      user: AppUser(id: "u1", name: name, email: email, role: "STUDENT"),
    );
  }

  testWidgets(
    "register mode submits name, email, and password and returns the token",
    (tester) async {
      String? capturedToken;
      Map<String, Object?>? capturedArgs;

      await tester.pumpWidget(
        MaterialApp(
          home: LoginPage(
            onSuccess: (session) async {
              capturedToken = session.token;
            },
            authenticator:
                ({
                  required bool isRegister,
                  required String name,
                  required String email,
                  required String password,
                }) async {
                  capturedArgs = {
                    "isRegister": isRegister,
                    "name": name,
                    "email": email,
                    "password": password,
                  };
                  return AuthSession(
                    token: "fake-token",
                    user: AppUser(
                      id: "u1",
                      name: name,
                      email: email,
                      role: "STUDENT",
                    ),
                  );
                },
          ),
        ),
      );

      await tester.tap(find.text("Daftar"));
      await tester.pumpAndSettle();
      expect(find.text("BUAT AKUN"), findsOneWidget);
      expect(find.text("Buat akun baru"), findsOneWidget);

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(4));
      await tester.enterText(fields.at(0), "Adi");
      await tester.enterText(fields.at(1), "adi@example.com");
      await tester.enterText(fields.at(2), "rahasia123");
      await tester.enterText(fields.at(3), "rahasia123");
      await tester.ensureVisible(find.widgetWithText(FilledButton, "Daftar"));
      await tester.tap(find.widgetWithText(FilledButton, "Daftar"));
      await tester.pumpAndSettle();

      expect(capturedArgs, {
        "isRegister": true,
        "name": "Adi",
        "email": "adi@example.com",
        "password": "rahasia123",
      });
      expect(capturedToken, "fake-token");
    },
  );

  testWidgets("login mode submits email and password", (tester) async {
    Map<String, Object?>? capturedArgs;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          onSuccess: (_) async {},
          authenticator:
              ({
                required bool isRegister,
                required String name,
                required String email,
                required String password,
              }) async {
                capturedArgs = {
                  "isRegister": isRegister,
                  "name": name,
                  "email": email,
                  "password": password,
                };
                return AuthSession(
                  token: "token",
                  user: AppUser(
                    id: "u1",
                    name: "Adi",
                    email: email,
                    role: "STUDENT",
                  ),
                );
              },
        ),
      ),
    );

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), "adi@example.com");
    await tester.enterText(fields.at(1), "rahasia123");
    await tester.tap(find.widgetWithText(FilledButton, "Masuk"));
    await tester.pumpAndSettle();

    expect(capturedArgs, {
      "isRegister": false,
      "name": "",
      "email": "adi@example.com",
      "password": "rahasia123",
    });
  });

  testWidgets("shows a validation error for a short register password", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(onSuccess: (_) async {}, authenticator: unusedAuth),
      ),
    );

    await tester.tap(find.text("Daftar"));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), "Adi");
    await tester.enterText(fields.at(1), "adi@example.com");
    await tester.enterText(fields.at(2), "short");
    await tester.enterText(fields.at(3), "short");
    await tester.ensureVisible(find.widgetWithText(FilledButton, "Daftar"));
    await tester.tap(find.widgetWithText(FilledButton, "Daftar"));
    await tester.pumpAndSettle();

    expect(find.text("Password minimal 8 karakter."), findsOneWidget);
  });

  testWidgets("register rejects mismatched password confirmation", (
    tester,
  ) async {
    var authCalled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          onSuccess: (_) async {},
          authenticator:
              ({
                required bool isRegister,
                required String name,
                required String email,
                required String password,
              }) async {
                authCalled = true;
                return AuthSession(
                  token: "unused",
                  user: AppUser(
                    id: "u1",
                    name: name,
                    email: email,
                    role: "STUDENT",
                  ),
                );
              },
        ),
      ),
    );

    await tester.tap(find.text("Daftar"));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), "Adi");
    await tester.enterText(fields.at(1), "adi@example.com");
    await tester.enterText(fields.at(2), "rahasia123");
    await tester.enterText(fields.at(3), "rahasia124");
    await tester.ensureVisible(find.widgetWithText(FilledButton, "Daftar"));
    await tester.tap(find.widgetWithText(FilledButton, "Daftar"));
    await tester.pumpAndSettle();

    expect(find.text("Konfirmasi password tidak cocok."), findsOneWidget);
    expect(authCalled, isFalse);
  });

  testWidgets("password visibility toggle reveals and hides the field", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(onSuccess: (_) async {}, authenticator: unusedAuth),
      ),
    );

    TextField passwordField() =>
        tester.widgetList<TextField>(find.byType(TextField)).elementAt(1);
    expect(passwordField().obscureText, isTrue);

    await tester.tap(find.byTooltip("Tampilkan password"));
    await tester.pump();
    expect(passwordField().obscureText, isFalse);
    expect(find.byTooltip("Sembunyikan password"), findsOneWidget);

    await tester.tap(find.byTooltip("Sembunyikan password"));
    await tester.pump();
    expect(passwordField().obscureText, isTrue);
  });

  testWidgets("register layout scrolls without overflow on a narrow phone", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(onSuccess: (_) async {}, authenticator: unusedAuth),
      ),
    );
    await tester.ensureVisible(find.text("Daftar"));
    await tester.tap(find.text("Daftar"));
    await tester.pumpAndSettle();

    expect(find.text("Ulangi password"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("register requires a name before submitting", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(onSuccess: (_) async {}, authenticator: unusedAuth),
      ),
    );

    await tester.tap(find.text("Daftar"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, "Daftar"));
    await tester.tap(find.widgetWithText(FilledButton, "Daftar"));
    await tester.pumpAndSettle();

    expect(find.text("Nama wajib diisi."), findsOneWidget);
  });

  testWidgets("footer link switches register back to login", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(onSuccess: (_) async {}, authenticator: unusedAuth),
      ),
    );

    await tester.tap(find.text("Daftar"));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(4));
    expect(find.text("Sudah punya akun?"), findsOneWidget);

    await tester.ensureVisible(find.text("Masuk"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Masuk"));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text("Belum punya akun?"), findsOneWidget);
    expect(find.text("TEMUKAN BACAANMU"), findsOneWidget);
    expect(find.widgetWithText(FilledButton, "Masuk"), findsOneWidget);
  });
}
