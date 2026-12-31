/// Summary totals returned by `GET /api/admin/stats`.
class AdminStats {
  const AdminStats({
    required this.totalBooks,
    required this.totalCopies,
    required this.availableCopies,
    required this.activeLoans,
    required this.overdueLoans,
    required this.totalFines,
  });

  final int totalBooks;
  final int totalCopies;
  final int availableCopies;
  final int activeLoans;
  final int overdueLoans;
  final int totalFines;

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    int readInt(String key) => (json[key] as num?)?.toInt() ?? 0;
    return AdminStats(
      totalBooks: readInt("totalBooks"),
      totalCopies: readInt("totalCopies"),
      availableCopies: readInt("availableCopies"),
      activeLoans: readInt("activeLoans"),
      overdueLoans: readInt("overdueLoans"),
      totalFines: readInt("totalFines"),
    );
  }
}
