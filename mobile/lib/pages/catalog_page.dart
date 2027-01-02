import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../models/book.dart";
import "../models/book_filter.dart";
import "../models/loan.dart";
import "../services/api_client.dart";
import "../services/avatar_service.dart";
import "../services/bookmark_storage.dart";
import "../theme.dart";
import "../widgets/avatar_action_sheet.dart";
import "../widgets/book_card.dart";
import "../widgets/book_detail_sheet.dart";
import "../widgets/catalog_filter_bar.dart";
import "../widgets/catalog_filter_sheet.dart";
import "../widgets/catalog_pager.dart";
import "../widgets/catalog_skeleton_card.dart";
import "../widgets/change_password_dialog.dart";
import "../widgets/edit_name_dialog.dart";
import "../widgets/guest_prompt_sheet.dart";
import "../widgets/home_header.dart";
import "../widgets/saved_books_sheet.dart";
import "../widgets/section_label.dart";
import "../widgets/state_panel.dart";
import "my_loans_page.dart";
import "profile_page.dart";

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
    this.onUpdateName,
    this.onChangePassword,
    this.onLoginTap,
    this.onLogout,
    this.onBorrow,
    this.loansFetcher,
    this.onReturnLoan,
    this.onRenewLoan,
    this.bookmarkStorage,
    this.bookmarkOwnerKey = "guest",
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
  final Future<void> Function(String name)? onUpdateName;
  final PasswordChanger? onChangePassword;
  final VoidCallback? onLoginTap;
  final VoidCallback? onLogout;
  final Future<void> Function(Book book)? onBorrow;
  final LoansFetcher? loansFetcher;
  final LoanReturner? onReturnLoan;
  final LoanRenewer? onRenewLoan;
  final BookmarkStorage? bookmarkStorage;
  final String bookmarkOwnerKey;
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
  List<Book> _savedBooks = const [];
  bool _loansLoading = false;
  bool _loansError = false;
  bool _loansLoaded = false;

  late final BookmarkStorage _bookmarkStorage =
      widget.bookmarkStorage ?? BookmarkStorage();

  Set<String> get _savedBookIds => _savedBooks.map((book) => book.id).toSet();

  @override
  void initState() {
    super.initState();
    _loadSavedBooks();
  }

  @override
  void didUpdateWidget(covariant CatalogPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookmarkOwnerKey != widget.bookmarkOwnerKey) {
      _loadSavedBooks();
    }
  }

  Future<void> _loadSavedBooks() async {
    try {
      final books = await _bookmarkStorage.readAll(widget.bookmarkOwnerKey);
      if (!mounted) return;
      setState(() => _savedBooks = books);
    } catch (_) {
      // Fail-soft when storage is unavailable (e.g. widget tests).
    }
  }

  Future<void> _toggleBookmark(Book book) async {
    final wasSaved = _savedBookIds.contains(book.id);
    List<Book> next;
    try {
      next = await _bookmarkStorage.toggle(widget.bookmarkOwnerKey, book);
    } catch (_) {
      final copy = List<Book>.from(_savedBooks);
      if (wasSaved) {
        copy.removeWhere((item) => item.id == book.id);
      } else {
        copy.insert(0, book);
      }
      next = copy;
    }
    if (!mounted) return;
    setState(() => _savedBooks = next);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            wasSaved ? "Dihapus dari daftar simpan." : "Buku disimpan.",
          ),
        ),
      );
  }

  Future<void> _openSavedBooks() {
    return SavedBooksSheet.show(
      context,
      books: _savedBooks,
      onRemove: (book) => _toggleBookmark(book),
      onOpenBook: (book) => BookDetailSheet.show(
        context,
        book: book,
        isBorrowed: _loansList.any(
          (loan) => loan.isActive && loan.bookId == book.id,
        ),
        isBookmarked: _savedBookIds.contains(book.id),
        onBookmarkTap: () => _toggleBookmark(book),
        onOpenLoans: () => _selectTab(1),
        onBorrowTap: widget.onBorrow == null
            ? null
            : () {
                if (!widget.isLoggedIn) {
                  _showGuestPrompt(kind: _GuestPromptKind.borrow, book: book);
                } else {
                  widget.onBorrow!(book);
                }
              },
      ),
    );
  }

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

  Future<void> _editName() async {
    final updater = widget.onUpdateName;
    if (updater == null) return;
    final saved = await EditNameDialog.show(
      context,
      initialName: widget.userName?.trim() ?? "",
      onSave: updater,
    );
    if (saved == null || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Nama berhasil diperbarui.")));
  }

  Future<void> _openChangePassword() async {
    final changer = widget.onChangePassword;
    if (changer == null) return;
    final saved = await ChangePasswordDialog.show(context, onSave: changer);
    if (saved != true || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Password berhasil diubah.")));
  }

  Future<void> _renewLoanFromShell(Loan loan) async {
    final renewer = widget.onRenewLoan;
    if (renewer != null) await renewer(loan);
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
    GuestPromptSheet.show(
      context,
      title: prompt.title,
      message: prompt.message,
      onLoginTap: widget.onLoginTap,
    );
  }

  Future<void> _changeAvatar() async {
    final service = widget.avatarService;
    if (service == null) return;
    final action = await AvatarActionSheet.show(
      context,
      hasPhoto: widget.avatarPath != null,
    );
    if (action == null || !mounted) return;

    try {
      if (action == AvatarAction.remove) {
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
      final source = action == AvatarAction.camera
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
      onRenewLoan: widget.onRenewLoan == null ? null : _renewLoanFromShell,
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
      onEditName: widget.isLoggedIn && widget.onUpdateName != null
          ? _editName
          : null,
      onChangePassword: widget.isLoggedIn && widget.onChangePassword != null
          ? _openChangePassword
          : null,
      onOpenLoans: widget.isLoggedIn
          ? () => _selectTab(1)
          : () => _showGuestPrompt(kind: _GuestPromptKind.loans),
      savedCount: _savedBooks.length,
      onOpenSavedBooks: _openSavedBooks,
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
    final now = DateTime.now();
    final activeLoansCount = _loansList.where((loan) => loan.isActive).length;
    final overdueLoansCount = _loansList
        .where((loan) => loan.isOverdueAt(now))
        .length;
    final activeBorrowedIds = _loansList
        .where((loan) => loan.isActive)
        .map((loan) => loan.bookId)
        .toSet();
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
                    if (widget.isLoggedIn) _reloadLoans();
                  },
                  activeBorrowedBookIds: activeBorrowedIds,
                  bookmarkedBookIds: _savedBookIds,
                  onToggleBookmark: _toggleBookmark,
                  onOpenSavedBooks: _openSavedBooks,
                  savedCount: _savedBooks.length,
                  onOpenLoans: () => _selectTab(1),
                ),
              ),
              _KeepAliveTab(child: _buildLoansTab()),
              _KeepAliveTab(child: _buildProfileTab()),
            ],
          ),
          bottomNavigationBar: _HomeBottomNav(
            selectedIndex: _selectedTab,
            onSelected: _onNavSelected,
            activeLoansCount: activeLoansCount,
            hasOverdueLoans: overdueLoansCount > 0,
          ),
        ),
      ),
    );
  }
}

