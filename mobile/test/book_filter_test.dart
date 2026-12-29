import "package:bookvault/models/book_filter.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("empty filter has zero active count and omits query params", () {
    const filter = BookFilter.empty;
    expect(filter.hasActiveFilters, isFalse);
    expect(filter.activeFilterCount, 0);
    expect(filter.toQueryParameters(), isEmpty);
  });

  test("activeFilterCount counts genre, availability, and non-default sort", () {
    const filter = BookFilter(
      genre: "Novel",
      availableOnly: true,
      sort: BookSort.newest,
    );
    expect(filter.hasActiveFilters, isTrue);
    expect(filter.activeFilterCount, 3);
    expect(filter.toQueryParameters(), {
      "genre": "Novel",
      "available": "true",
      "sort": "newest",
    });
  });

  test("copyWith clears genre when clearGenre is true", () {
    const initial = BookFilter(genre: "Fantasi", availableOnly: true);
    final cleared = initial.copyWith(clearGenre: true);
    expect(cleared.genre, isNull);
    expect(cleared.availableOnly, isTrue);
    expect(cleared.activeFilterCount, 1);
  });

  test("treats whitespace-only genre as empty and supports value equality", () {
    const a = BookFilter(genre: "  ");
    const b = BookFilter.empty;
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a.toQueryParameters(), isEmpty);
  });

  test("BookSort exposes expected API values and Indonesian labels", () {
    expect(BookSort.values.map((s) => s.apiValue), [
      "title_asc",
      "title_desc",
      "available_desc",
      "newest",
    ]);
    expect(BookSort.newest.label, "Terbaru");
  });
}
