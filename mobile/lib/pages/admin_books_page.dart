import "package:flutter/material.dart";

import "../models/book.dart";
import "../services/api_client.dart";
import "../theme.dart";
import "../widgets/book_card.dart";

typedef CreateBookFn =
    Future<void> Function({
      required String title,
      required String author,
      required String genre,
      required int copiesTotal,
    });

class AdminBooksPage extends StatefulWidget {
  const AdminBooksPage({super.key, required this.fetcher, required this.onCreate});

  final BooksFetcher fetcher;
  final CreateBookFn onCreate;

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
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: BookVaultColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: BookVaultColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: BookVaultColors.border),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text("Tambah Buku", style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 14),
        TextField(
          controller: _titleController,
          textInputAction: TextInputAction.next,
          decoration: _decoration("Judul", Icons.book_outlined),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _authorController,
          textInputAction: TextInputAction.next,
          decoration: _decoration("Penulis", Icons.person_outline),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _genreController,
                textInputAction: TextInputAction.next,
                decoration: _decoration("Genre", Icons.sell_outlined),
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
                decoration: _decoration("Salinan", Icons.copy_outlined),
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
              style: const TextStyle(color: BookVaultColors.danger, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: BookVaultColors.primary,
            foregroundColor: BookVaultColors.onPrimary,
          ),
          child: _submitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text("Tambah buku"),
        ),
        const SizedBox(height: 28),
        Text("Katalog", style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_hasError)
          Column(
            children: [
              const Text("Katalog tidak bisa dimuat."),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text("Coba lagi")),
            ],
          )
        else if (_books.isEmpty)
          const Text(
            "Belum ada buku di katalog.",
            style: TextStyle(color: BookVaultColors.muted),
          )
        else
          for (final book in _books) ...[BookCard(book: book), const SizedBox(height: 12)],
      ],
    );
  }
}
