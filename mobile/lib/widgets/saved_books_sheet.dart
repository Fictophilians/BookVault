import "package:flutter/material.dart";

import "../models/book.dart";
import "../theme.dart";
import "availability_badge.dart";
import "book_cover.dart";
import "state_panel.dart";

/// Modal bottom sheet displaying locally bookmarked books so readers can
/// reopen details or remove saved items from either Beranda or Akun.
class SavedBooksSheet extends StatelessWidget {
  const SavedBooksSheet({
    super.key,
    required this.books,
    required this.onRemove,
    this.onOpenBook,
  });

  final List<Book> books;
  final ValueChanged<Book> onRemove;
  final ValueChanged<Book>? onOpenBook;

  static Future<void> show(
    BuildContext context, {
    required List<Book> books,
    required ValueChanged<Book> onRemove,
    ValueChanged<Book>? onOpenBook,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => SavedBooksSheet(
        books: books,
        onRemove: (book) {
          onRemove(book);
          Navigator.of(sheetContext).pop();
        },
        onOpenBook: onOpenBook == null
            ? null
            : (book) {
                Navigator.of(sheetContext).pop();
                onOpenBook(book);
              },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        "Buku Disimpan",
                        style: bookVaultSerif(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                  if (books.isNotEmpty)
                    Text(
                      "${books.length} judul",
                      style: bookVaultMono(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: BookVaultColors.muted,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (books.isEmpty)
                const StatePanel(
                  icon: Icons.bookmark_border,
                  title: "Belum ada buku disimpan",
                  message:
                      "Ketuk ikon bookmark di katalog atau halaman detail untuk menyimpan bacaan nanti.",
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: books.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final book = books[index];
                      return _SavedBookTile(
                        book: book,
                        onRemove: () => onRemove(book),
                        onTap: onOpenBook == null
                            ? null
                            : () => onOpenBook!(book),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
                child: const Text("Tutup"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedBookTile extends StatelessWidget {
  const _SavedBookTile({
    required this.book,
    required this.onRemove,
    this.onTap,
  });

  final Book book;
  final VoidCallback onRemove;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          BookCover(title: book.title, genre: book.genre, width: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: bookVaultSerif(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: BookVaultColors.muted,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                AvailabilityBadge(availableCopies: book.availableCopies),
              ],
            ),
          ),
          IconButton(
            tooltip: "Hapus simpanan",
            onPressed: onRemove,
            icon: const Icon(Icons.bookmark_remove_outlined, size: 20),
            color: BookVaultColors.danger,
            style: IconButton.styleFrom(
              minimumSize: const Size(44, 44),
              maximumSize: const Size(44, 44),
            ),
          ),
        ],
      ),
    );

    return Material(
      color: BookVaultColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
        side: const BorderSide(color: BookVaultColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? row : InkWell(onTap: onTap, child: row),
    );
  }
}
