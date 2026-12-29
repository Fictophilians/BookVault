import "package:bookvault/models/book_filter.dart";
import "package:bookvault/theme.dart";
import "package:bookvault/widgets/catalog_filter_bar.dart";
import "package:bookvault/widgets/catalog_filter_sheet.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("CatalogFilterBar toggles availability, genre, badge, and reset", (
    tester,
  ) async {
    var current = BookFilter.empty;
    var sheetOpened = 0;
    var resets = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: CatalogFilterBar(
                filter: current,
                genres: const ["Fantasi", "Novel"],
                onOpenSheet: () => sheetOpened++,
                onFilterChanged: (next) => setState(() => current = next),
                onReset: () {
                  resets++;
                  setState(() => current = BookFilter.empty);
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Filter"), findsOneWidget);
    expect(find.text("Reset"), findsNothing);

    await tester.tap(find.text("Filter"));
    expect(sheetOpened, 1);

    await tester.tap(find.text("Tersedia"));
    await tester.pumpAndSettle();
    expect(current.availableOnly, isTrue);
    expect(find.text("1"), findsOneWidget);

    await tester.tap(find.text("Novel"));
    await tester.pumpAndSettle();
    expect(current.genre, "Novel");
    expect(find.text("2"), findsOneWidget);

    // Tapping the selected genre again clears it.
    await tester.tap(find.text("Novel"));
    await tester.pumpAndSettle();
    expect(current.genre, isNull);
    expect(find.text("1"), findsOneWidget);

    await tester.ensureVisible(find.text("Reset"));
    await tester.tap(find.text("Reset"));
    await tester.pumpAndSettle();
    expect(resets, 1);
    expect(current, BookFilter.empty);
    expect(find.text("Reset"), findsNothing);
  });

  testWidgets("CatalogFilterSheet edits, resets, and applies filter options", (
    tester,
  ) async {
    BookFilter? applied;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async {
                  applied = await CatalogFilterSheet.show(
                    context,
                    initialFilter: const BookFilter(genre: "Novel"),
                    genres: const ["Fantasi", "Novel"],
                  );
                },
                child: const Text("Buka filter"),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("Buka filter"));
    await tester.pumpAndSettle();

    expect(find.text("Filter & Urutkan"), findsOneWidget);
    await tester.tap(find.text("Hanya buku tersedia"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Fantasi"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text("Terbaru"));
    await tester.tap(find.text("Terbaru"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text("Terapkan"));
    await tester.tap(find.text("Terapkan"));
    await tester.pumpAndSettle();

    expect(
      applied,
      const BookFilter(
        genre: "Fantasi",
        availableOnly: true,
        sort: BookSort.newest,
      ),
    );
  });

  testWidgets("CatalogFilterBar fits narrow 320px screen without overflow", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: CatalogFilterBar(
              filter: const BookFilter(
                genre: "Pengembangan Diri",
                availableOnly: true,
                sort: BookSort.availableDesc,
              ),
              genres: const ["Fantasi", "Novel", "Pengembangan Diri"],
              onOpenSheet: () {},
              onFilterChanged: (_) {},
              onReset: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
