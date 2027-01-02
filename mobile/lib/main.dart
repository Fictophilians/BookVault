import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "models/app_user.dart";
import "models/book.dart";
import "models/loan.dart";
import "pages/admin_page.dart";
import "pages/catalog_page.dart";
import "pages/login_page.dart";
import "pages/welcome_page.dart";
import "services/api_client.dart";
import "services/avatar_service.dart";
import "services/bookmark_storage.dart";
import "services/token_storage.dart";
import "theme.dart";
import "widgets/brand_mark.dart";

void main() {
  runApp(const BookVaultApp());
}

class BookVaultApp extends StatefulWidget {
  const BookVaultApp({
    super.key,
    this.booksFetcher,
    this.tokenStorage,
    this.borrowBookOverride,
    this.authenticator,
    this.loansFetcher,
    this.loanReturner,
    this.loanRenewer,
    this.avatarService,
    this.avatarUploader,
    this.avatarDeleter,
    this.nameUpdater,
    this.passwordChanger,
    this.pagedBooksFetcher,
    this.filteredBooksFetcher,
    this.filteredPagedBooksFetcher,
    this.genresFetcher,
    this.meFetcher,
    this.bookmarkStorage,
  });

  final BooksFetcher? booksFetcher;
  final TokenStorage? tokenStorage;
  final Future<void> Function(Book book)? borrowBookOverride;
  final Authenticator? authenticator;
  final Future<List<Loan>> Function()? loansFetcher;
  final Future<void> Function(Loan loan)? loanReturner;
  final Future<void> Function(Loan loan)? loanRenewer;
  final AvatarService? avatarService;
  final Future<void> Function(String dataUrl)? avatarUploader;
  final Future<void> Function()? avatarDeleter;
  final Future<void> Function(String name)? nameUpdater;
  final Future<void> Function({
    required String currentPassword,
    required String newPassword,
  })?
  passwordChanger;
  final PagedBooksFetcher? pagedBooksFetcher;
  final FilteredBooksFetcher? filteredBooksFetcher;
  final FilteredPagedBooksFetcher? filteredPagedBooksFetcher;
  final GenresFetcher? genresFetcher;
  final Future<AppUser> Function(String token)? meFetcher;
  final BookmarkStorage? bookmarkStorage;

  @override
  State<BookVaultApp> createState() => _BookVaultAppState();
}

