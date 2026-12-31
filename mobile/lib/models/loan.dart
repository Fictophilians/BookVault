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

  static const int finePerDayRupiah = 1000;
  static const int maxTotalLoanDays = 14;
  // Tolerance keeps a 14-day span from drifting false by sub-minute clock skew.
  static const Duration _renewedThreshold = Duration(
    days: maxTotalLoanDays,
    minutes: -1,
  );

  bool get isActive => returnedAt == null;

  bool get isRenewed => dueAt.difference(borrowedAt) >= _renewedThreshold;

  bool isOverdueAt(DateTime now) => isActive && now.isAfter(dueAt);

  /// Matches the backend rule: Rp1.000 per started day past `dueAt`.
  int lateDaysAt(DateTime now) {
    if (!isOverdueAt(now)) return 0;
    final lateMs = now.difference(dueAt).inMilliseconds;
    return (lateMs / Duration.millisecondsPerDay).ceil();
  }

  int runningFineAt(DateTime now) => lateDaysAt(now) * finePerDayRupiah;

  bool canRenewAt(DateTime now) => isActive && !isOverdueAt(now) && !isRenewed;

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
