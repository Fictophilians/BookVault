import "package:flutter/material.dart";

import "../models/book.dart";
import "../theme.dart";
import "availability_badge.dart";

const _genreSpine = <String, Color>{
  "Novel": BookVaultColors.spineNovel,
  "Novel Sejarah": BookVaultColors.spineHistory,
  "Sejarah": BookVaultColors.spineHistory,
  "Pengembangan Diri": BookVaultColors.spineSelf,
  "Fantasi": BookVaultColors.spineFantasy,
  "Misteri": BookVaultColors.spineMystery,
  "Novel Klasik": BookVaultColors.spineNovel,
};

String _initials(String title) {
  return title
      .split(RegExp(r"\s+"))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();
}

/// Numbered editorial catalog card: index + availability on top, typographic
/// cover block, genre, title, author, and a full-width borrow action.
class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    this.index,
    this.onBorrowTap,
    this.fillHeight = false,
  });

  final Book book;

  /// Zero-based position in the catalog; rendered as a two-digit `01` label.
  final int? index;
  final VoidCallback? onBorrowTap;

  /// Stretch to a bounded parent (grid cell) and pin the action to the bottom.
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final indexLabel = index == null
        ? null
        : (index! + 1).toString().padLeft(2, "0");
    final borrowButton = FilledButton(
      onPressed: book.isAvailable ? onBorrowTap : null,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      child: const Text("Pinjam"),
    );
    final spineColor = _genreSpine[book.genre] ?? BookVaultColors.spineGold;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(color: BookVaultColors.border),
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
      ),
      child: Column(
        mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (indexLabel != null) ...[
                Text(
                  indexLabel,
                  style: bookVaultMono(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: BookVaultColors.muted,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: AvailabilityBadge(
                    availableCopies: book.availableCopies,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Portrait cover like a real book (2:3), centered on the card.
          Center(
            child: Container(
              key: const ValueKey("book-cover"),
              width: 88,
              height: 132,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: spineColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 8,
                    child: ColoredBox(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  Center(
                    child: ExcludeSemantics(
                      child: Text(
                        _initials(book.title),
                        style: bookVaultSerif(
                          fontSize: 30,
                          color: BookVaultColors.surface,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            book.genre.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: bookVaultMono(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
              height: 1.2,
              color: BookVaultColors.muted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            book.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: bookVaultSerif(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            book.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: BookVaultColors.muted,
              fontSize: 13,
              height: 1.3,
            ),
          ),
          if (onBorrowTap != null) ...[
            if (fillHeight) const Spacer() else const SizedBox(height: 10),
            if (book.isAvailable)
              borrowButton
            else
              Tooltip(
                message: "Semua salinan sedang dipinjam",
                child: borrowButton,
              ),
          ],
        ],
      ),
    );
  }
}
