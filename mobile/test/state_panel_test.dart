import "package:bookvault/widgets/state_panel.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  testWidgets("StatePanel shows icon, title, message, and action", (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatePanel(
            icon: Icons.cloud_off_outlined,
            title: "Katalog tidak bisa dimuat",
            message: "Coba lagi sebentar.",
            action: FilledButton(
              onPressed: () => tapped = true,
              child: const Text("Coba lagi"),
            ),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    expect(find.text("Katalog tidak bisa dimuat"), findsOneWidget);
    expect(find.text("Coba lagi sebentar."), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Coba lagi"));
    expect(tapped, isTrue);
  });

  testWidgets("StatePanel hides the action when none is provided", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatePanel(
            icon: Icons.menu_book_outlined,
            title: "Belum ada pinjaman",
            message: "Pinjam buku dari katalog untuk mulai membaca.",
          ),
        ),
      ),
    );

    expect(find.byType(ButtonStyleButton), findsNothing);
  });
}
