import "package:bookvault/models/app_user.dart";
import "package:bookvault/pages/login_page.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("register mode submits name, email, and password and returns the token", (tester) async {
    String? capturedToken;
    Map<String, Object?>? capturedArgs;

    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          onSuccess: (session) async {
            capturedToken = session.token;
          },
          authenticator: ({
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
              user: AppUser(id: "u1", name: name, email: email, role: "STUDENT"),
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
    await tester.tap(find.widgetWithText(FilledButton, "Buat akun"));
    await tester.pumpAndSettle();

    expect(capturedArgs, {
      "isRegister": true,
      "name": "Adi",
      "email": "adi@example.com",
      "password": "rahasia123",
    });
    expect(capturedToken, "fake-token");
  });

  testWidgets("shows a validation error for a short register password", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          onSuccess: (_) async {},
          authenticator: (
              {required bool isRegister,
              required String name,
              required String email,
              required String password}) async =>
              AuthSession(
                token: "unused",
                user: AppUser(id: "u1", name: name, email: email, role: "STUDENT"),
              ),
        ),
      ),
    );

    await tester.tap(find.text("Daftar"));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), "Adi");
    await tester.enterText(fields.at(1), "adi@example.com");
    await tester.enterText(fields.at(2), "short");
    await tester.tap(find.widgetWithText(FilledButton, "Buat akun"));
    await tester.pumpAndSettle();

    expect(find.text("Password minimal 8 karakter."), findsOneWidget);
  });
}
