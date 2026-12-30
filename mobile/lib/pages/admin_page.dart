import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:google_fonts/google_fonts.dart";

import "../services/api_client.dart";
import "../theme.dart";
import "../widgets/vault_page_header.dart";
import "admin_books_page.dart";
import "admin_loans_page.dart";

class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.booksFetcher,
    required this.createBook,
    this.updateBookCopies,
    required this.loansFetcher,
    required this.onForceReturn,
  });

  final BooksFetcher booksFetcher;
  final CreateBookFn createBook;
  final UpdateBookCopiesFn? updateBookCopies;
  final AdminLoansFetcher loansFetcher;
  final AdminLoanReturner onForceReturn;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: BookVaultColors.paper,
          body: Column(
            children: [
              VaultPageHeader(
                eyebrow: "Kelola Perpustakaan",
                title: "Panel Admin",
                subtitle:
                    "Tambahkan buku baru dan selesaikan pinjaman bermasalah.",
                bottom: TabBar(
                  tabs: const [
                    Tab(text: "Buku"),
                    Tab(text: "Pinjaman"),
                  ],
                  labelColor: BookVaultColors.onInk,
                  unselectedLabelColor: BookVaultColors.onInkMuted,
                  labelStyle: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  indicatorColor: BookVaultColors.brassBright,
                  indicatorSize: TabBarIndicatorSize.label,
                  indicatorWeight: 3,
                  dividerColor: Colors.transparent,
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    AdminBooksPage(
                      fetcher: booksFetcher,
                      onCreate: createBook,
                      onUpdateCopies: updateBookCopies,
                    ),
                    AdminLoansPage(
                      fetcher: loansFetcher,
                      onForceReturn: onForceReturn,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
