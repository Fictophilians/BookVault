import "package:flutter/material.dart";

import "../models/book.dart";
import "../theme.dart";
import "book_cover.dart";

/// Compact, breathable horizontal catalog tile designed for admins.
/// Replaces the oversized member `BookCard` (which included a dummy Borrow button)
/// so admins can scan stock and act on books without visual clutter.
class AdminBookTile extends StatelessWidget {
  const AdminBookTile({
    super.key,
    required this.book,
    this.index,
    this.onEditCopies,
    this.onEdit,
    this.onDelete,
  });

  final Book book;
  final int? index;
  final VoidCallback? onEditCopies;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final available = book.availableCopies;
    final total = book.copiesTotal;
    final inStock = available > 0;
    final stockColor = inStock
        ? BookVaultColors.success
        : BookVaultColors.danger;
    final stockLabel = inStock ? "$available/$total tersedia" : "Habis ($available/$total)";
    final hasActions =
        onEditCopies != null || onEdit != null || onDelete != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(color: BookVaultColors.border),
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(title: book.title, genre: book.genre, width: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (index != null) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              (index! + 1).toString().padLeft(2, "0"),
                              style: bookVaultMono(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                                color: BookVaultColors.muted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            book.genre.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: bookVaultMono(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.0,
                              color: BookVaultColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: bookVaultSerif(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: BookVaultColors.muted,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: stockColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(
                          BookVaultRadii.pill,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            inStock
                                ? Icons.check_circle_outline
                                : Icons.error_outline,
                            size: 13,
                            color: stockColor,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              stockLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: bookVaultMono(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                color: stockColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasActions) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: BookVaultColors.border),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onEditCopies != null)
                  OutlinedButton.icon(
                    onPressed: onEditCopies,
                    icon: const Icon(Icons.inventory_2_outlined, size: 16),
                    label: const Text("Ubah stok"),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                if (onEdit != null)
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text("Edit"),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                if (onDelete != null)
                  IconButton(
                    tooltip: "Hapus buku",
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: BookVaultColors.danger,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      maximumSize: const Size(44, 44),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
