import "package:flutter/material.dart";

import "../models/book.dart";
import "../services/api_client.dart";
import "../theme.dart";
import "../widgets/book_card.dart";
import "../widgets/edit_book_copies_dialog.dart";
import "../widgets/section_label.dart";
import "../widgets/state_panel.dart";

typedef CreateBookFn =
    Future<void> Function({
      required String title,
      required String author,
      required String genre,
      required int copiesTotal,
    });

typedef UpdateBookCopiesFn =
    Future<void> Function(String bookId, int copiesTotal);

class AdminBooksPage extends StatefulWidget {
  const AdminBooksPage({
    super.key,
    required this.fetcher,
    required this.onCreate,
    this.onUpdateCopies,
    this.onChanged,
  });

  final BooksFetcher fetcher;
  final CreateBookFn onCreate;
  final UpdateBookCopiesFn? onUpdateCopies;
  final Future<void> Function()? onChanged;

  @override
  State<AdminBooksPage> createState() => _AdminBooksPageState();
}

class _AdminBooksPageState extends State<AdminBooksPage> {
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _genreController = TextEditingController();
  final _copiesController = TextEditingController(text: "1");

  List<Book> _books = const [];
  bool _loading = true;
  bool _hasError = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _genreController.dispose();
    _copiesController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final books = await widget.fetcher("");
      if (!mounted) return;
      setState(() {
        _books = books;
        _loading = false;
      });
    } catch (error) {
      debugPrint(error.toString());
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _submit() async {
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
        : copies == null || copies < 1
        ? "Jumlah salinan minimal 1."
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
      await widget.onCreate(
        title: title,
        author: author,
        genre: genre,
        copiesTotal: copies!,
      );
      if (!mounted) return;
      _titleController.clear();
      _authorController.clear();
      _genreController.clear();
      _copiesController.text = "1";
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Buku berhasil ditambahkan.")),
      );
      await _load();
      await widget.onChanged?.call();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _editCopies(Book book) async {
    final onUpdate = widget.onUpdateCopies;
    if (onUpdate == null) return;
    final saved = await EditBookCopiesDialog.show(
      context,
      book: book,
      onSave: (copiesTotal) => onUpdate(book.id, copiesTotal),
    );
    if (saved != true || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Stok buku diperbarui.")));
    await _load();
    await widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 600 ? 24.0 : 16.0;

    return ListView(
      padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 28),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "Tambah Buku",
                  style: bookVaultSerif(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Isi data buku untuk menambah koleksi perpustakaan.",
                  style: TextStyle(
                    color: BookVaultColors.muted,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: BookVaultColors.surface,
                    border: Border.all(color: BookVaultColors.border),
                    borderRadius: BorderRadius.circular(BookVaultRadii.card),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _titleController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: "Judul",
                          prefixIcon: Icon(Icons.book_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _authorController,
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
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: "Genre",
                                prefixIcon: Icon(Icons.sell_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 110,
                            child: TextField(
                              controller: _copiesController,
                              keyboardType: TextInputType.number,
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
                      const SizedBox(height: 18),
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
                            : const Text("Tambah buku"),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SectionLabel(
                  label: "Katalog",
                  trailing: _loading || _hasError
                      ? null
                      : "${_books.length} judul",
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_hasError)
                  StatePanel(
                    icon: Icons.cloud_off_outlined,
                    iconColor: BookVaultColors.danger,
                    title: "Katalog tidak bisa dimuat",
                    message:
                        "Terjadi masalah saat mengambil data katalog. Coba lagi sebentar.",
                    action: OutlinedButton(
                      onPressed: _load,
                      child: const Text("Coba lagi"),
                    ),
                  )
                else if (_books.isEmpty)
                  const StatePanel(
                    icon: Icons.library_books_outlined,
                    title: "Belum ada buku di katalog.",
                    message:
                        "Tambahkan buku lewat formulir di atas untuk mulai mengisi rak.",
                  )
                else
                  for (var i = 0; i < _books.length; i++) ...[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BookCard(book: _books[i], index: i),
                        if (widget.onUpdateCopies != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  "Stok: ${_books[i].availableCopies}/${_books[i].copiesTotal} tersedia",
                                  style: const TextStyle(
                                    color: BookVaultColors.muted,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _editCopies(_books[i]),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: const Text("Ubah stok"),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(44, 44),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
