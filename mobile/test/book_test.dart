import "package:bookvault/models/book.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("Book.fromJson parses API fields and defaults availableCopies", () {
    final book = Book.fromJson({
      "id": "book-1",
      "title": "Laskar Pelangi",
      "author": "Andrea Hirata",
      "genre": "Novel",
      "copiesTotal": 3,
    });

    expect(book.title, "Laskar Pelangi");
    expect(book.copiesTotal, 3);
    expect(book.availableCopies, 3);
    expect(book.isAvailable, isTrue);
  });

  test("Book.fromJson respects an explicit availableCopies of zero", () {
    final book = Book.fromJson({
      "id": "book-2",
      "title": "Sapiens",
      "author": "Yuval Noah Harari",
      "genre": "Sejarah",
      "copiesTotal": 1,
      "availableCopies": 0,
    });

    expect(book.availableCopies, 0);
    expect(book.isAvailable, isFalse);
  });
}
