import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";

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
};

String _initials(String title) {
  return title
      .split(RegExp(r"\s+"))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();
}

class BookCard extends StatelessWidget {
  const BookCard({super.key, required this.book, this.onBorrowTap});

  final Book book;
  final VoidCallback? onBorrowTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final borrowButton = FilledButton(
      onPressed: book.isAvailable ? onBorrowTap : null,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
      child: const Text("Pinjam"),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(color: BookVaultColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 82,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: _genreSpine[book.genre] ?? BookVaultColors.spineGold,
              borderRadius: BorderRadius.circular(6),
              boxShadow: const [
                BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 2)),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 7,
                  child: ColoredBox(color: Colors.white.withValues(alpha: 0.16)),
                ),
                Center(
                  child: ExcludeSemantics(
                    child: Text(
                      _initials(book.title),
                      style: textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontSize: 20,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.genre.toUpperCase(),
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.1,
                    color: BookVaultColors.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(color: BookVaultColors.muted),
                ),
                const SizedBox(height: 10),
                AvailabilityBadge(availableCopies: book.availableCopies),
                if (onBorrowTap != null) ...[
                  const SizedBox(height: 12),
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
          ),
        ],
      ),
    );
  }
}
