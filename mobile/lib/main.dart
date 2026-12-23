import "package:flutter/material.dart";

import "pages/catalog_page.dart";
import "services/api_client.dart";
import "theme.dart";

void main() {
  runApp(const BookVaultApp());
}

class BookVaultApp extends StatelessWidget {
  const BookVaultApp({super.key, this.booksFetcher});

  final BooksFetcher? booksFetcher;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "BookVault",
      debugShowCheckedModeBanner: false,
      theme: buildBookVaultTheme(),
      home: CatalogPage(fetcher: booksFetcher),
    );
  }
}
