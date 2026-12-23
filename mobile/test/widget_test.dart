import "package:bookvault/main.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("shows the catalog with an empty state when there are no books", (tester) async {
    await tester.pumpWidget(
      BookVaultApp(booksFetcher: (search) async => []),
    );
    await tester.pumpAndSettle();

    expect(find.text("Katalog Buku"), findsOneWidget);
    expect(find.text("Tidak ada buku yang cocok"), findsOneWidget);
  });
}
