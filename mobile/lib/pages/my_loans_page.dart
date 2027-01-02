import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:intl/intl.dart";

import "../models/loan.dart";
import "../theme.dart";
import "../widgets/section_label.dart";
import "../widgets/state_panel.dart";
import "../widgets/vault_page_header.dart";

typedef LoansFetcher = Future<List<Loan>> Function();
typedef LoanReturner = Future<void> Function(Loan loan);
typedef LoanRenewer = Future<void> Function(Loan loan);

const _spineColors = [
  BookVaultColors.spineNovel,
  BookVaultColors.spineHistory,
  BookVaultColors.spineSelf,
  BookVaultColors.spineFantasy,
  BookVaultColors.spineMystery,
  BookVaultColors.spineGold,
];

String _initials(String title) {
  return title
      .split(RegExp(r"\s+"))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();
}

Color _spineFor(String title) {
  final seed = title.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
  return _spineColors[seed % _spineColors.length];
}

/// Full-page loans screen (kept for standalone use and tests). Inside the
/// home shell the same body is hosted as the Pinjaman tab via [MyLoansTab].
class MyLoansPage extends StatefulWidget {
  const MyLoansPage({
    super.key,
    required this.fetcher,
    required this.onReturn,
    this.onRenew,
  });

  final LoansFetcher fetcher;
  final LoanReturner onReturn;
  final LoanRenewer? onRenew;

  @override
  State<MyLoansPage> createState() => _MyLoansPageState();
}

