import "package:bookvault/main.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

import "support/fake_token_storage.dart";

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("shows the catalog with an empty state when there are no books", (tester) async {
    await tester.pumpWidget(
      BookVaultApp(
        booksFetcher: (search) async => [],
        tokenStorage: FakeTokenStorage(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jelajahi katalog dulu"));
    await tester.pumpAndSettle();

    expect(find.text("MAU BACA APA HARI INI?"), findsOneWidget);
    expect(find.text("KATALOG BUKU"), findsOneWidget);
    expect(find.text("Tidak ada buku yang cocok"), findsOneWidget);
  });
}
