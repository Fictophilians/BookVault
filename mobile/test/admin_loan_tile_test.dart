import "package:bookvault/models/loan.dart";
import "package:bookvault/widgets/admin_loan_tile.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("AdminLoanTile shows overdue pill, running fine, and force-return CTA", (
    tester,
  ) async {
    final now = DateTime(2027, 1, 10, 12);
    final loan = Loan(
      id: "l1",
      bookId: "b1",
      userId: "u1",
      borrowedAt: now.subtract(const Duration(days: 10)),
      dueAt: now.subtract(const Duration(days: 3)),
      bookTitle: "Bumi Manusia",
      borrowerName: "Adi",
      borrowerEmail: "adi@example.com",
    );
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: AdminLoanTile(
              loan: loan,
              now: now,
              onForceReturn: () => tapped = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Bumi Manusia"), findsOneWidget);
    expect(find.text("Adi · adi@example.com"), findsOneWidget);
    expect(find.text("Telat 3 hari"), findsOneWidget);
    expect(find.text("Denda ≈ Rp3000"), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Kembalikan paksa"));
    expect(tapped, isTrue);
  });

  testWidgets("AdminLoanTile renders returned loan without action button", (
    tester,
  ) async {
    final now = DateTime(2027, 1, 10, 12);
    final loan = Loan(
      id: "l2",
      bookId: "b2",
      userId: "u2",
      borrowedAt: now.subtract(const Duration(days: 10)),
      dueAt: now.subtract(const Duration(days: 3)),
      returnedAt: now.subtract(const Duration(days: 1)),
      fineAmount: 2000,
      bookTitle: "Pulang",
      borrowerName: "Budi",
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: AdminLoanTile(loan: loan, now: now),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Selesai · Denda Rp2000"), findsOneWidget);
    expect(find.text("Kembalikan paksa"), findsNothing);
  });
}
