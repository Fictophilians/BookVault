import "package:bookvault/models/admin_stats.dart";
import "package:bookvault/widgets/admin_stats_banner.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("AdminStatsBanner shows totals and overdue alert icon", (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: AdminStatsBanner(
              stats: AdminStats(
                totalBooks: 30,
                totalCopies: 64,
                availableCopies: 58,
                activeLoans: 6,
                overdueLoans: 2,
                totalFines: 5000,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("30"), findsOneWidget);
    expect(find.text("58/64"), findsOneWidget);
    expect(find.text("6"), findsOneWidget);
    expect(find.text("2"), findsOneWidget);
    expect(find.text("Rp5.000"), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });

  testWidgets("AdminStatsBanner handles null stats and narrow 320px width", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: AdminStatsBanner(stats: null, isLoading: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("—"), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });

  testWidgets("AdminStatsBanner uses horizontal scroll on narrow and row on wide", (
    tester,
  ) async {
    const stats = AdminStats(
      totalBooks: 12,
      totalCopies: 30,
      availableCopies: 24,
      activeLoans: 6,
      overdueLoans: 0,
      totalFines: 0,
    );

    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: AdminStatsBanner(stats: stats),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(800, 600);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(24),
            child: AdminStatsBanner(stats: stats),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
