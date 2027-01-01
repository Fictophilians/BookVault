import "dart:async";

import "package:flutter/material.dart";

import "../models/book.dart";
import "../services/api_client.dart";
import "../theme.dart";
import "../widgets/add_book_sheet.dart";
import "../widgets/admin_book_tile.dart";
import "../widgets/edit_book_copies_dialog.dart";
import "../widgets/edit_book_sheet.dart";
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

typedef UpdateBookFn =
    Future<void> Function(
      String bookId, {
      required String title,
      required String author,
      required String genre,
      required int copiesTotal,
    });

typedef DeleteBookFn = Future<void> Function(String bookId);

class AdminBooksPage extends StatefulWidget {
  const AdminBooksPage({
    super.key,
    required this.fetcher,
    required this.onCreate,
    this.onUpdateCopies,
    this.onUpdateBook,
    this.onDeleteBook,
    this.onChanged,
  });

  final BooksFetcher fetcher;
  final CreateBookFn onCreate;
  final UpdateBookCopiesFn? onUpdateCopies;
  final UpdateBookFn? onUpdateBook;
  final DeleteBookFn? onDeleteBook;
  final Future<void> Function()? onChanged;

  @override
  State<AdminBooksPage> createState() => _AdminBooksPageState();
}

class _AdminBooksPageState extends State<AdminBooksPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<Book> _books = const [];
  String _query = "";
  bool _loading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      final trimmed = value.trim();
      if (trimmed == _query) return;
      setState(() => _query = trimmed);
      _load();
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    if (_query.isEmpty) return;
    setState(() => _query = "");
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final books = await widget.fetcher(_query);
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

  Future<void> _openAddBook() async {
    final created = await AddBookSheet.show(context, onSubmit: widget.onCreate);
    if (created != true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Buku berhasil ditambahkan.")),
    );
    await _load();
    await widget.onChanged?.call();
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

  Future<void> _editBook(Book book) async {
    final onUpdate = widget.onUpdateBook;
    if (onUpdate == null) return;
    final saved = await EditBookSheet.show(
      context,
      book: book,
      onSubmit:
          ({
            required title,
            required author,
            required genre,
            required copiesTotal,
          }) => onUpdate(
            book.id,
            title: title,
            author: author,
            genre: genre,
            copiesTotal: copiesTotal,
          ),
    );
    if (saved != true || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text("Buku berhasil diperbarui.")),
      );
    await _load();
    await widget.onChanged?.call();
  }

  Future<void> _confirmDeleteBook(Book book) async {
    final onDelete = widget.onDeleteBook;
    if (onDelete == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Hapus buku?"),
        content: Text(
          '"${book.title}" akan dihapus permanen dari katalog. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text("Batal"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: BookVaultColors.danger,
              foregroundColor: BookVaultColors.onPrimary,
            ),
            child: const Text("Hapus"),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await onDelete(book.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text("Buku berhasil dihapus.")));
      await _load();
      await widget.onChanged?.call();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 600 ? 24.0 : 16.0;
    final wide = width >= 600;

    final searchField = TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: "Cari judul atau penulis...",
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: "Hapus pencarian",
                onPressed: _clearSearch,
                icon: const Icon(Icons.close),
              ),
      ),
    );

    final addButton = FilledButton.icon(
      onPressed: _openAddBook,
      icon: const Icon(Icons.add, size: 20),
      label: const Text("Tambah Buku"),
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    );

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (wide)
                    Row(
                      children: [
                        Expanded(child: searchField),
                        const SizedBox(width: 12),
                        addButton,
                      ],
                    )
                  else ...[
                    searchField,
                    const SizedBox(height: 12),
                    addButton,
                  ],
                  const SizedBox(height: 20),
                  SectionLabel(
                    label: "Katalog",
                    trailing: _loading || _hasError
                        ? null
                        : "${_books.length} judul",
                  ),
                  const SizedBox(height: 14),
                  if (_loading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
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
                  else if (_books.isEmpty && _query.isNotEmpty)
                    StatePanel(
                      icon: Icons.search_off_outlined,
                      title: "Tidak ada buku yang cocok",
                      message: 'Tidak ditemukan hasil untuk "$_query".',
                      action: OutlinedButton(
                        onPressed: _clearSearch,
                        child: const Text("Reset pencarian"),
                      ),
                    )
                  else if (_books.isEmpty)
                    StatePanel(
                      icon: Icons.library_books_outlined,
                      title: "Belum ada buku di katalog.",
                      message:
                          "Tekan Tambah Buku untuk mulai mengisi koleksi perpustakaan.",
                      action: FilledButton.icon(
                        onPressed: _openAddBook,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text("Tambah Buku"),
                      ),
                    )
                  else
                    for (var i = 0; i < _books.length; i++) ...[
                      AdminBookTile(
                        book: _books[i],
                        index: i,
                        onEditCopies: widget.onUpdateCopies == null
                            ? null
                            : () => _editCopies(_books[i]),
                        onEdit: widget.onUpdateBook == null
                            ? null
                            : () => _editBook(_books[i]),
                        onDelete: widget.onDeleteBook == null
                            ? null
                            : () => _confirmDeleteBook(_books[i]),
                      ),
                      const SizedBox(height: 14),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
