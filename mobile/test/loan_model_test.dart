import "package:bookvault/models/loan.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  final borrowedAt = DateTime.utc(2026, 12, 1, 8);
  final dueAt = borrowedAt.add(const Duration(days: 7));

  Loan makeLoan({DateTime? customDueAt, DateTime? returnedAt}) {
    return Loan(
      id: "loan-1",
      bookId: "book-1",
      userId: "user-1",
      borrowedAt: borrowedAt,
      dueAt: customDueAt ?? dueAt,
      returnedAt: returnedAt,
    );
  }

  test("returns zero overdue days and fine before or at dueAt", () {
    final loan = makeLoan();
    expect(loan.isOverdueAt(dueAt.subtract(const Duration(minutes: 1))), isFalse);
    expect(loan.lateDaysAt(dueAt), 0);
    expect(loan.runningFineAt(dueAt), 0);
    expect(loan.canRenewAt(dueAt), isTrue);
  });

  test("counts one started late day and Rp1000 fine even at 1 minute late", () {
    final loan = makeLoan();
    final now = dueAt.add(const Duration(minutes: 1));
    expect(loan.isOverdueAt(now), isTrue);
    expect(loan.lateDaysAt(now), 1);
    expect(loan.runningFineAt(now), 1000);
    expect(loan.canRenewAt(now), isFalse);
  });

  test("rounds up partial days past 24 hours", () {
    final loan = makeLoan();
    final now = dueAt.add(const Duration(hours: 25));
    expect(loan.lateDaysAt(now), 2);
    expect(loan.runningFineAt(now), 2000);
  });

  test("returned loans are never overdue and cannot be renewed", () {
    final loan = makeLoan(returnedAt: dueAt.add(const Duration(days: 2)));
    final now = dueAt.add(const Duration(days: 5));
    expect(loan.isOverdueAt(now), isFalse);
    expect(loan.lateDaysAt(now), 0);
    expect(loan.runningFineAt(now), 0);
    expect(loan.canRenewAt(now), isFalse);
  });

  test("detects renewed loans by 14-day total span", () {
    final renewed = makeLoan(customDueAt: borrowedAt.add(const Duration(days: 14)));
    expect(renewed.isRenewed, isTrue);
    expect(renewed.canRenewAt(dueAt), isFalse);

    final renewedSkew = makeLoan(
      customDueAt: borrowedAt.add(const Duration(days: 14, seconds: -30)),
    );
    expect(renewedSkew.isRenewed, isTrue);
    expect(renewedSkew.canRenewAt(dueAt), isFalse);

    final fresh = makeLoan();
    expect(fresh.isRenewed, isFalse);
    expect(fresh.canRenewAt(dueAt.subtract(const Duration(days: 1))), isTrue);
  });
}
