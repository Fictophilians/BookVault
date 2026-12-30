import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../models/book.dart";
import "../models/book_filter.dart";
import "../models/loan.dart";
import "../services/api_client.dart";
import "../services/avatar_service.dart";
import "../theme.dart";
import "../widgets/avatar_circle.dart";
import "../widgets/book_card.dart";
import "../widgets/book_detail_sheet.dart";
import "../widgets/brand_mark.dart";
import "../widgets/catalog_filter_bar.dart";
import "../widgets/catalog_filter_sheet.dart";
import "../widgets/section_label.dart";
import "../widgets/state_panel.dart";
import "my_loans_page.dart";
import "profile_page.dart";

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

/// Keeps a PageView tab alive so switching tabs never rebuilds or refetches it.
class _KeepAliveTab extends StatefulWidget {
  const _KeepAliveTab({required this.child});

  final Widget child;

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Home shell: Beranda, Pinjaman, and Akun are persistent bottom-nav tabs
/// hosted in a PageView. Tapping a destination slides to that page instead
/// of pushing a new route, and each tab keeps its state between visits.
class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    this._fetcher,
    this.isLoggedIn = false,
    this.userName,
    this.userEmail,
    this.avatarPath,
    this.avatarService,
    this.onAvatarChanged,
    this.onUploadAvatar,
    this.onDeleteAvatar,
    this.onLoginTap,
    this.onLogout,
    this.onBorrow,
    this.loansFetcher,
    this.onReturnLoan,
    this.pagedFetcher,
    this.filteredBooksFetcher,
    this.filteredPagedBooksFetcher,
    this.genresFetcher,
    this.isAdmin = false,
    this.onOpenAdmin,
  });

  final BooksFetcher? _fetcher;
  final bool isLoggedIn;
  final String? userName;
  final String? userEmail;
  final String? avatarPath;
  final AvatarService? avatarService;
  final Future<void> Function(String? path)? onAvatarChanged;
  final Future<void> Function(String dataUrl)? onUploadAvatar;
  final Future<void> Function()? onDeleteAvatar;
  final VoidCallback? onLoginTap;
  final VoidCallback? onLogout;
  final Future<void> Function(Book book)? onBorrow;
  final LoansFetcher? loansFetcher;
  final LoanReturner? onReturnLoan;
  final PagedBooksFetcher? pagedFetcher;
  final FilteredBooksFetcher? filteredBooksFetcher;
  final FilteredPagedBooksFetcher? filteredPagedBooksFetcher;
  final GenresFetcher? genresFetcher;
  final bool isAdmin;
  final VoidCallback? onOpenAdmin;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _pageController = PageController();
  int _selectedTab = 0;

  List<Loan> _loansList = const [];
  bool _loansLoading = false;
  bool _loansError = false;
  bool _loansLoaded = false;

  String get _greetingName {
    final name = widget.userName?.trim();
    if (widget.isLoggedIn && name != null && name.isNotEmpty) return name;
    return "Pembaca";
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _reloadLoans() async {
    final fetcher = widget.loansFetcher;
    if (fetcher == null) {
      if (mounted) {
        setState(() {
          _loansList = const [];
          _loansLoaded = true;
          _loansLoading = false;
        });
      }
      return;
    }
    setState(() {
      _loansLoading = true;
      _loansError = false;
    });
    try {
      final loans = await fetcher();
      if (!mounted) return;
      setState(() {
        _loansList = loans;
        _loansLoading = false;
        _loansLoaded = true;
      });
    } catch (error) {
      debugPrint(error.toString());
      if (!mounted) return;
      setState(() {
        _loansLoading = false;
        _loansError = true;
        _loansLoaded = true;
      });
    }
  }

  void _ensureLoansLoaded() {
    if (!widget.isLoggedIn || _loansLoaded || _loansLoading) return;
    _reloadLoans();
  }

  Future<void> _returnLoanFromShell(Loan loan) async {
    final returner = widget.onReturnLoan;
    if (returner != null) await returner(loan);
  }

  void _selectTab(int index) {
    if (index == _selectedTab) return;
    setState(() => _selectedTab = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
    if (index == 1 || index == 2) _ensureLoansLoaded();
  }

  void _onNavSelected(int index) {
    if (index == 1 && !widget.isLoggedIn) {
      _showGuestPrompt(kind: _GuestPromptKind.loans);
      return;
    }
    _selectTab(index);
  }

  void _showGuestPrompt({required _GuestPromptKind kind, Book? book}) {
    final prompt = switch (kind) {
      _GuestPromptKind.borrow => (
        title: "Masuk dulu untuk meminjam",
        message:
            'Masuk untuk meminjam "${book?.title ?? "buku ini"}" dan melacak tenggat kembalinya.',
      ),
      _GuestPromptKind.loans => (
        title: "Masuk dulu untuk melihat pinjaman",
        message:
            "Masuk untuk melihat pinjaman aktif, tenggat, dan riwayat bacaanmu.",
      ),
    };
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => _GuestPromptSheet(
        title: prompt.title,
        message: prompt.message,
        onLoginTap: widget.onLoginTap,
      ),
    );
  }

  Future<void> _changeAvatar() async {
    final service = widget.avatarService;
    if (service == null) return;
    final action = await showModalBottomSheet<_AvatarAction>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) =>
          _AvatarActionSheet(hasPhoto: widget.avatarPath != null),
    );
    if (action == null || !mounted) return;

    try {
      if (action == _AvatarAction.remove) {
        // Server-first: if the backend delete fails the photo stays, so it
        // cannot resurrect on the next login.
        try {
          await widget.onDeleteAvatar?.call();
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Foto profil gagal dihapus di server. Coba lagi ya.",
              ),
            ),
          );
          return;
        }
        final oldPath = widget.avatarPath;
        await widget.onAvatarChanged?.call(null);
        if (oldPath != null) {
          try {
            await service.deleteAvatar(oldPath);
          } catch (_) {
            // The stored path is cleared; a leftover file is harmless.
          }
        }
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Foto profil dihapus.")));
        return;
      }
      final source = action == _AvatarAction.camera
          ? AvatarSource.camera
          : AvatarSource.gallery;
      final path = await service.pickAndSave(source);
      if (path == null || !mounted) return;
      await widget.onAvatarChanged?.call(path);
      if (!mounted) return;
      // Local-first sync: the photo is already shown; report unsupported
      // formats or oversize payloads honestly instead of claiming success.
      try {
        final dataUrl = await service.readAsDataUrl(path);
        if (dataUrl == null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Foto tersimpan di perangkat, tapi formatnya belum didukung untuk sinkronisasi (gunakan JPG/PNG).",
              ),
            ),
          );
          return;
        }
        if (dataUrl.length > LocalAvatarService.maxAvatarDataUrlLength) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Foto terlalu besar untuk disinkronkan (maks. 300KB). Pilih foto yang lebih kecil.",
              ),
            ),
          );
          return;
        }
        await widget.onUploadAvatar?.call(dataUrl);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Foto profil diperbarui.")),
        );
      } on ApiException catch (error) {
        if (!mounted) return;
        final message = error.statusCode == 413
            ? "Foto terlalu besar untuk disinkronkan (maks. 300KB). Pilih foto yang lebih kecil."
            : "Foto tersimpan di perangkat, belum tersync. Coba lagi nanti ya.";
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Foto tersimpan di perangkat, belum tersync. Coba lagi nanti ya.",
            ),
          ),
        );
      }
    } catch (error) {
      debugPrint(error.toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Tidak bisa membuka sumber foto. Coba lagi ya."),
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final onLogout = widget.onLogout;
    if (onLogout == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Keluar dari BookVault?"),
        content: const Text(
          "Kamu tetap bisa menjelajahi katalog sebagai tamu setelah keluar.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Batal"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: BookVaultColors.danger,
              foregroundColor: BookVaultColors.onPrimary,
            ),
            child: const Text("Keluar"),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) onLogout.call();
  }

  Widget _buildLoansTab() {
    return MyLoansTab(
      loans: _loansList,
      isLoading: _loansLoading,
      hasError: _loansError,
      onRetry: _reloadLoans,
      onRefresh: _reloadLoans,
      onReturnLoan: _returnLoanFromShell,
      onChanged: _reloadLoans,
      onBrowseCatalog: () => _selectTab(0),
    );
  }

  Widget _buildProfileTab() {
    final now = DateTime.now();
    final active = _loansList.where((loan) => loan.isActive).length;
    final overdue = _loansList
        .where((loan) => loan.isActive && now.isAfter(loan.dueAt))
        .length;
    final returned = _loansList.where((loan) => !loan.isActive).length;
    return ProfileTab(
      isLoggedIn: widget.isLoggedIn,
      userName: widget.userName,
      userEmail: widget.userEmail,
      avatarPath: widget.avatarPath,
      isAdmin: widget.isAdmin,
      activeCount: active,
      overdueCount: overdue,
      returnedCount: returned,
      loansLoading: _loansLoading,
      onChangePhoto: widget.isLoggedIn ? _changeAvatar : null,
      onOpenLoans: widget.isLoggedIn
          ? () => _selectTab(1)
          : () => _showGuestPrompt(kind: _GuestPromptKind.loans),
      onOpenAdmin: widget.onOpenAdmin,
      onLoginTap: widget.onLoginTap,
      onLogout: _confirmLogout,
    );
  }

  FilteredBooksFetcher _resolveBooksFetcher() {
    if (widget.filteredBooksFetcher != null) {
      return widget.filteredBooksFetcher!;
    }
    if (widget._fetcher != null) {
      final legacy = widget._fetcher!;
      return (search, filter) async =>
          _applyFilterLocally(await legacy(search), filter);
    }
    final client = ApiClient();
    return (search, filter) => client.fetchBooks(search, filter: filter);
  }

  FilteredPagedBooksFetcher _resolvePagedBooksFetcher() {
    if (widget.filteredPagedBooksFetcher != null) {
      return widget.filteredPagedBooksFetcher!;
    }
    if (widget.pagedFetcher != null) {
      final legacy = widget.pagedFetcher!;
      return (search, page, limit, filter) => legacy(search, page, limit);
    }
    final client = ApiClient();
    return (search, page, limit, filter) =>
        client.fetchBooksPaged(search, page, limit, filter: filter);
  }

  List<Book> _applyFilterLocally(List<Book> books, BookFilter filter) {
    if (!filter.hasActiveFilters) return books;
    final genre = filter.normalizedGenre?.toLowerCase();
    var result = books.where((book) {
      if (genre != null && book.genre.toLowerCase() != genre) return false;
      if (filter.availableOnly && !book.isAvailable) return false;
      return true;
    }).toList();
    switch (filter.sort) {
      case BookSort.titleDesc:
        result.sort((a, b) => b.title.compareTo(a.title));
      case BookSort.availableDesc:
        result.sort(
          (a, b) => b.availableCopies != a.availableCopies
              ? b.availableCopies.compareTo(a.availableCopies)
              : a.title.compareTo(b.title),
        );
      case BookSort.newest:
      case BookSort.titleAsc:
        result.sort((a, b) => a.title.compareTo(b.title));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: _selectedTab == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && _selectedTab != 0) _selectTab(0);
        },
        child: Scaffold(
          backgroundColor: BookVaultColors.paper,
          body: PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (index) {
              if (index != _selectedTab) setState(() => _selectedTab = index);
            },
            children: [
              _KeepAliveTab(
                child: _CatalogTab(
                  fetcher: _resolveBooksFetcher(),
                  pagedFetcher: _resolvePagedBooksFetcher(),
                  genresFetcher: widget.genresFetcher ?? ApiClient().fetchGenres,
                  greetingName: _greetingName,
                  avatarPath: widget.avatarPath,
                  isLoggedIn: widget.isLoggedIn,
                  isAdmin: widget.isAdmin,
                  onOpenAdmin: widget.onOpenAdmin,
                  onLoginTap: widget.onLoginTap,
                  onLogout: _confirmLogout,
                  onBorrow: widget.onBorrow,
                  onGuestBorrow: (book) => _showGuestPrompt(
                    kind: _GuestPromptKind.borrow,
                    book: book,
                  ),
                  onBorrowSuccess: () {
                    if (_loansLoaded) _reloadLoans();
                  },
                ),
              ),
              _KeepAliveTab(child: _buildLoansTab()),
              _KeepAliveTab(child: _buildProfileTab()),
            ],
          ),
          bottomNavigationBar: _HomeBottomNav(
            selectedIndex: _selectedTab,
            onSelected: _onNavSelected,
          ),
        ),
      ),
    );
  }
}

