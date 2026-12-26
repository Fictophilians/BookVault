import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../models/book.dart";
import "../services/api_client.dart";
import "../theme.dart";
import "../widgets/book_card.dart";
import "../widgets/brand_mark.dart";
import "../widgets/section_label.dart";
import "../widgets/state_panel.dart";

String _initialsFor(String value) {
  final words = value
      .trim()
      .split(RegExp(r"\s+"))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return "?";
  if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
  return (words.first.substring(0, 1) + words.last.substring(0, 1))
      .toUpperCase();
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    this._fetcher,
    this.isLoggedIn = false,
    this.userName,
    this.onLoginTap,
    this.onLogout,
    this.onBorrow,
    this.onOpenLoans,
    this.isAdmin = false,
    this.onOpenAdmin,
  });

  final BooksFetcher? _fetcher;
  final bool isLoggedIn;
  final String? userName;
  final VoidCallback? onLoginTap;
  final VoidCallback? onLogout;
  final Future<void> Function(Book book)? onBorrow;
  final VoidCallback? onOpenLoans;
  final bool isAdmin;
  final VoidCallback? onOpenAdmin;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late final BooksFetcher _fetchBooks =
      widget._fetcher ?? ApiClient().fetchBooks;
  final _searchController = TextEditingController();

  List<Book> _books = const [];
  bool _loading = true;
  bool _hasError = false;
  Timer? _debounce;
  int _requestId = 0;

  String get _greetingName {
    final name = widget.userName?.trim();
    if (widget.isLoggedIn && name != null && name.isNotEmpty) return name;
    return "Pembaca";
  }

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

  void _openLoans() {
    if (widget.isLoggedIn) {
      widget.onOpenLoans?.call();
    } else {
      widget.onLoginTap?.call();
    }
  }

  void _openAccountSheet() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => _AccountSheet(
        isLoggedIn: widget.isLoggedIn,
        userName: widget.userName,
        isAdmin: widget.isAdmin,
        onOpenAdmin: widget.onOpenAdmin,
        onLoginTap: widget.onLoginTap,
        onLogout: widget.onLogout,
      ),
    );
  }

  void _onNavSelected(int index) {
    if (index == 1) {
      _openLoans();
    } else if (index == 2) {
      _openAccountSheet();
    }
  }

  Future<void> _confirmBorrow(Book book) async {
    if (!widget.isLoggedIn) {
      widget.onLoginTap?.call();
      return;
    }
    final onBorrow = widget.onBorrow;
    if (onBorrow == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Pinjam buku?"),
        content: Text(
          "${book.title} akan dipinjam dengan tenggat kembali 7 hari.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Batal"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text("Pinjam"),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await onBorrow(book);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Buku berhasil dipinjam.")));
      await _load(_searchController.text);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Widget _buildSkeleton(int crossAxisCount) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: 6,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 300,
      ),
      itemBuilder: (context, index) => Container(
        decoration: BoxDecoration(
          color: BookVaultColors.surface,
          border: Border.all(color: BookVaultColors.border),
          borderRadius: BorderRadius.circular(BookVaultRadii.card),
        ),
      ),
    );
  }

  Widget _buildError() {
    return StatePanel(
      icon: Icons.cloud_off_outlined,
      iconColor: BookVaultColors.danger,
      title: "Katalog tidak bisa dimuat",
      message: "Terjadi masalah saat mengambil data buku. Coba lagi sebentar.",
      action: FilledButton(
        onPressed: () => _load(_searchController.text),
        child: const Text("Coba lagi"),
      ),
    );
  }

  Widget _buildEmpty() {
    return StatePanel(
      icon: Icons.search_off,
      title: "Tidak ada buku yang cocok",
      message:
          "Coba kata kunci lain, atau hapus pencarian untuk melihat semua koleksi.",
      action: OutlinedButton(
        onPressed: _resetSearch,
        child: const Text("Lihat semua buku"),
      ),
    );
  }

  Widget _buildGrid(int crossAxisCount) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: _books.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 300,
      ),
      itemBuilder: (context, index) => BookCard(
        book: _books[index],
        index: index,
        fillHeight: true,
        onBorrowTap: widget.onBorrow == null
            ? null
            : () => _confirmBorrow(_books[index]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final greetingName = _greetingName;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: BookVaultColors.paper,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final horizontal = width >= 600 ? 24.0 : 16.0;
            final contentWidth = width - horizontal * 2;
            // Common 360dp phones (content ~328dp after page gutters) still
            // get the two-column grid; 3 columns arrive once content >= 860.
            final crossAxisCount = contentWidth >= 860
                ? 3
                : width >= 352
                ? 2
                : 1;
            final topInset = MediaQuery.paddingOf(context).top;
            return Stack(
              children: [
                ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _HomeHeader(
                      greetingName: greetingName,
                      isLoggedIn: widget.isLoggedIn,
                      isAdmin: widget.isAdmin,
                      onOpenAdmin: widget.onOpenAdmin,
                      onLoginTap: widget.onLoginTap,
                      onLogout: widget.onLogout,
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontal,
                        20,
                        horizontal,
                        28,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1120),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(
                                controller: _searchController,
                                onChanged: _onSearchChanged,
                                textInputAction: TextInputAction.search,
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
                                ),
                              ),
                              const SizedBox(height: 20),
                              SectionLabel(
                                label: "Katalog Buku",
                                trailing: _loading || _hasError
                                    ? null
                                    : "${_books.length} judul",
                              ),
                              const SizedBox(height: 12),
                              if (_loading)
                                _buildSkeleton(crossAxisCount)
                              else if (_hasError)
                                _buildError()
                              else if (_books.isEmpty)
                                _buildEmpty()
                              else
                                _buildGrid(crossAxisCount),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (topInset > 0)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: topInset,
                    child: const IgnorePointer(
                      child: ColoredBox(color: BookVaultColors.ink),
                    ),
                  ),
              ],
            );
          },
        ),
        bottomNavigationBar: _HomeBottomNav(onSelected: _onNavSelected),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.greetingName,
    required this.isLoggedIn,
    required this.isAdmin,
    this.onOpenAdmin,
    this.onLoginTap,
    this.onLogout,
  });

  final String greetingName;
  final bool isLoggedIn;
  final bool isAdmin;
  final VoidCallback? onOpenAdmin;
  final VoidCallback? onLoginTap;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final initials = _initialsFor(greetingName);
    return Container(
      decoration: const BoxDecoration(
        color: BookVaultColors.ink,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(BookVaultRadii.sheet),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth >= 600 ? 24.0 : 16.0;
            return Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: BrandMark(
                                  markSize: 32,
                                  wordmarkSize: 22,
                                  variant: BrandMarkVariant.onTeal,
                                ),
                              ),
                            ),
                          ),
                          if (isAdmin && onOpenAdmin != null) ...[
                            _HeaderAction(
                              tooltip: "Panel Admin",
                              icon: Icons.admin_panel_settings_outlined,
                              onPressed: onOpenAdmin,
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (isLoggedIn && onLogout != null)
                            _HeaderAction(
                              tooltip: "Keluar",
                              icon: Icons.logout,
                              onPressed: onLogout,
                            )
                          else if (!isLoggedIn && onLoginTap != null)
                            _HeaderAction(
                              tooltip: "Masuk",
                              icon: Icons.login,
                              onPressed: onLoginTap,
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: BookVaultColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: ExcludeSemantics(
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: BookVaultColors.onPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "Halo, $greetingName",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: BookVaultColors.onInk,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  "Perpustakaan BookVault",
                                  style: TextStyle(
                                    color: BookVaultColors.onInkMuted,
                                    fontSize: 12.5,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Semantics(
                        header: true,
                        child: Text(
                          "MAU BACA APA HARI INI?",
                          style: bookVaultDisplay(
                            fontSize: 32,
                            color: BookVaultColors.onInk,
                            height: 1.04,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 64,
                        height: 4,
                        decoration: BoxDecoration(
                          color: BookVaultColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 21),
      color: BookVaultColors.onInk,
      style: IconButton.styleFrom(
        backgroundColor: BookVaultColors.onInk.withValues(alpha: 0.08),
        minimumSize: const Size(44, 44),
        maximumSize: const Size(44, 44),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

class _HomeBottomNav extends StatelessWidget {
  const _HomeBottomNav({required this.onSelected});

  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BookVaultColors.surface,
        border: Border(top: BorderSide(color: BookVaultColors.border)),
      ),
      child: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: onSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: "Beranda",
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: "Pinjaman",
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: "Akun",
          ),
        ],
      ),
    );
  }
}

class _AccountSheet extends StatelessWidget {
  const _AccountSheet({
    required this.isLoggedIn,
    required this.userName,
    required this.isAdmin,
    this.onOpenAdmin,
    this.onLoginTap,
    this.onLogout,
  });

  final bool isLoggedIn;
  final String? userName;
  final bool isAdmin;
  final VoidCallback? onOpenAdmin;
  final VoidCallback? onLoginTap;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final trimmed = userName?.trim();
    final displayName = isLoggedIn
        ? ((trimmed != null && trimmed.isNotEmpty) ? trimmed : "Pembaca")
        : "Tamu";
    final role = isLoggedIn ? (isAdmin ? "Admin" : "Siswa") : "Tamu";
    final initials = _initialsFor(displayName);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: BookVaultColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: BookVaultColors.onPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: bookVaultSerif(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        role,
                        style: const TextStyle(
                          color: BookVaultColors.muted,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (isAdmin && onOpenAdmin != null) ...[
              _SheetAction(
                icon: Icons.admin_panel_settings_outlined,
                title: "Panel Admin",
                subtitle: "Kelola katalog dan pinjaman",
                onTap: () {
                  Navigator.of(context).pop();
                  onOpenAdmin?.call();
                },
              ),
              const SizedBox(height: 10),
            ],
            if (isLoggedIn && onLogout != null)
              _SheetAction(
                icon: Icons.logout,
                title: "Keluar",
                subtitle: "Akhiri sesi di perangkat ini",
                tint: BookVaultColors.danger,
                onTap: () {
                  Navigator.of(context).pop();
                  onLogout?.call();
                },
              )
            else if (!isLoggedIn && onLoginTap != null) ...[
              const Text(
                "Masuk untuk meminjam buku dan melacak pinjamanmu.",
                style: TextStyle(
                  color: BookVaultColors.muted,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  onLoginTap?.call();
                },
                icon: const Icon(Icons.login, size: 20),
                label: const Text("Masuk / Daftar"),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.tint = BookVaultColors.primary,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BookVaultColors.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BookVaultRadii.input),
        side: const BorderSide(color: BookVaultColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.09),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: tint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: BookVaultColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: BookVaultColors.muted,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: BookVaultColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
