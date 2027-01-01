import "package:flutter/material.dart";
import "package:intl/intl.dart";

import "../models/loan.dart";
import "../theme.dart";

const _spineColors = [
  BookVaultColors.spineNovel,
  BookVaultColors.spineHistory,
  BookVaultColors.spineSelf,
  BookVaultColors.spineFantasy,
  BookVaultColors.spineMystery,
  BookVaultColors.spineGold,
];

String _monogram(String title) {
  return title
      .split(RegExp(r"\s+"))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();
}

Color _spineFor(String title) {
  final seed = title.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
  return _spineColors[seed % _spineColors.length];
}

/// Breathable loan card for admins featuring a book monogram, explicit status
/// pill (color + icon + text), borrower metadata, dates, and running fine.
class AdminLoanTile extends StatelessWidget {
  const AdminLoanTile({
    super.key,
    required this.loan,
    required this.now,
    this.onForceReturn,
  });

  final Loan loan;
  final DateTime now;
  final VoidCallback? onForceReturn;

  @override
  Widget build(BuildContext context) {
    final title = loan.bookTitle.isEmpty ? "Buku" : loan.bookTitle;
    final overdue = loan.isOverdueAt(now);
    final returned = loan.returnedAt != null;
    final fine = loan.fineAmount ?? 0;

    final Color statusColor;
    final IconData statusIcon;
    final String statusText;
    if (returned) {
      statusColor = fine > 0
          ? BookVaultColors.warning
          : BookVaultColors.success;
      statusIcon = fine > 0
          ? Icons.receipt_long_outlined
          : Icons.check_circle_outline;
      statusText = fine > 0 ? "Selesai · Denda Rp$fine" : "Selesai";
    } else if (overdue) {
      statusColor = BookVaultColors.danger;
      statusIcon = Icons.warning_amber_rounded;
      statusText = "Telat ${loan.lateDaysAt(now)} hari";
    } else {
      statusColor = BookVaultColors.primary;
      statusIcon = Icons.schedule;
      statusText = "Batas ${DateFormat("d MMM yyyy").format(loan.dueAt)}";
    }

    final borrowerLabel = loan.borrowerName.isEmpty
        ? loan.borrowerEmail
        : (loan.borrowerEmail.isEmpty
              ? loan.borrowerName
              : "${loan.borrowerName} · ${loan.borrowerEmail}");

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(
          color: overdue ? BookVaultColors.warning : BookVaultColors.border,
          width: overdue ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 62,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: _spineFor(title),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 5,
                      child: ColoredBox(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    Center(
                      child: ExcludeSemantics(
                        child: Text(
                          _monogram(title),
                          style: bookVaultSerif(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: BookVaultColors.surface,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: bookVaultSerif(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    if (borrowerLabel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.person_outline,
                            size: 14,
                            color: BookVaultColors.muted,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              borrowerLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: BookVaultColors.muted,
                                fontSize: 12.5,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(
                              BookVaultRadii.pill,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(statusIcon, size: 13, color: statusColor),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  statusText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: bookVaultMono(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (overdue)
                          Text(
                            "Denda ≈ Rp${loan.runningFineAt(now)}",
                            style: const TextStyle(
                              color: BookVaultColors.warning,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Pinjam ${DateFormat("d MMM").format(loan.borrowedAt)} · Batas ${DateFormat("d MMM yyyy").format(loan.dueAt)}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: bookVaultMono(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: BookVaultColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (loan.isActive && onForceReturn != null) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: BookVaultColors.border),
            const SizedBox(height: 10),
            if (overdue)
              FilledButton.icon(
                onPressed: onForceReturn,
                icon: const Icon(Icons.assignment_return_outlined, size: 18),
                label: const Text("Kembalikan paksa"),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: onForceReturn,
                icon: const Icon(Icons.assignment_return_outlined, size: 18),
                label: const Text("Kembalikan paksa"),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