enum _GuestPromptKind { borrow, loans }

enum _AvatarAction { gallery, camera, remove }

class _AvatarActionSheet extends StatelessWidget {
  const _AvatarActionSheet({required this.hasPhoto});

  final bool hasPhoto;

  @override
  Widget build(BuildContext context) {
    Widget option({
      required IconData icon,
      required String title,
      required String subtitle,
      required _AvatarAction action,
      Color tint = BookVaultColors.primary,
    }) {
      return Material(
        color: BookVaultColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BookVaultRadii.card),
          side: const BorderSide(color: BookVaultColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).pop(action),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.09),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 21, color: tint),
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
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: BookVaultColors.muted,
                            fontSize: 12.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Ganti foto profil",
              style: bookVaultSerif(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            option(
              icon: Icons.photo_library_outlined,
              title: "Dari galeri",
              subtitle: "Pilih foto dari perangkatmu",
              action: _AvatarAction.gallery,
            ),
            const SizedBox(height: 10),
            option(
              icon: Icons.photo_camera_outlined,
              title: "Ambil foto",
              subtitle: "Gunakan kamera sekarang",
              action: _AvatarAction.camera,
            ),
            if (hasPhoto) ...[
              const SizedBox(height: 10),
              option(
                icon: Icons.delete_outline,
                title: "Hapus foto profil",
                subtitle: "Kembali ke inisial nama",
                action: _AvatarAction.remove,
                tint: BookVaultColors.danger,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuestPromptSheet extends StatelessWidget {
  const _GuestPromptSheet({
    required this.title,
    required this.message,
    this.onLoginTap,
  });

  final String title;
  final String message;
  final VoidCallback? onLoginTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: BookVaultColors.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline,
                  size: 24,
                  color: BookVaultColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: bookVaultSerif(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: BookVaultColors.muted,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onLoginTap == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      onLoginTap?.call();
                    },
              icon: const Icon(Icons.login, size: 20),
              label: const Text("Masuk / Daftar"),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text("Nanti saja"),
            ),
          ],
        ),
      ),
    );
  }
}

