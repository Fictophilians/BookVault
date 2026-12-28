class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.genre,
    required this.copiesTotal,
    required this.availableCopies,
  });

  final String id;
  final String title;
  final String author;
  final String genre;
  final int copiesTotal;
  final int availableCopies;

  bool get isAvailable => availableCopies > 0;

  factory Book.fromJson(Map<String, dynamic> json) {
    final copiesTotal = (json["copiesTotal"] as num?)?.toInt() ?? 0;
    return Book(
      id: json["id"]?.toString() ?? "",
      title: json["title"]?.toString() ?? "",
      author: json["author"]?.toString() ?? "",
      genre: json["genre"]?.toString() ?? "",
      copiesTotal: copiesTotal,
      availableCopies:
          (json["availableCopies"] as num?)?.toInt() ?? copiesTotal,
    );
  }
}

/// One page of the catalog plus its paging metadata (members only).
class PagedBooks {
  const PagedBooks({
    required this.books,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final List<Book> books;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  factory PagedBooks.fromJson(Map<String, dynamic> json) {
    final rawBooks = json["books"] as List<dynamic>? ?? const [];
    return PagedBooks(
      books: rawBooks
          .map((item) => Book.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      page: (json["page"] as num?)?.toInt() ?? 1,
      limit: (json["limit"] as num?)?.toInt() ?? 12,
      total: (json["total"] as num?)?.toInt() ?? rawBooks.length,
      totalPages: (json["totalPages"] as num?)?.toInt() ?? 1,
    );
  }
}
