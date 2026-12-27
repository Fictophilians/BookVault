import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "models/app_user.dart";
import "models/book.dart";
import "pages/admin_page.dart";
import "pages/catalog_page.dart";
import "pages/login_page.dart";
import "pages/my_loans_page.dart";
import "pages/welcome_page.dart";
import "services/api_client.dart";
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
  });

  final BooksFetcher? booksFetcher;
  final TokenStorage? tokenStorage;
  final Future<void> Function(Book book)? borrowBookOverride;
  final Authenticator? authenticator;

  @override
  State<BookVaultApp> createState() => _BookVaultAppState();
}

class _BookVaultAppState extends State<BookVaultApp> {
  late final TokenStorage _tokenStorage = widget.tokenStorage ?? TokenStorage();
  final _navigatorKey = GlobalKey<NavigatorState>();
  String? _token;
  String? _role;
  String? _userName;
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
    if (!mounted) return;
    setState(() {
      _token = token;
      _role = role;
      _userName = (name == null || name.trim().isEmpty) ? null : name.trim();
      _authLoaded = true;
    });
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
            } catch (_) {
              // Keep the in-memory session even if persistence fails.
            }
            if (!mounted) return;
            final name = session.user.name.trim();
            setState(() {
              _token = session.token;
              _role = session.user.role;
              _userName = name.isEmpty ? null : name;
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

  void _openLoans() {
    final token = _token;
    if (token == null) {
      _openLogin();
      return;
    }
    final client = ApiClient();
    _navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => MyLoansPage(
          fetcher: () => client.fetchMyLoans(token),
          onReturn: (loan) => client.returnLoan(token, loan.id),
        ),
      ),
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
          loansFetcher: (status) => client.fetchAdminLoans(token, status),
          onForceReturn: (loan) => client.forceReturnLoan(token, loan.id),
        ),
      ),
    );
  }

  Future<void> _logout() async {
    try {
      await _tokenStorage.delete();
    } catch (_) {
      // Clear local state even if storage deletion fails.
    }
    if (!mounted) return;
    setState(() {
      _token = null;
      _role = null;
      _userName = null;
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
      fetcher: widget.booksFetcher,
      isLoggedIn: _token != null,
      userName: _userName,
      onLoginTap: _openLogin,
      onLogout: _logout,
      onBorrow: _borrowBook,
      onOpenLoans: _openLoans,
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