/// Beranda tab: ink header, search, and the numbered catalog grid.
class _CatalogTab extends StatefulWidget {
  const _CatalogTab({
    required this.fetcher,
    required this.pagedFetcher,
    required this.genresFetcher,
    required this.greetingName,
    this.avatarPath,
    required this.isLoggedIn,
    required this.isAdmin,
    required this.onGuestBorrow,
    this.onOpenAdmin,
    this.onLoginTap,
    this.onLogout,
    this.onBorrow,
    this.onBorrowSuccess,
  });

  final FilteredBooksFetcher fetcher;
  final FilteredPagedBooksFetcher pagedFetcher;
  final GenresFetcher genresFetcher;
  final String greetingName;
  final String? avatarPath;
  final bool isLoggedIn;
  final bool isAdmin;
  final ValueChanged<Book> onGuestBorrow;
  final VoidCallback? onOpenAdmin;
  final VoidCallback? onLoginTap;
  final VoidCallback? onLogout;
  final Future<void> Function(Book book)? onBorrow;
  final VoidCallback? onBorrowSuccess;

  @override
  State<_CatalogTab> createState() => _CatalogTabState();
}

class _CatalogTabState extends State<_CatalogTab> {
  static const _pageLimit = 12;

  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  List<Book> _books = const [];
  List<String> _genres = const [];
  BookFilter _filter = BookFilter.empty;
  bool _loading = true;
  bool _hasError = false;
  Timer? _debounce;
  int _requestId = 0;

