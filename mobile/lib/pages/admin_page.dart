import "package:flutter/material.dart";

import "../services/api_client.dart";
import "admin_books_page.dart";
import "admin_loans_page.dart";

class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.booksFetcher,
    required this.createBook,
    required this.loansFetcher,
    required this.onForceReturn,
  });

  final BooksFetcher booksFetcher;
  final CreateBookFn createBook;
  final AdminLoansFetcher loansFetcher;
  final AdminLoanReturner onForceReturn;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Panel Admin"),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.menu_book_outlined), text: "Buku"),
              Tab(icon: Icon(Icons.receipt_long_outlined), text: "Pinjaman"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            AdminBooksPage(fetcher: booksFetcher, onCreate: createBook),
            AdminLoansPage(fetcher: loansFetcher, onForceReturn: onForceReturn),
          ],
        ),
      ),
    );
  }
}
