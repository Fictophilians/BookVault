import "dart:async";

import "package:flutter/material.dart";

import "../models/book.dart";
import "../services/api_client.dart";
import "../theme.dart";
import "../widgets/book_card.dart";

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, this._fetcher, this.isLoggedIn = false, this.onLoginTap, this.onLogout});

  final BooksFetcher? _fetcher;
  final bool isLoggedIn;
  final VoidCallback? onLoginTap;
  final VoidCallback? onLogout;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late final BooksFetcher _fetchBooks = widget._fetcher ?? ApiClient().fetchBooks;
  final _searchController = TextEditingController();

  List<Book> _books = const [];
  bool _loading = true;
  bool _hasError = false;
  Timer? _debounce;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load("");
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load(String query) async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final results = await _fetchBooks(query);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _books = results;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      debugPrint(error.toString());
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _load(value));
  }

  void _resetSearch() {
    _searchController.clear();
    _load("");
  }

  Widget _buildSkeleton() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 6,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 1,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 3.4,
      ),
      itemBuilder: (context, index) => Container(
        decoration: BoxDecoration(
          color: BookVaultColors.accentSoft,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(color: BookVaultColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 36, color: BookVaultColors.danger),
          const SizedBox(height: 12),
          Text("Katalog tidak bisa dimuat", style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            "Terjadi masalah saat mengambil data buku. Coba lagi sebentar.",
            textAlign: TextAlign.center,
            style: TextStyle(color: BookVaultColors.muted),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => _load(_searchController.text),
            child: const Text("Coba lagi"),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(color: BookVaultColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off, size: 36, color: BookVaultColors.muted),
          const SizedBox(height: 12),
          Text("Tidak ada buku yang cocok", style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            "Coba kata kunci lain, atau hapus pencarian untuk melihat semua koleksi.",
            textAlign: TextAlign.center,
            style: TextStyle(color: BookVaultColors.muted),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: _resetSearch,
            child: const Text("Lihat semua buku"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("BookVault"),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: Center(
              child: Text(
                "GET /api/books",
                style: TextStyle(fontSize: 12, color: BookVaultColors.muted),
              ),
            ),
          ),
          if (widget.isLoggedIn && widget.onLogout != null)
            IconButton(
              tooltip: "Keluar",
              icon: const Icon(Icons.logout),
              onPressed: widget.onLogout,
            )
          else if (!widget.isLoggedIn && widget.onLoginTap != null)
            IconButton(
              tooltip: "Masuk",
              icon: const Icon(Icons.login),
              onPressed: widget.onLoginTap,
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text("Katalog Buku", style: Theme.of(context).textTheme.displayLarge),
            const SizedBox(height: 8),
            const Text(
              "Cari judul atau penulis, lalu lihat salinan yang tersedia sebelum meminjam.",
              style: TextStyle(color: BookVaultColors.muted),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: "Cari judul atau penulis…",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: "Hapus pencarian",
                        icon: const Icon(Icons.clear),
                        onPressed: _resetSearch,
                      ),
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
              ),
            ),
            const SizedBox(height: 20),
            if (_loading)
              _buildSkeleton()
            else if (_hasError)
              _buildError()
            else if (_books.isEmpty)
              _buildEmpty()
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth >= 1024
                      ? 3
                      : constraints.maxWidth >= 640
                          ? 2
                          : 1;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _books.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: crossAxisCount == 1 ? 3.4 : 1.9,
                    ),
                    itemBuilder: (context, index) => BookCard(book: _books[index]),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