class _MyLoansPageState extends State<MyLoansPage> {
  List<Loan> _loans = const [];
  bool _loading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final loans = await widget.fetcher();
      if (!mounted) return;
      setState(() {
        _loans = loans;
        _loading = false;
      });
    } catch (error) {
      debugPrint(error.toString());
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: BookVaultColors.paper,
        body: Column(
          children: [
            const VaultPageHeader(
              eyebrow: "Katalog Peminjaman",
              title: "Pinjaman Saya",
              subtitle: "Pantau tenggat dan kembalikan buku tepat waktu.",
            ),
            Expanded(
              child: MyLoansTab(
                loans: _loans,
                isLoading: _loading,
                hasError: _hasError,
                onRetry: _load,
                onRefresh: _load,
                onReturnLoan: widget.onReturn,
                onRenewLoan: widget.onRenew,
                onChanged: _load,
                showHeader: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _LoanStatusFilter { all, active, overdue, returned }

/// Loans body shared by the standalone page and the home-shell Pinjaman tab.
/// Data is owned by the caller so the tab and the profile statistics stay in
/// sync without refetching on every tab visit.
class MyLoansTab extends StatefulWidget {
  const MyLoansTab({
    super.key,
    required this.loans,
    required this.isLoading,
    required this.hasError,
    required this.onRetry,
    required this.onRefresh,
    required this.onReturnLoan,
    this.onRenewLoan,
    this.onChanged,
    this.onBrowseCatalog,
    this.showHeader = true,
  });

  final List<Loan> loans;
  final bool isLoading;
  final bool hasError;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final LoanReturner onReturnLoan;
  final LoanRenewer? onRenewLoan;
  final Future<void> Function()? onChanged;
  final VoidCallback? onBrowseCatalog;
  final bool showHeader;

  @override
  State<MyLoansTab> createState() => _MyLoansTabState();
}

class _MyLoansTabState extends State<MyLoansTab> {
  final _searchController = TextEditingController();
  _LoanStatusFilter _filter = _LoanStatusFilter.all;
  String _query = "";

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesQuery(Loan loan) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return loan.bookTitle.toLowerCase().contains(q) ||
        loan.bookAuthor.toLowerCase().contains(q);
  }

  List<Loan> get loans => widget.loans;
  bool get isLoading => widget.isLoading;
  bool get hasError => widget.hasError;
  VoidCallback get onRetry => widget.onRetry;
  Future<void> Function() get onRefresh => widget.onRefresh;
  LoanReturner get onReturnLoan => widget.onReturnLoan;
  LoanRenewer? get onRenewLoan => widget.onRenewLoan;
  Future<void> Function()? get onChanged => widget.onChanged;
  VoidCallback? get onBrowseCatalog => widget.onBrowseCatalog;
  bool get showHeader => widget.showHeader;

  Future<void> _confirmReturn(BuildContext context, Loan loan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Kembalikan buku?"),
        content: Text("${loan.bookTitle} akan ditandai sudah kembali."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Batal"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text("Kembalikan"),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await onReturnLoan(loan);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Buku berhasil dikembalikan.")),
      );
      await onChanged?.call();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _confirmRenew(BuildContext context, Loan loan) async {
    final renewer = onRenewLoan;
    if (renewer == null) return;
    final nextDue = loan.dueAt.add(const Duration(days: 7));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Perpanjang 7 hari?"),
        content: Text(
          'Batas kembali "${loan.bookTitle}" akan diperpanjang sampai ${DateFormat("d MMM yyyy").format(nextDue)}. Maksimal 1 kali perpanjangan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Batal"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text("Perpanjang"),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await renewer(loan);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Pinjaman diperpanjang 7 hari.")),
      );
      await onChanged?.call();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Widget _summaryChip(String text, {Color color = BookVaultColors.onInk}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: BookVaultColors.onInk.withValues(alpha: 0.08),
        border: Border.all(
          color: BookVaultColors.onInkMuted.withValues(alpha: 0.45),
        ),
        borderRadius: BorderRadius.circular(BookVaultRadii.pill),
      ),
      child: Text(
        text,
        style: bookVaultMono(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final active = loans.where((loan) => loan.isActive).toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final overdue = active.where((loan) => loan.isOverdueAt(now)).toList();
    final onTime = active.where((loan) => !loan.isOverdueAt(now)).toList();
    final returned = loans.where((loan) => !loan.isActive).toList()
      ..sort(
        (a, b) => (b.returnedAt ?? b.dueAt).compareTo(a.returnedAt ?? a.dueAt),
      );
    final fineTotal = returned.fold<int>(
      0,
      (sum, loan) => sum + (loan.fineAmount ?? 0),
    );
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 600 ? 24.0 : 16.0;

    Widget body;
    if (isLoading && loans.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (hasError && loans.isEmpty) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: StatePanel(
              icon: Icons.cloud_off_outlined,
              iconColor: BookVaultColors.danger,
              title: "Pinjaman tidak bisa dimuat",
              message:
                  "Terjadi masalah saat mengambil data pinjaman. Coba lagi sebentar.",
              action: FilledButton(
                onPressed: onRetry,
                child: const Text("Coba lagi"),
              ),
            ),
          ),
        ),
      );
    } else if (loans.isEmpty) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: StatePanel(
              icon: Icons.menu_book_outlined,
              title: "Belum ada pinjaman",
              message: "Pinjam buku dari katalog untuk mulai membaca.",
              action: onBrowseCatalog == null
                  ? null
                  : FilledButton(
                      onPressed: onBrowseCatalog,
                      child: const Text("Lihat katalog"),
                    ),
            ),
          ),
        ),
      );
    } else {
      final showOverdue = _filter == _LoanStatusFilter.all ||
          _filter == _LoanStatusFilter.active ||
          _filter == _LoanStatusFilter.overdue;
      final showOnTime = _filter == _LoanStatusFilter.all ||
          _filter == _LoanStatusFilter.active;
      final showReturned = _filter == _LoanStatusFilter.all ||
          _filter == _LoanStatusFilter.returned;
      final visibleOverdue = showOverdue
          ? overdue.where(_matchesQuery).toList()
          : const <Loan>[];
      final visibleOnTime = showOnTime
          ? onTime.where(_matchesQuery).toList()
          : const <Loan>[];
      final visibleReturned = showReturned
          ? returned.where(_matchesQuery).toList()
          : const <Loan>[];
      final hasVisible = visibleOverdue.isNotEmpty ||
          visibleOnTime.isNotEmpty ||
          visibleReturned.isNotEmpty;

      final filterChips = [
        (_LoanStatusFilter.all, "Semua (${loans.length})"),
        (_LoanStatusFilter.active, "Aktif (${active.length})"),
        (_LoanStatusFilter.overdue, "Telat (${overdue.length})"),
        (_LoanStatusFilter.returned, "Riwayat (${returned.length})"),
      ];

      var counter = 0;
      body = RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: "Cari judul atau penulis pinjaman…",
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: "Hapus pencarian",
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = "");
                                },
                                icon: const Icon(Icons.close),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          for (var i = 0; i < filterChips.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(filterChips[i].$2),
                              selected: _filter == filterChips[i].$1,
                              showCheckmark: false,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.padded,
                              selectedColor: BookVaultColors.accentSoft,
                              backgroundColor: BookVaultColors.surface,
                              side: BorderSide(
                                color: _filter == filterChips[i].$1
                                    ? BookVaultColors.primary
                                    : BookVaultColors.border,
                              ),
                              labelStyle: TextStyle(
                                color: _filter == filterChips[i].$1
                                    ? BookVaultColors.primary
                                    : BookVaultColors.ink,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  BookVaultRadii.pill,
                                ),
                              ),
                              onSelected: (selected) {
                                if (!selected) return;
                                setState(() => _filter = filterChips[i].$1);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!hasVisible)
                      StatePanel(
                        icon: _query.trim().isNotEmpty
                            ? Icons.search_off_outlined
                            : Icons.filter_list_off,
                        title: _query.trim().isNotEmpty
                            ? "Tidak ada pinjaman yang cocok"
                            : "Tidak ada pinjaman di kategori ini",
                        message: _query.trim().isNotEmpty
                            ? 'Tidak ditemukan hasil untuk "${_query.trim()}".'
                            : "Pilih kategori lain untuk melihat daftar pinjamanmu.",
                        action: OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _query = "";
                              _filter = _LoanStatusFilter.all;
                            });
                          },
                          child: Text(
                            _query.trim().isNotEmpty
                                ? "Reset pencarian"
                                : "Tampilkan semua",
                          ),
                        ),
                      ),
                    if (visibleOverdue.isNotEmpty) ...[
                      SectionLabel(
                        label: "Perlu perhatian",
                        trailing: "${visibleOverdue.length}",
                      ),
                      const SizedBox(height: 12),
                      for (final loan in visibleOverdue) ...[
                        _LoanCard(
                          loan: loan,
                          index: counter++,
                          now: now,
                          onReturn: () => _confirmReturn(context, loan),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                    if (visibleOnTime.isNotEmpty) ...[
                      if (visibleOverdue.isNotEmpty) const SizedBox(height: 10),
                      SectionLabel(
                        label: "Sedang dibaca",
                        trailing: "${visibleOnTime.length}",
                      ),
                      const SizedBox(height: 12),
                      for (final loan in visibleOnTime) ...[
                        _LoanCard(
                          loan: loan,
                          index: counter++,
                          now: now,
                          onReturn: () => _confirmReturn(context, loan),
                          onRenew: onRenewLoan == null
                              ? null
                              : () => _confirmRenew(context, loan),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                    if (visibleReturned.isNotEmpty) ...[
                      if (visibleOverdue.isNotEmpty || visibleOnTime.isNotEmpty)
                        const SizedBox(height: 10),
                      SectionLabel(
                        label: "Riwayat",
                        trailing: "${visibleReturned.length}",
                      ),
                      const SizedBox(height: 12),
                      for (final loan in visibleReturned) ...[
                        _LoanCard(
                          loan: loan,
                          index: counter++,
                          now: now,
                          onReturn: null,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!showHeader) return body;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VaultPageHeader(
          eyebrow: "Perpustakaanmu",
          title: "Pinjaman",
          subtitle: "Pantau tenggat dan kembalikan buku tepat waktu.",
          showBack: false,
          bottom: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _summaryChip("AKTIF ${active.length}/3"),
              if (overdue.isNotEmpty)
                _summaryChip(
                  "TELAT ${overdue.length}",
                  color: BookVaultColors.brassBright,
                ),
              if (fineTotal > 0) _summaryChip("DENDA RP$fineTotal"),
            ],
          ),
        ),
        Expanded(child: body),
      ],
    );
  }
}

class _LoanCard extends StatelessWidget {
  const _LoanCard({
    required this.loan,
    required this.index,
    required this.now,
    required this.onReturn,
    this.onRenew,
  });

  final Loan loan;
  final int index;
  final DateTime now;
  final VoidCallback? onReturn;
  final VoidCallback? onRenew;

  @override
  Widget build(BuildContext context) {
    final overdue = loan.isOverdueAt(now);
    final fine = loan.fineAmount ?? 0;
    final statusColor = loan.returnedAt != null
        ? (fine > 0 ? BookVaultColors.warning : BookVaultColors.success)
        : (overdue ? BookVaultColors.danger : BookVaultColors.muted);
    final statusText = _statusText(loan, now);
    final title = loan.bookTitle.isEmpty ? "Buku" : loan.bookTitle;
    final spine = _spineFor(title);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(
          color: overdue ? BookVaultColors.warning : BookVaultColors.border,
          width: overdue ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 46,
                height: 66,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: spine,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 6,
                      child: ColoredBox(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    Center(
                      child: ExcludeSemantics(
                        child: Text(
                          _initials(title),
                          style: bookVaultSerif(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: BookVaultColors.surface,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                (index + 1).toString().padLeft(2, "0"),
                style: bookVaultMono(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: bookVaultSerif(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                if (loan.bookAuthor.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    loan.bookAuthor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: BookVaultColors.muted,
                      fontSize: 12.5,
                      height: 1.3,
                    ),
                  ),
                ],
                if (loan.isActive) ...[
                  const SizedBox(height: 10),
                  _ProgressBar(loan: loan, now: now, overdue: overdue),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        "Pinjam ${DateFormat("d MMM").format(loan.borrowedAt)} · Batas ${DateFormat("d MMM yyyy").format(loan.dueAt)}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: bookVaultMono(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                        ),
                      ),
                      if (loan.isRenewed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: BookVaultColors.accentSoft,
                            borderRadius: BorderRadius.circular(
                              BookVaultRadii.pill,
                            ),
                          ),
                          child: Text(
                            "DIPERPANJANG",
                            style: bookVaultMono(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: BookVaultColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                    ),
                    if (loan.returnedAt != null && fine > 0) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: BookVaultColors.warning.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(
                              BookVaultRadii.pill,
                            ),
                          ),
                          child: Text(
                            "Rp$fine",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: bookVaultMono(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: BookVaultColors.warning,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (overdue) ...[
                  const SizedBox(height: 4),
                  Text(
                    "Denda berjalan ≈ Rp${loan.runningFineAt(now)}",
                    style: const TextStyle(
                      color: BookVaultColors.warning,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ],
                if (loan.isActive && onReturn != null) ...[
                  const SizedBox(height: 12),
                  if (overdue)
                    FilledButton(
                      onPressed: onReturn,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: const Text("Kembalikan sekarang"),
                    )
                  else ...[
                    OutlinedButton(
                      onPressed: onReturn,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: const Text("Kembalikan"),
                    ),
                    if (loan.canRenewAt(now) && onRenew != null) ...[
                      const SizedBox(height: 4),
                      TextButton.icon(
                        onPressed: onRenew,
                        icon: const Icon(Icons.update, size: 18),
                        label: const Text("Perpanjang 7 hari"),
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                      ),
                    ],
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _statusText(Loan loan, DateTime now) {
    if (loan.returnedAt != null) {
      return fineText(loan);
    }
    if (loan.isOverdueAt(now)) {
      return "Telat ${loan.lateDaysAt(now)} hari · batas ${DateFormat("d MMM yyyy").format(loan.dueAt)}";
    }
    final remaining = loan.dueAt.difference(now).inDays;
    return remaining <= 0
        ? "Batas kembali hari ini: ${DateFormat("d MMM yyyy").format(loan.dueAt)}"
        : "Batas kembali: ${DateFormat("d MMM yyyy").format(loan.dueAt)}";
  }

  String fineText(Loan loan) {
    final fine = loan.fineAmount ?? 0;
    return fine > 0 ? "Kembali telat · Denda Rp$fine" : "Sudah dikembalikan";
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.loan,
    required this.now,
    required this.overdue,
  });

  final Loan loan;
  final DateTime now;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final total = loan.dueAt.difference(loan.borrowedAt).inMinutes;
    final elapsed = now.difference(loan.borrowedAt).inMinutes;
    final fraction = total <= 0
        ? (overdue ? 1.0 : 0.0)
        : (elapsed / total).clamp(0.0, 1.0);
    final daysLeft = loan.dueAt.difference(now).inHours / 24;
    final color = overdue
        ? BookVaultColors.danger
        : (daysLeft <= 2 ? BookVaultColors.warning : BookVaultColors.primary);
    return ClipRRect(
      borderRadius: BorderRadius.circular(BookVaultRadii.pill),
      child: LinearProgressIndicator(
        value: fraction,
        minHeight: 6,
        backgroundColor: BookVaultColors.border,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}
