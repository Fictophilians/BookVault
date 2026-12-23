import "package:bookvault/main.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  testWidgets("shows the BookVault placeholder shell", (tester) async {
    await tester.pumpWidget(const BookVaultApp());
    expect(find.text("BookVault"), findsOneWidget);
  });
}