class _BookVaultAppState extends State<BookVaultApp> {
  late final TokenStorage _tokenStorage = widget.tokenStorage ?? TokenStorage();
  late final AvatarService _avatarService =
      widget.avatarService ?? LocalAvatarService();
  late final BookmarkStorage _bookmarkStorage =
      widget.bookmarkStorage ?? BookmarkStorage();
  final _navigatorKey = GlobalKey<NavigatorState>();
  String? _token;
  String? _role;
  String? _userId;
  String? _userName;
  String? _userEmail;
  String? _avatarPath;
  String? _avatarOwnerId;
  bool _authLoaded = false;
  bool _guestBrowsing = false;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    String? token;
    String? role;
    String? name;
    String? email;
    String? avatarPath;
    String? avatarOwnerId;
    try {
      token = await _tokenStorage.read();
    } catch (_) {
      // Secure storage unavailable (e.g. in tests): stay logged out.
      token = null;
    }
    try {
      role = await _tokenStorage.readRole();
    } catch (_) {
      role = null;
    }
    try {
      name = await _tokenStorage.readName();
    } catch (_) {
      name = null;
    }
    try {
      email = await _tokenStorage.readEmail();
    } catch (_) {
      email = null;
    }
    try {
      avatarPath = await _tokenStorage.readAvatarPath();
    } catch (_) {
      avatarPath = null;
    }
    try {
      avatarOwnerId = await _tokenStorage.readAvatarOwnerId();
    } catch (_) {
      avatarOwnerId = null;
    }
    if (!mounted) return;
    setState(() {
      _token = token;
      _role = role;
      _userName = (name == null || name.trim().isEmpty) ? null : name.trim();
      _userEmail = (email == null || email.trim().isEmpty)
          ? null
          : email.trim();
      _avatarPath = (avatarPath == null || avatarPath.trim().isEmpty)
          ? null
          : avatarPath.trim();
      _avatarOwnerId = (avatarOwnerId == null || avatarOwnerId.trim().isEmpty)
          ? null
          : avatarOwnerId.trim();
      _authLoaded = true;
    });
    // Saved session: pull the synced avatar from the backend when the local
    // file is gone (e.g. fresh install on a new device). Best effort only —
    // a network failure keeps the initials fallback and never blocks entry.
    if (_token != null && _avatarPath == null) {
      await _restoreSyncedAvatar(_token!);
    }
  }

  Future<void> _restoreSyncedAvatar(String token) async {
    try {
      final AppUser me;
      final fetcher = widget.meFetcher;
      if (fetcher != null) {
        me = await fetcher(token);
      } else {
        me = await ApiClient().fetchMe(token);
      }
      if (!mounted) return;
      final synced = me.avatarUrl;
      if (synced == null || synced.isEmpty) return;
      final localPath = await _avatarService.saveDataUrl(synced);
      if (localPath == null || !mounted) return;
      final ownerId = me.id.trim();
      try {
        await _tokenStorage.writeAvatarPath(localPath);
        if (ownerId.isNotEmpty) {
          await _tokenStorage.writeAvatarOwnerId(ownerId);
        }
      } catch (_) {
        // Keep the in-memory restore even if persistence fails.
      }
      if (!mounted) return;
      setState(() {
        _avatarPath = localPath;
        if (ownerId.isNotEmpty) _avatarOwnerId = ownerId;
      });
    } catch (_) {
      // Offline or stale token: initials fallback stays.
    }
  }

  Future<void> _openLogin() async {
    await _navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => LoginPage(
          authenticator: widget.authenticator,
          onSuccess: (AuthSession session) async {
            try {
              await _tokenStorage.write(session.token);
              await _tokenStorage.writeRole(session.user.role);
              await _tokenStorage.writeName(session.user.name);
              await _tokenStorage.writeEmail(session.user.email);
            } catch (_) {
              // Keep the in-memory session even if persistence fails.
            }
            if (!mounted) return;
            // Restore the backend-synced avatar, or retry uploading a local
            // photo that belongs to this same user. Both are best effort so
            // login still completes offline.
            var restoredAvatarPath = _avatarPath;
            var restoredAvatarOwnerId = _avatarOwnerId;
            final sessionUserId = session.user.id.trim();
            final syncedAvatar = session.user.avatarUrl;
            if (syncedAvatar != null && syncedAvatar.isNotEmpty) {
              try {
                final localPath = await _avatarService.saveDataUrl(
                  syncedAvatar,
                );
                if (localPath != null) {
                  restoredAvatarPath = localPath;
                  restoredAvatarOwnerId = sessionUserId.isEmpty
                      ? null
                      : sessionUserId;
                  await _tokenStorage.writeAvatarPath(localPath);
                  if (restoredAvatarOwnerId != null) {
                    await _tokenStorage.writeAvatarOwnerId(
                      restoredAvatarOwnerId,
                    );
                  } else {
                    await _tokenStorage.deleteAvatarOwnerId();
                  }
                }
              } catch (_) {
                // Keep the previously local avatar, if any.
              }
            } else if (_avatarPath != null &&
                sessionUserId.isNotEmpty &&
                _avatarOwnerId == sessionUserId) {
              try {
                final dataUrl = await _avatarService.readAsDataUrl(
                  _avatarPath!,
                );
                if (dataUrl != null) {
                  await _uploadAvatarToBackend(dataUrl, token: session.token);
                }
              } catch (_) {
                // Unsynced local photo stays local; retried next login.
              }
            } else if (_avatarPath != null) {
              // Local photo belongs to a different (or unknown) account:
              // never leak it into the newly logged-in profile.
              restoredAvatarPath = null;
              restoredAvatarOwnerId = null;
              try {
                await _tokenStorage.deleteAvatarPath();
                await _tokenStorage.deleteAvatarOwnerId();
              } catch (_) {
                // Best effort cleanup only.
              }
            }
            if (!mounted) return;
            final name = session.user.name.trim();
            final email = session.user.email.trim();
            setState(() {
              _token = session.token;
              _role = session.user.role;
              _userId = sessionUserId.isEmpty ? null : sessionUserId;
              _userName = name.isEmpty ? null : name;
              _userEmail = email.isEmpty ? null : email;
              _avatarPath = restoredAvatarPath;
              _avatarOwnerId = restoredAvatarOwnerId;
              _guestBrowsing = false;
            });
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  void _browseAsGuest() {
    setState(() => _guestBrowsing = true);
  }

  Future<void> _borrowBook(Book book) async {
    final token = _token;
    if (token == null) {
      await _openLogin();
      return;
    }
    if (widget.borrowBookOverride != null) {
      await widget.borrowBookOverride!(book);
      return;
    }
    await ApiClient().borrowBook(token, book.id);
  }

  Future<List<Loan>> _fetchMyLoans() {
    if (widget.loansFetcher != null) return widget.loansFetcher!();
    final token = _token;
    if (token == null) return Future.value(const []);
    return ApiClient().fetchMyLoans(token);
  }

  Future<void> _returnLoan(Loan loan) {
    if (widget.loanReturner != null) return widget.loanReturner!(loan);
    final token = _token;
    if (token == null) return Future.value();
    return ApiClient().returnLoan(token, loan.id);
  }

  Future<void> _renewLoan(Loan loan) {
    if (widget.loanRenewer != null) return widget.loanRenewer!(loan);
    final token = _token;
    if (token == null) return Future.value();
    return ApiClient().renewLoan(token, loan.id);
  }

  Future<void> _uploadAvatarToBackend(String dataUrl, {String? token}) async {
    if (widget.avatarUploader != null) {
      await widget.avatarUploader!(dataUrl);
      return;
    }
    final activeToken = token ?? _token;
    if (activeToken == null) throw StateError("Sesi tidak ada.");
    await ApiClient().uploadAvatar(activeToken, dataUrl);
  }

  Future<void> _deleteAvatarFromBackend() async {
    if (widget.avatarDeleter != null) {
      await widget.avatarDeleter!();
      return;
    }
    final token = _token;
    if (token == null) throw StateError("Sesi tidak ada.");
    await ApiClient().deleteAvatar(token);
  }

  Future<void> _updateProfileName(String name) async {
    final token = _token;
    if (token == null) throw StateError("Sesi tidak ada.");
    if (widget.nameUpdater != null) {
      await widget.nameUpdater!(name);
    } else {
      await ApiClient().updateProfileName(token, name);
    }
    try {
      await _tokenStorage.writeName(name);
    } catch (_) {
      // Keep the updated name in memory even if secure storage fails.
    }
    if (!mounted) return;
    setState(() => _userName = name);
  }

  Future<void> _changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = _token;
    if (token == null) throw StateError("Sesi tidak ada.");
    if (widget.passwordChanger != null) {
      await widget.passwordChanger!(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return;
    }
    await ApiClient().changePassword(
      token,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  void _openAdmin() {
    final token = _token;
    if (token == null || _role != "ADMIN") return;
    final client = ApiClient();
    _navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => AdminPage(
          booksFetcher: (search) => client.fetchBooks(search),
          createBook:
              ({
                required title,
                required author,
                required genre,
                required copiesTotal,
              }) => client.createAdminBook(
                token,
                title: title,
                author: author,
                genre: genre,
                copiesTotal: copiesTotal,
              ),
          updateBookCopies: (bookId, copiesTotal) =>
              client.updateAdminBookCopies(token, bookId, copiesTotal),
          updateBook:
              (
                bookId, {
                required title,
                required author,
                required genre,
                required copiesTotal,
              }) => client.updateAdminBook(
                token,
                bookId,
                title: title,
                author: author,
                genre: genre,
                copiesTotal: copiesTotal,
              ),
          deleteBook: (bookId) => client.deleteAdminBook(token, bookId),
          loansFetcher: (status) => client.fetchAdminLoans(token, status),
          onForceReturn: (loan) => client.forceReturnLoan(token, loan.id),
          statsFetcher: () => client.fetchAdminStats(token),
        ),
      ),
    );
  }

  Future<void> _handleAvatarChanged(String? path) async {
    if (!mounted) return;
    final ownerId = path == null ? null : _userId;
    setState(() {
      _avatarPath = path;
      _avatarOwnerId = ownerId;
    });
    try {
      if (path == null) {
        await _tokenStorage.deleteAvatarPath();
        await _tokenStorage.deleteAvatarOwnerId();
      } else {
        await _tokenStorage.writeAvatarPath(path);
        if (ownerId != null) {
          await _tokenStorage.writeAvatarOwnerId(ownerId);
        } else {
          await _tokenStorage.deleteAvatarOwnerId();
        }
      }
    } catch (_) {
      // Keep the in-memory avatar even if persistence fails.
    }
  }

  Future<void> _logout() async {
    final avatarPath = _avatarPath;
    if (avatarPath != null) {
      try {
        await _avatarService.deleteAvatar(avatarPath);
      } catch (_) {
        // Best effort: storage cleanup below still clears the path.
      }
    }
    try {
      await _tokenStorage.delete();
    } catch (_) {
      // Clear local state even if storage deletion fails.
    }
    if (!mounted) return;
    setState(() {
      _token = null;
      _role = null;
      _userId = null;
      _userName = null;
      _userEmail = null;
      _avatarPath = null;
      _avatarOwnerId = null;
      _guestBrowsing = false;
    });
  }

  Widget _buildHome() {
    if (!_authLoaded) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: const Scaffold(
          backgroundColor: BookVaultColors.primary,
          body: Center(
            child: BrandMark(
              markSize: 64,
              variant: BrandMarkVariant.onTeal,
              showWordmark: false,
            ),
          ),
        ),
      );
    }
    if (_token == null && !_guestBrowsing) {
      return WelcomePage(onStart: _openLogin, onBrowse: _browseAsGuest);
    }
    return CatalogPage(
      key: ValueKey("catalog-${_token != null}"),
      fetcher: widget.booksFetcher,
      isLoggedIn: _token != null,
      userName: _userName,
      userEmail: _userEmail,
      avatarPath: _avatarPath,
      avatarService: _avatarService,
      onAvatarChanged: _handleAvatarChanged,
      onUploadAvatar: _uploadAvatarToBackend,
      onDeleteAvatar: _deleteAvatarFromBackend,
      onUpdateName: _updateProfileName,
      onChangePassword: _changePassword,
      onLoginTap: _openLogin,
      onLogout: _logout,
      onBorrow: _borrowBook,
      loansFetcher: _fetchMyLoans,
      pagedFetcher: widget.pagedBooksFetcher,
      filteredBooksFetcher: widget.filteredBooksFetcher,
      filteredPagedBooksFetcher: widget.filteredPagedBooksFetcher,
      genresFetcher: widget.genresFetcher,
      onReturnLoan: _returnLoan,
      onRenewLoan: _renewLoan,
      bookmarkStorage: _bookmarkStorage,
      bookmarkOwnerKey: _token == null
          ? "guest"
          : (_userId ?? _userEmail ?? "member"),
      isAdmin: _role == "ADMIN",
      onOpenAdmin: _openAdmin,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: "BookVault",
      debugShowCheckedModeBanner: false,
      theme: buildBookVaultTheme(),
      home: _buildHome(),
    );
  }
}
