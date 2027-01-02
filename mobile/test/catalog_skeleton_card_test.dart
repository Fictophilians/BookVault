import "package:bookvault/widgets/catalog_skeleton_card.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  testWidgets("CatalogSkeletonCard renders semantic label and fits grid cell", (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 165,
            height: 336,
            child: CatalogSkeletonCard(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.bySemanticsLabel("Memuat buku"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("CatalogSkeletonCard stops pulsing when animations are disabled", (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SizedBox(
              width: 165,
              height: 336,
              child: CatalogSkeletonCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CatalogSkeletonCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
