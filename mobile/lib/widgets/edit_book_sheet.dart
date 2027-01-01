import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../models/book.dart";
import "../theme.dart";

typedef EditBookSubmitFn =
    Future<void> Function({
      required String title,
      required String author,
      required String genre,
      required int copiesTotal,
    });

/// Modal bottom sheet for editing an existing book's metadata and copy count.
/// Surfaces inline validation and backend errors (such as 409 duplicate title).
class EditBookSheet extends StatefulWidget {
  const EditBookSheet({super.key, required this.book, required this.onSubmit});

  final Book book;
  final EditBookSubmitFn onSubmit;

  static Future<bool?> show(
    BuildContext context, {
    required Book book,
    required EditBookSubmitFn onSubmit,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => EditBookSheet(book: book, onSubmit: onSubmit),
    );
  }

  @override
  State<EditBookSheet> createState() => _EditBookSheetState();
}

class _EditBookSheetState extends State<EditBookSheet> {
  late final _titleController = TextEditingController(text: widget.book.title);
  late final _authorController = TextEditingController(
    text: widget.book.author,
  );
  late final _genreController = TextEditingController(text: widget.book.genre);
  late final _copiesController = TextEditingController(
    text: "${widget.book.copiesTotal}",
  );

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _genreController.dispose();
    _copiesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final title = _titleController.text.trim();
    final author = _authorController.text.trim();
    final genre = _genreController.text.trim();
    final copies = int.tryParse(_copiesController.text.trim());

    final validationError = title.isEmpty
        ? "Judul wajib diisi."
        : author.isEmpty
        ? "Penulis wajib diisi."
        : genre.isEmpty
        ? "Genre wajib diisi."
        : copies == null || copies < 0
        ? "Jumlah salinan minimal 0."
        : null;
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        title: title,
        author: author,
        genre: genre,
        copiesTotal: copies!,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Edit Buku",
              style: bookVaultSerif(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "Perbarui judul, penulis, genre, atau jumlah salinan buku.",
              style: TextStyle(
                color: BookVaultColors.muted,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _titleController,
              enabled: !_submitting,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: "Judul",
                prefixIcon: Icon(Icons.book_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _authorController,
              enabled: !_submitting,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: "Penulis",
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _genreController,
                    enabled: !_submitting,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: "Genre",
                      prefixIcon: Icon(Icons.sell_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 112,
                  child: TextField(
                    controller: _copiesController,
                    enabled: !_submitting,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: "Salinan",
                      prefixIcon: Icon(Icons.copy_outlined),
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: BookVaultColors.danger,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: BookVaultColors.onPrimary,
                      ),
                    )
                  : const Text("Simpan perubahan"),
            ),
          ],
        ),
      ),
    );
  }
}
