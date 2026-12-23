import "package:flutter/material.dart";

import "pages/catalog_page.dart";
import "pages/login_page.dart";
import "services/api_client.dart";
import "services/token_storage.dart";
import "theme.dart";

void main() {
  runApp(const BookVaultApp());
}

class BookVaultApp extends StatefulWidget {
  const BookVaultApp({super.key, this.booksFetcher, this.tokenStorage});

  final BooksFetcher? booksFetcher;
  final TokenStorage? tokenStorage;

  @override
  State<BookVaultApp> createState() => _BookVaultAppState();
}

class _BookVaultAppState extends State<BookVaultApp> {
  late final TokenStorage _tokenStorage = widget.tokenStorage ?? TokenStorage();
  String? _token;

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    try {
      final token = await _tokenStorage.read();
      if (!mounted) return;
      setState(() => _token = token);
    } catch (_) {
      // Secure storage unavailable (e.g. in tests): stay logged out.
    }
  }

  Future<void> _openLogin() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => LoginPage(
          onSuccess: (token) async {
            await _tokenStorage.write(token);
            if (!mounted) return;
            setState(() => _token = token);
            if (context.mounted) Navigator.of(context).pop();
          },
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
    setState(() => _token = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "BookVault",
      debugShowCheckedModeBanner: false,
      theme: buildBookVaultTheme(),
      home: CatalogPage(
        fetcher: widget.booksFetcher,
        isLoggedIn: _token != null,
        onLoginTap: _openLogin,
        onLogout: _logout,
      ),
    );
  }
}
