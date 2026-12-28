import "package:bookvault/pages/login_page.dart";
import "package:bookvault/widgets/brand_mark.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("BrandMark exposes one BookVault semantics label and wordmark", (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BrandMark(markSize: 48, wordmarkSize: 24)),
      ),
    );

    expect(find.bySemanticsLabel("BookVault"), findsOneWidget);
    expect(find.text("BookVault"), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      "assets/brand/bookvault-mark-1024.png",
    );
  });

  testWidgets("BrandMark can hide the wordmark and use the reversed mark", (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: Color(0xFF0F766E),
          body: BrandMark(
            markSize: 48,
            showWordmark: false,
            variant: BrandMarkVariant.onTeal,
          ),
        ),
      ),
    );

    expect(find.text("BookVault"), findsNothing);
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      "assets/brand/bookvault-mark-paper-1024.png",
    );
  });

  testWidgets("LoginPage shows the BookVault brand above the form", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(onSuccess: (_) async {}),
      ),
    );

    expect(find.byType(BrandMark), findsOneWidget);
    expect(find.text("BookVault"), findsOneWidget);
    expect(find.text("TEMUKAN BACAANMU"), findsOneWidget);
    expect(find.text("Selamat datang kembali"), findsOneWidget);
    expect(find.widgetWithText(FilledButton, "Masuk"), findsOneWidget);
    expect(find.text("Daftar"), findsOneWidget);
  });
}