enum _GuestPromptKind { borrow, loans }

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
    this.activeBorrowedBookIds = const {},
    this.bookmarkedBookIds = const {},
    this.onToggleBookmark,
    this.onOpenSavedBooks,
    this.savedCount = 0,
    this.onOpenLoans,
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
  final Set<String> activeBorrowedBookIds;
  final Set<String> bookmarkedBookIds;
  final ValueChanged<Book>? onToggleBookmark;
  final VoidCallback? onOpenSavedBooks;
  final int savedCount;
  final VoidCallback? onOpenLoans;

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
      itemBuilder: (context, index) => const CatalogSkeletonCard(),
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
        final isBorrowed = widget.activeBorrowedBookIds.contains(book.id);
        final isBookmarked = widget.bookmarkedBookIds.contains(book.id);
        return BookCard(
          book: book,
          index: _paged ? (_page - 1) * _pageLimit + index : index,
          fillHeight: true,
          isBorrowed: isBorrowed,
          isBookmarked: isBookmarked,
          onBookmarkTap: widget.onToggleBookmark == null
              ? null
              : () => widget.onToggleBookmark!(book),
          onTap: () => BookDetailSheet.show(
            context,
            book: book,
            isBorrowed: isBorrowed,
            isBookmarked: isBookmarked,
            onBookmarkTap: widget.onToggleBookmark == null
                ? null
                : () => widget.onToggleBookmark!(book),
            onOpenLoans: widget.onOpenLoans,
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
            RefreshIndicator(
              onRefresh: () async {
                await Future.wait([
                  _load(_searchController.text, _paged ? _page : 1),
                  _loadGenres(),
                ]);
              },
              child: ListView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                HomeHeader(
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
                          if (widget.savedCount > 0 &&
                              widget.onOpenSavedBooks != null) ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: ActionChip(
                                avatar: const Icon(
                                  Icons.bookmark,
                                  size: 16,
                                  color: BookVaultColors.primary,
                                ),
                                label: Text("Disimpan (${widget.savedCount})"),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.padded,
                                backgroundColor: BookVaultColors.accentSoft,
                                side: const BorderSide(
                                  color: BookVaultColors.primary,
                                ),
                                labelStyle: const TextStyle(
                                  color: BookVaultColors.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    BookVaultRadii.pill,
                                  ),
                                ),
                                onPressed: widget.onOpenSavedBooks,
                              ),
                            ),
                          ],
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
                              CatalogPager(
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

class _HomeBottomNav extends StatelessWidget {
  const _HomeBottomNav({
    required this.selectedIndex,
    required this.onSelected,
    this.activeLoansCount = 0,
    this.hasOverdueLoans = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final int activeLoansCount;
  final bool hasOverdueLoans;

  Widget _loansIcon({required bool selected}) {
    final icon = Icon(selected ? Icons.menu_book : Icons.menu_book_outlined);
    if (activeLoansCount <= 0) return icon;
    return Badge.count(
      count: activeLoansCount,
      backgroundColor: hasOverdueLoans
          ? BookVaultColors.danger
          : BookVaultColors.primary,
      textColor: BookVaultColors.onPrimary,
      child: icon,
    );
  }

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
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: "Beranda",
          ),
          NavigationDestination(
            icon: _loansIcon(selected: false),
            selectedIcon: _loansIcon(selected: true),
            label: "Pinjaman",
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: "Akun",
          ),
        ],
      ),
    );
  }
}
