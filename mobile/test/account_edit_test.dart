import "package:bookvault/pages/profile_page.dart";
import "package:bookvault/services/api_client.dart";
import "package:bookvault/widgets/change_password_dialog.dart";
import "package:bookvault/widgets/edit_name_dialog.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("EditNameDialog validates empty name and saves trimmed name", (
    tester,
  ) async {
    String? savedName;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditNameDialog(
            initialName: "Adi",
            onSave: (name) async => savedName = name,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), "   ");
    await tester.tap(find.text("Simpan"));
    await tester.pumpAndSettle();
    expect(find.text("Nama wajib diisi."), findsOneWidget);
    expect(savedName, isNull);

    await tester.enterText(find.byType(TextField), "  Adi Nugroho  ");
    await tester.tap(find.text("Simpan"));
    await tester.pumpAndSettle();
    expect(savedName, "Adi Nugroho");
  });

  testWidgets(
    "ChangePasswordDialog validates rules, toggles visibility, and surfaces errors",
    (tester) async {
      String? savedCurrent;
      String? savedNew;
      var shouldFail = true;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChangePasswordDialog(
              onSave: ({required currentPassword, required newPassword}) async {
                if (shouldFail) {
                  throw ApiException("Password saat ini salah.");
                }
                savedCurrent = currentPassword;
                savedNew = newPassword;
              },
            ),
          ),
        ),
      );

      final fields = find.byType(TextField);
      await tester.tap(find.text("Simpan"));
      await tester.pumpAndSettle();
      expect(find.text("Password saat ini wajib diisi."), findsOneWidget);

      await tester.enterText(fields.at(0), "password-lama");
      await tester.enterText(fields.at(1), "123");
      await tester.tap(find.text("Simpan"));
      await tester.pumpAndSettle();
      expect(find.text("Password baru minimal 8 karakter."), findsOneWidget);

      await tester.enterText(fields.at(1), "password-lama");
      await tester.enterText(fields.at(2), "password-lama");
      await tester.tap(find.text("Simpan"));
      await tester.pumpAndSettle();
      expect(
        find.text("Password baru harus berbeda dari password saat ini."),
        findsOneWidget,
      );

      await tester.enterText(fields.at(1), "password-baru-1");
      await tester.enterText(fields.at(2), "password-beda");
      await tester.tap(find.text("Simpan"));
      await tester.pumpAndSettle();
      expect(
        find.text("Konfirmasi password baru tidak cocok."),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip("Tampilkan password baru"));
      await tester.pump();
      expect(
        tester.widget<TextField>(fields.at(1)).obscureText,
        isFalse,
      );

      await tester.enterText(fields.at(2), "password-baru-1");
      await tester.tap(find.text("Simpan"));
      await tester.pumpAndSettle();
      expect(find.text("Password saat ini salah."), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text("Simpan"));
      await tester.pumpAndSettle();
      expect(savedCurrent, "password-lama");
      expect(savedNew, "password-baru-1");
    },
  );

  testWidgets("ProfileTab hides account edit actions for guests and shows for members", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileTab(
            isLoggedIn: false,
            userName: null,
            userEmail: null,
            isAdmin: false,
            activeCount: 0,
            overdueCount: 0,
            returnedCount: 0,
            loansLoading: false,
            onOpenLoans: () {},
            onEditName: () {},
            onChangePassword: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Ubah nama"), findsNothing);
    expect(find.text("Ganti password"), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileTab(
            isLoggedIn: true,
            userName: "Adi",
            userEmail: "adi@example.com",
            isAdmin: false,
            activeCount: 1,
            overdueCount: 0,
            returnedCount: 2,
            loansLoading: false,
            onOpenLoans: () {},
            onEditName: () {},
            onChangePassword: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text("Ubah nama"), 200);
    expect(find.text("Ubah nama"), findsOneWidget);
    await tester.scrollUntilVisible(find.text("Ganti password"), 200);
    expect(find.text("Ganti password"), findsOneWidget);
  });
}
