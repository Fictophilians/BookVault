import "package:flutter/material.dart";

import "../models/book.dart";
import "../theme.dart";
import "availability_badge.dart";
import "book_cover.dart";

/// Numbered editorial catalog card: index + availability on top, typographic
/// cover block, genre, title, author, and a full-width borrow action.
class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    this.index,
    this.onTap,
    this.onBorrowTap,
    this.isBorrowed = false,
    this.fillHeight = false,
  });

  final Book book;

  /// Zero-based position in the catalog; rendered as a two-digit `01` label.
  final int? index;

  /// Optional tap handler for the card body (e.g. opening `BookDetailSheet`).
  final VoidCallback? onTap;
  final VoidCallback? onBorrowTap;

  /// True when the signed-in member already has an active loan for this book.
  final bool isBorrowed;

  /// Stretch to a bounded parent (grid cell) and pin the action to the bottom.
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final indexLabel = index == null
        ? null
        : (index! + 1).toString().padLeft(2, "0");
    final borrowButton = isBorrowed
        ? OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(
              Icons.check_circle_outline,
              size: 16,
              color: BookVaultColors.primary,
            ),
            label: const Text(
              "Dipinjam",
              style: TextStyle(color: BookVaultColors.primary),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              side: const BorderSide(color: BookVaultColors.primary),
              backgroundColor: BookVaultColors.accentSoft,
            ),
          )
        : FilledButton(
            onPressed: book.isAvailable ? onBorrowTap : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: const Text("Pinjam"),
          );

    final cardContent = Padding(
      padding: const EdgeInsets.all(12),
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
            child: BookCover(
              key: const ValueKey("book-cover"),
              title: book.title,
              genre: book.genre,
              width: 88,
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
          if (onBorrowTap != null || isBorrowed) ...[
            if (fillHeight) const Spacer() else const SizedBox(height: 10),
            if (isBorrowed)
              Tooltip(
                message: "Buku ini sedang kamu pinjam",
                child: borrowButton,
              )
            else if (book.isAvailable)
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

    final card = Material(
      color: BookVaultColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
        side: const BorderSide(color: BookVaultColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? cardContent
          : InkWell(
              onTap: onTap,
              child: cardContent,
            ),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: "Lihat detail ${book.title}",
      child: card,
    );
  }
}