  // Members browse the catalog one page at a time; guests always get the
  // full list in a single fetch.
  int _page = 1;
  int _totalPages = 1;
  int _total = 0;

  bool get _paged => widget.isLoggedIn;

  @override
  void initState() {
    super.initState();
    _loadGenres();
    _load("", 1);
  }

  Future<void> _loadGenres() async {
    try {
      final fetched = await widget.genresFetcher();
      if (!mounted || fetched.isEmpty) return;
      final merged = {..._genres, ...fetched}.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      setState(() => _genres = merged);
    } catch (_) {
      // Best effort: fall back to genres discovered from loaded books.
    }
  }

  void _recordGenresFrom(List<Book> books) {
    final next = {..._genres};
    for (final book in books) {
      final g = book.genre.trim();
      if (g.isNotEmpty) next.add(g);
    }
    if (next.length == _genres.length) return;
    _genres = next.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load(String query, int page, {BookFilter? filter}) async {
    final activeFilter = filter ?? _filter;
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      if (_paged) {
        final result = await widget.pagedFetcher(
          query,
          page,
          _pageLimit,
          activeFilter,
        );
        if (!mounted || requestId != _requestId) return;
        setState(() {
          _books = result.books;
          _recordGenresFrom(result.books);
          _page = result.page;
          _totalPages = result.totalPages < 1 ? 1 : result.totalPages;
          _total = result.total;
          _loading = false;
        });
      } else {
        final results = await widget.fetcher(query, activeFilter);
        if (!mounted || requestId != _requestId) return;
        setState(() {
          _books = results;
          _recordGenresFrom(results);
          _loading = false;
        });
      }
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      debugPrint(error.toString());
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  void _applyFilter(BookFilter next) {
    if (next == _filter) return;
    setState(() => _filter = next);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    _load(_searchController.text, 1, filter: next);
  }

  void _resetAllFilters() {
    _searchController.clear();
    setState(() => _filter = BookFilter.empty);
    _load("", 1, filter: BookFilter.empty);
  }

  Future<void> _openFilterSheet() async {
    final updated = await CatalogFilterSheet.show(
      context,
      initialFilter: _filter,
      genres: _genres,
    );
    if (updated == null || !mounted) return;
    _applyFilter(updated);
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _load(value, 1));
  }

  void _resetSearch() {
    _searchController.clear();
    _load("", 1);
  }

  void _goToPage(int page) {
    if (page < 1 || page > _totalPages || page == _page) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
    _load(_searchController.text, page);
  }

  Future<void> _confirmBorrow(Book book) async {
    if (!widget.isLoggedIn) {
      widget.onGuestBorrow(book);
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
      await _load(_searchController.text, _paged ? _page : 1);
      widget.onBorrowSuccess?.call();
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
        mainAxisExtent: 336,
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
    final hasFilters = _filter.hasActiveFilters;
    return StatePanel(
      icon: Icons.cloud_off_outlined,
      iconColor: BookVaultColors.danger,
      title: "Katalog tidak bisa dimuat",
      message: "Terjadi masalah saat mengambil data buku. Coba lagi sebentar.",
      action: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton(
            onPressed: () => _load(_searchController.text, _paged ? _page : 1),
            child: const Text("Coba lagi"),
          ),
          if (hasFilters)
            OutlinedButton(
              onPressed: _resetAllFilters,
              child: const Text("Hapus filter"),
            ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    final hasFilters = _filter.hasActiveFilters;
    return StatePanel(
      icon: Icons.search_off,
      title: "Tidak ada buku yang cocok",
      message: hasFilters
          ? "Tidak ada buku yang cocok dengan filter saat ini. Hapus filter untuk melihat semua koleksi."
          : "Coba kata kunci lain, atau hapus pencarian untuk melihat semua koleksi.",
      action: OutlinedButton(
        onPressed: hasFilters ? _resetAllFilters : _resetSearch,
        child: Text(hasFilters ? "Hapus filter" : "Lihat semua buku"),
      ),
    );
  }

  String? _activeSummaryText() {
    final parts = <String>[];
    final genre = _filter.normalizedGenre;
    if (genre != null) parts.add("Genre: $genre");
    if (_filter.availableOnly) parts.add("Tersedia saja");
    if (_filter.sort != BookSort.titleAsc) {
      parts.add("Urutan: ${_filter.sort.label}");
    }
    if (parts.isEmpty) return null;
    return parts.join(" · ");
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
        mainAxisExtent: 336,
      ),
      itemBuilder: (context, index) {
        final book = _books[index];
        return BookCard(
          book: book,
          index: _paged ? (_page - 1) * _pageLimit + index : index,
          fillHeight: true,
          onTap: () => BookDetailSheet.show(
            context,
            book: book,
            onBorrowTap: widget.onBorrow == null
                ? null
                : () => _confirmBorrow(book),
          ),
          onBorrowTap: widget.onBorrow == null
              ? null
              : () => _confirmBorrow(book),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final horizontal = width >= 600 ? 24.0 : 16.0;
        final contentWidth = width - horizontal * 2;
        final crossAxisCount = contentWidth >= 860
            ? 3
            : width >= 352
            ? 2
            : 1;
        final topInset = MediaQuery.paddingOf(context).top;
        return Stack(
          children: [
            ListView(
              controller: _scrollController,
              padding: EdgeInsets.zero,
              children: [
                _HomeHeader(
                  greetingName: widget.greetingName,
                  avatarPath: widget.avatarPath,
                  isLoggedIn: widget.isLoggedIn,
                  isAdmin: widget.isAdmin,
                  onOpenAdmin: widget.onOpenAdmin,
                  onLoginTap: widget.onLoginTap,
                  onLogout: widget.onLogout,
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 28),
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
                          const SizedBox(height: 12),
                          CatalogFilterBar(
                            filter: _filter,
                            genres: _genres,
                            onOpenSheet: _openFilterSheet,
                            onFilterChanged: _applyFilter,
                            onReset: _resetAllFilters,
                          ),
                          const SizedBox(height: 20),
                          SectionLabel(
                            label: "Katalog Buku",
                            trailing: _loading || _hasError
                                ? null
                                : _paged
                                ? "Halaman $_page dari $_totalPages · $_total judul"
                                : "${_books.length} judul",
                          ),
                          if (_activeSummaryText() case final summary?) ...[
                            const SizedBox(height: 6),
                            Text(
                              summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: BookVaultColors.muted,
                                fontSize: 12.5,
                                height: 1.35,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          if (_loading)
                            _buildSkeleton(crossAxisCount)
                          else if (_hasError)
                            _buildError()
                          else if (_books.isEmpty)
                            _buildEmpty()
                          else ...[
                            _buildGrid(crossAxisCount),
                            if (_paged && _totalPages > 1) ...[
                              const SizedBox(height: 20),
                              _CatalogPager(
                                page: _page,
                                totalPages: _totalPages,
                                onPageSelected: _goToPage,
                              ),
                            ],
                          ],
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
    );
  }
}

/// Compact page-number pager for logged-in members: symbol arrows plus the
/// current page and its neighbours (first/last pinned with ellipses).
/// Every target stays at least 44px.
class _CatalogPager extends StatelessWidget {
  const _CatalogPager({
    required this.page,
    required this.totalPages,
    required this.onPageSelected,
  });

  final int page;
  final int totalPages;
  final ValueChanged<int> onPageSelected;

  List<int?> _visiblePages() {
    if (totalPages <= 5) {
      return [for (var p = 1; p <= totalPages; p++) p];
    }
    final pages = <int>{
      1,
      totalPages,
      page - 1,
      page,
      page + 1,
    }.where((p) => p >= 1 && p <= totalPages).toList()..sort();
    final result = <int?>[];
    for (var i = 0; i < pages.length; i++) {
      if (i > 0 && pages[i] - pages[i - 1] > 1) result.add(null);
      result.add(pages[i]);
    }
    return result;
  }

  Widget _pageButton(int target, {required bool current}) {
    return Semantics(
      button: true,
      selected: current,
      label: "Halaman $target",
      child: Material(
        color: current ? BookVaultColors.primary : BookVaultColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BookVaultRadii.control),
          side: BorderSide(
            color: current ? BookVaultColors.primary : BookVaultColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: current ? null : () => onPageSelected(target),
          child: Container(
            key: ValueKey("page-$target"),
            width: 44,
            height: 44,
            alignment: Alignment.center,
            child: Text(
              "$target",
              style: TextStyle(
                color: current
                    ? BookVaultColors.onPrimary
                    : BookVaultColors.ink,
                fontSize: 14,
                fontWeight: current ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _arrowButton({
    required IconData icon,
    required String tooltip,
    required int target,
    required bool enabled,
  }) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        key: ValueKey(tooltip),
        onPressed: enabled ? () => onPageSelected(target) : null,
        icon: Icon(icon, size: 20),
        color: BookVaultColors.primary,
        disabledColor: BookVaultColors.muted.withValues(alpha: 0.4),
        style: IconButton.styleFrom(
          backgroundColor: BookVaultColors.surface,
          side: const BorderSide(color: BookVaultColors.border),
          minimumSize: const Size(44, 44),
          maximumSize: const Size(44, 44),
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: "Navigasi halaman katalog, halaman $page dari $totalPages",
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          _arrowButton(
            icon: Icons.chevron_left,
            tooltip: "Sebelumnya",
            target: page - 1,
            enabled: page > 1,
          ),
          for (final entry in _visiblePages()) ...[
            if (entry == null)
              const SizedBox(
                width: 24,
                height: 44,
                child: Center(
                  child: Text(
                    "…",
                    style: TextStyle(
                      color: BookVaultColors.muted,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else
              _pageButton(entry, current: entry == page),
          ],
          _arrowButton(
            icon: Icons.chevron_right,
            tooltip: "Berikutnya",
            target: page + 1,
            enabled: page < totalPages,
          ),
        ],
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.greetingName,
    this.avatarPath,
    required this.isLoggedIn,
    required this.isAdmin,
    this.onOpenAdmin,
    this.onLoginTap,
    this.onLogout,
  });

  final String greetingName;
  final String? avatarPath;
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
                          AvatarCircle(
                            initials: initials,
                            size: 40,
                            avatarPath: avatarPath,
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
  const _HomeBottomNav({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BookVaultColors.surface,
        border: Border(top: BorderSide(color: BookVaultColors.border)),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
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
