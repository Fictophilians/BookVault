import "package:flutter/material.dart";

import "models/app_user.dart";
import "models/book.dart";
import "pages/admin_page.dart";
import "pages/catalog_page.dart";
import "pages/login_page.dart";
import "pages/my_loans_page.dart";
import "services/api_client.dart";
import "services/token_storage.dart";
import "theme.dart";

void main() {
  runApp(const BookVaultApp());
}

class BookVaultApp extends StatefulWidget {
  const BookVaultApp({super.key, this.booksFetcher, this.tokenStorage, this.borrowBookOverride});

  final BooksFetcher? booksFetcher;
  final TokenStorage? tokenStorage;
  final Future<void> Function(Book book)? borrowBookOverride;

  @override
  State<BookVaultApp> createState() => _BookVaultAppState();
}

class _BookVaultAppState extends State<BookVaultApp> {
  late final TokenStorage _tokenStorage = widget.tokenStorage ?? TokenStorage();
  final _navigatorKey = GlobalKey<NavigatorState>();
  String? _token;
  String? _role;

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    String? token;
    String? role;
    try {
      token = await _tokenStorage.read();
    } catch (_) {
      // Secure storage unavailable (e.g. in tests): stay logged out.
    }
    try {
      role = await _tokenStorage.readRole();
    } catch (_) {
      role = null;
    }
    if (!mounted) return;
    setState(() {
      _token = token;
      _role = role;
    });
  }

  Future<void> _openLogin() async {
    await _navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => LoginPage(
          onSuccess: (AuthSession session) async {
            await _tokenStorage.write(session.token);
            await _tokenStorage.writeRole(session.user.role);
            if (!mounted) return;
            setState(() {
              _token = session.token;
              _role = session.user.role;
            });
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
      ),
    );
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
              ({required title, required author, required genre, required copiesTotal}) =>
                  client.createAdminBook(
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
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: "BookVault",
      debugShowCheckedModeBanner: false,
      theme: buildBookVaultTheme(),
      home: CatalogPage(
        fetcher: widget.booksFetcher,
        isLoggedIn: _token != null,
        onLoginTap: _openLogin,
        onLogout: _logout,
        onBorrow: _borrowBook,
        onOpenLoans: _openLoans,
        isAdmin: _role == "ADMIN",
        onOpenAdmin: _openAdmin,
      ),
    );
  }
}
