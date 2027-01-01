import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:google_fonts/google_fonts.dart";

import "../models/admin_stats.dart";
import "../services/api_client.dart";
import "../theme.dart";
import "../widgets/admin_stats_banner.dart";
import "../widgets/vault_page_header.dart";
import "admin_books_page.dart";
import "admin_loans_page.dart";

typedef AdminStatsFetcher = Future<AdminStats> Function();

class AdminPage extends StatefulWidget {
  const AdminPage({
    super.key,
    required this.booksFetcher,
    required this.createBook,
    this.updateBookCopies,
    this.updateBook,
    this.deleteBook,
    required this.loansFetcher,
    required this.onForceReturn,
    this.statsFetcher,
  });

  final BooksFetcher booksFetcher;
  final CreateBookFn createBook;
  final UpdateBookCopiesFn? updateBookCopies;
  final UpdateBookFn? updateBook;
  final DeleteBookFn? deleteBook;
  final AdminLoansFetcher loansFetcher;
  final AdminLoanReturner onForceReturn;
  final AdminStatsFetcher? statsFetcher;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  AdminStats? _stats;
  bool _statsLoading = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final fetcher = widget.statsFetcher;
    if (fetcher == null) return;
    setState(() => _statsLoading = true);
    try {
      final stats = await fetcher();
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _statsLoading = false;
      });
    } catch (error) {
      debugPrint(error.toString());
      if (!mounted) return;
      setState(() => _statsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 600 ? 24.0 : 16.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: BookVaultColors.paper,
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              const SliverToBoxAdapter(
                child: VaultPageHeader(
                  eyebrow: "Kelola Perpustakaan",
                  title: "Panel Admin",
                  subtitle:
                      "Kelola koleksi buku, stok salinan, dan pinjaman anggota.",
                ),
              ),
              if (widget.statsFetcher != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 4),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: AdminStatsBanner(
                          stats: _stats,
                          isLoading: _statsLoading,
                        ),
                      ),
                    ),
                  ),
                ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _PinnedTabBarDelegate(
                  horizontalPadding: horizontal,
                ),
              ),
            ],
            body: TabBarView(
              children: [
                AdminBooksPage(
                  fetcher: widget.booksFetcher,
                  onCreate: widget.createBook,
                  onUpdateCopies: widget.updateBookCopies,
                  onUpdateBook: widget.updateBook,
                  onDeleteBook: widget.deleteBook,
                  onChanged: _loadStats,
                ),
                AdminLoansPage(
                  fetcher: widget.loansFetcher,
                  onForceReturn: widget.onForceReturn,
                  onChanged: _loadStats,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedTabBarDelegate({required this.horizontalPadding});

  final double horizontalPadding;

  static const double _height = 52;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BookVaultColors.paper,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent
                ? BookVaultColors.border
                : BookVaultColors.border.withValues(alpha: 0.7),
          ),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: TabBar(
              tabs: const [
                Tab(text: "Buku"),
                Tab(text: "Pinjaman"),
              ],
              labelColor: BookVaultColors.primary,
              unselectedLabelColor: BookVaultColors.muted,
              labelStyle: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              indicatorColor: BookVaultColors.primary,
              indicatorSize: TabBarIndicatorSize.label,
              indicatorWeight: 3,
              dividerColor: Colors.transparent,
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedTabBarDelegate oldDelegate) {
    return oldDelegate.horizontalPadding != horizontalPadding;
  }
}
