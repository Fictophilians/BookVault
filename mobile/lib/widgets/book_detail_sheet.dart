import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../models/book.dart";
import "../theme.dart";
import "availability_badge.dart";
import "book_cover.dart";
import "section_label.dart";

/// Editorial bottom sheet showing full untruncated book metadata, stock
/// availability, loan rules, and a borrow call to action.
class BookDetailSheet extends StatelessWidget {
  const BookDetailSheet({
    super.key,
    required this.book,
    this.onBorrowTap,
    this.isBorrowed = false,
    this.onOpenLoans,
    this.isBookmarked = false,
    this.onBookmarkTap,
  });

  final Book book;
  final VoidCallback? onBorrowTap;
  final bool isBorrowed;
  final VoidCallback? onOpenLoans;
  final bool isBookmarked;
  final VoidCallback? onBookmarkTap;

  static Future<void> show(
    BuildContext context, {
    required Book book,
    VoidCallback? onBorrowTap,
    bool isBorrowed = false,
    VoidCallback? onOpenLoans,
    bool isBookmarked = false,
    VoidCallback? onBookmarkTap,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => BookDetailSheet(
        book: book,
        isBorrowed: isBorrowed,
        isBookmarked: isBookmarked,
        onBookmarkTap: onBookmarkTap == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                onBookmarkTap();
              },
        onBorrowTap: onBorrowTap == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                onBorrowTap();
              },
        onOpenLoans: onOpenLoans == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                onOpenLoans();
              },
      ),
    );
  }

  Future<void> _copyInfo(BuildContext context) async {
    final info = "${book.title} — ${book.author} (${book.genre})";
    await Clipboard.setData(ClipboardData(text: info));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text("Info buku disalin.")));
  }

  @override
  Widget build(BuildContext context) {
    final activeLoans = (book.copiesTotal - book.availableCopies).clamp(
      0,
      book.copiesTotal,
    );
    final narrow = MediaQuery.sizeOf(context).width < 360;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCover(
                  title: book.title,
                  genre: book.genre,
                  width: narrow ? 76 : 92,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: BookVaultColors.paper,
                              border: Border.all(color: BookVaultColors.border),
                              borderRadius: BorderRadius.circular(
                                BookVaultRadii.pill,
                              ),
                            ),
                            child: Text(
                              book.genre.toUpperCase(),
                              style: bookVaultMono(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                                color: BookVaultColors.muted,
                              ),
                            ),
                          ),
                          AvailabilityBadge(
                            availableCopies: book.availableCopies,
                          ),
                          if (isBorrowed)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: BookVaultColors.accentSoft,
                                border: Border.all(
                                  color: BookVaultColors.primary,
                                ),
                                borderRadius: BorderRadius.circular(
                                  BookVaultRadii.pill,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline,
                                    size: 13,
                                    color: BookVaultColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "SEDANG DIPINJAM",
                                    style: bookVaultMono(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.7,
                                      color: BookVaultColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Semantics(
                        header: true,
                        child: Text(
                          book.title,
                          style: bookVaultSerif(
                            fontSize: narrow ? 20 : 23,
                            fontWeight: FontWeight.w700,
                            height: 1.18,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        book.author,
                        style: const TextStyle(
                          color: BookVaultColors.muted,
                          fontSize: 14.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const SectionLabel(label: "Stok Koleksi"),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: BookVaultColors.surface,
                border: Border.all(color: BookVaultColors.border),
                borderRadius: BorderRadius.circular(BookVaultRadii.card),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _StockStat(
                      value: "${book.availableCopies}",
                      label: "Tersedia",
                      valueColor: book.isAvailable
                          ? BookVaultColors.primary
                          : BookVaultColors.danger,
                    ),
                  ),
                  Expanded(
                    child: _StockStat(
                      value: "$activeLoans",
                      label: "Dipinjam",
                      valueColor: BookVaultColors.ink,
                    ),
                  ),
                  Expanded(
                    child: _StockStat(
                      value: "${book.copiesTotal}",
                      label: "Total",
                      valueColor: BookVaultColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel(label: "Aturan Pinjam"),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: BookVaultColors.surface,
                border: Border.all(color: BookVaultColors.border),
                borderRadius: BorderRadius.circular(BookVaultRadii.card),
              ),
              child: const Column(
                children: [
                  _DetailRuleRow(
                    icon: Icons.date_range_outlined,
                    text: "Tenggat kembali 7 hari",
                  ),
                  SizedBox(height: 10),
                  _DetailRuleRow(
                    icon: Icons.layers_outlined,
                    text: "Maksimal 3 pinjaman aktif",
                  ),
                  SizedBox(height: 10),
                  _DetailRuleRow(
                    icon: Icons.payments_outlined,
                    text: "Denda Rp1.000 per hari telat",
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (isBorrowed)
              FilledButton.icon(
                onPressed: onOpenLoans,
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: const Text("Lihat di Pinjaman"),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              )
            else if (onBorrowTap != null)
              FilledButton(
                onPressed: book.isAvailable ? onBorrowTap : null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(
                  book.isAvailable ? "Pinjam buku ini" : "Stok sedang habis",
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (onBookmarkTap != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onBookmarkTap,
                      icon: Icon(
                        isBookmarked
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        size: 18,
                      ),
                      label: Text(isBookmarked ? "Tersimpan" : "Simpan"),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        foregroundColor: isBookmarked
                            ? BookVaultColors.primary
                            : null,
                        side: isBookmarked
                            ? const BorderSide(color: BookVaultColors.primary)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _copyInfo(context),
                    icon: const Icon(Icons.copy_outlined, size: 18),
                    label: const Text("Salin info"),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text("Tutup"),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockStat extends StatelessWidget {
  const _StockStat({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: bookVaultDisplay(fontSize: 24, color: valueColor, height: 1),
        ),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: bookVaultMono(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
            color: BookVaultColors.muted,
          ),
        ),
      ],
    );
  }
}

class _DetailRuleRow extends StatelessWidget {
  const _DetailRuleRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: BookVaultColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
