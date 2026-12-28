class Loan {
  const Loan({
    required this.id,
    required this.bookId,
    required this.userId,
    required this.borrowedAt,
    required this.dueAt,
    this.returnedAt,
    this.fineAmount,
    this.bookTitle = "",
    this.bookAuthor = "",
    this.borrowerName = "",
    this.borrowerEmail = "",
  });

  final String id;
  final String bookId;
  final String userId;
  final DateTime borrowedAt;
  final DateTime dueAt;
  final DateTime? returnedAt;
  final int? fineAmount;
  final String bookTitle;
  final String bookAuthor;
  final String borrowerName;
  final String borrowerEmail;

  bool get isActive => returnedAt == null;

  int daysUntilDue(DateTime now) => dueAt.difference(now).inDays;

  factory Loan.fromJson(Map<String, dynamic> json) {
    final book = json["book"] as Map<String, dynamic>? ?? const {};
    return Loan(
      id: json["id"]?.toString() ?? "",
      bookId: json["bookId"]?.toString() ?? "",
      userId: json["userId"]?.toString() ?? "",
      borrowedAt: DateTime.tryParse(json["borrowedAt"]?.toString() ?? "") ?? DateTime.now(),
      dueAt: DateTime.tryParse(json["dueAt"]?.toString() ?? "") ?? DateTime.now(),
      returnedAt: json["returnedAt"] == null
          ? null
          : DateTime.tryParse(json["returnedAt"].toString()),
      fineAmount: (json["fineAmount"] as num?)?.toInt(),
      bookTitle: book["title"]?.toString() ?? "",
      bookAuthor: book["author"]?.toString() ?? "",
      borrowerName: (json["user"] as Map<String, dynamic>?)?["name"]?.toString() ?? "",
      borrowerEmail: (json["user"] as Map<String, dynamic>?)?["email"]?.toString() ?? "",
    );
  }
}
