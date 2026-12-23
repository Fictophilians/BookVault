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
      availableCopies: (json["availableCopies"] as num?)?.toInt() ?? copiesTotal,
    );
  }
}
