import "package:bookvault/theme.dart";
import "package:bookvault/widgets/book_cover.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("BookCover renders 2:3 ratio and two-letter initials", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: const Scaffold(
          body: Center(
            child: BookCover(
              title: "Laskar Pelangi",
              genre: "Novel",
              width: 100,
            ),
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byType(BookCover));
    expect(size.width, 100);
    expect(size.height, 150);
    expect(find.text("LP"), findsOneWidget);
  });

  testWidgets("BookCover falls back to spineGold for unknown genres", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildBookVaultTheme(),
        home: const Scaffold(
          body: Center(
            child: BookCover(
              title: "Sains",
              genre: "Ensiklopedia",
              width: 80,
            ),
          ),
        ),
      ),
    );

    final container = tester.widget<Container>(
      find.descendant(
        of: find.byType(BookCover),
        matching: find.byType(Container),
      ).first,
    );
    final decoration = container.decoration as BoxDecoration;
    expect(decoration.color, BookVaultColors.spineGold);
    expect(find.text("S"), findsOneWidget);
  });
}
