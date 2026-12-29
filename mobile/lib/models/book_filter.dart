/// Supported sort orders for `GET /api/books`.
enum BookSort {
  titleAsc("title_asc", "Judul A–Z"),
  titleDesc("title_desc", "Judul Z–A"),
  availableDesc("available_desc", "Stok terbanyak"),
  newest("newest", "Terbaru");

  const BookSort(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Immutable filter and sort options for the catalog feed.
class BookFilter {
  const BookFilter({
    this.genre,
    this.availableOnly = false,
    this.sort = BookSort.titleAsc,
  });

  static const empty = BookFilter();

  final String? genre;
  final bool availableOnly;
  final BookSort sort;

  String? get normalizedGenre {
    final trimmed = genre?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  int get activeFilterCount {
    var count = 0;
    if (normalizedGenre != null) count++;
    if (availableOnly) count++;
    if (sort != BookSort.titleAsc) count++;
    return count;
  }

  bool get hasActiveFilters => activeFilterCount > 0;

  BookFilter copyWith({
    String? genre,
    bool clearGenre = false,
    bool? availableOnly,
    BookSort? sort,
  }) {
    return BookFilter(
      genre: clearGenre ? null : (genre ?? this.genre),
      availableOnly: availableOnly ?? this.availableOnly,
      sort: sort ?? this.sort,
    );
  }

  /// Serializes only non-default parameters so URLs stay minimal and match
  /// the legacy un-filtered `GET /api/books` contract.
  Map<String, String> toQueryParameters() {
    final params = <String, String>{};
    final g = normalizedGenre;
    if (g != null) params["genre"] = g;
    if (availableOnly) params["available"] = "true";
    if (sort != BookSort.titleAsc) params["sort"] = sort.apiValue;
    return params;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BookFilter &&
        other.normalizedGenre == normalizedGenre &&
        other.availableOnly == availableOnly &&
        other.sort == sort;
  }

  @override
  int get hashCode => Object.hash(normalizedGenre, availableOnly, sort);
}
