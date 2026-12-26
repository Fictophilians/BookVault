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

class MyLoansPage extends StatefulWidget {
  const MyLoansPage({super.key, required this.fetcher, required this.onReturn});

  final LoansFetcher fetcher;
  final LoanReturner onReturn;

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

  Future<void> _confirmReturn(Loan loan) async {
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
    if (confirmed != true || !mounted) return;
    try {
      await widget.onReturn(loan);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Buku berhasil dikembalikan.")),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  String _statusText(Loan loan) {
    final now = DateTime.now();
    if (loan.returnedAt != null) {
      final fine = loan.fineAmount ?? 0;
      return fine > 0 ? "Kembali telat · Denda Rp$fine" : "Sudah dikembalikan";
    }
    if (now.isAfter(loan.dueAt)) {
      final lateDays = (now.difference(loan.dueAt).inHours / 24).ceil();
      return "Telat $lateDays hari";
    }
    return "Batas kembali: ${DateFormat("d MMM yyyy").format(loan.dueAt)}";
  }

  Color _statusColor(Loan loan) {
    if (loan.returnedAt != null) {
      return (loan.fineAmount ?? 0) > 0
          ? BookVaultColors.warning
          : BookVaultColors.success;
    }
    return DateTime.now().isAfter(loan.dueAt)
        ? BookVaultColors.danger
        : BookVaultColors.muted;
  }

  Widget _loanTile(Loan loan) {
    final statusColor = _statusColor(loan);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(color: BookVaultColors.border),
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            loan.bookTitle.isEmpty ? "Buku" : loan.bookTitle,
            style: bookVaultSerif(
              fontSize: 18,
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
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ],
          const SizedBox(height: 10),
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
                  _statusText(loan),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          if (loan.isActive) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => _confirmReturn(loan),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
              child: const Text("Kembalikan"),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _loans.where((loan) => loan.isActive).toList();
    final returned = _loans.where((loan) => !loan.isActive).toList();
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 600 ? 24.0 : 16.0;

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_hasError) {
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
                onPressed: _load,
                child: const Text("Coba lagi"),
              ),
            ),
          ),
        ),
      );
    } else if (_loans.isEmpty) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: const StatePanel(
              icon: Icons.menu_book_outlined,
              title: "Belum ada pinjaman",
              message: "Pinjam buku dari katalog untuk mulai membaca.",
            ),
          ),
        ),
      );
    } else {
      body = ListView(
        padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (active.isNotEmpty) ...[
                    SectionLabel(label: "Aktif", trailing: "${active.length}"),
                    const SizedBox(height: 12),
                    for (final loan in active) ...[
                      _loanTile(loan),
                      const SizedBox(height: 12),
                    ],
                  ],
                  if (returned.isNotEmpty) ...[
                    if (active.isNotEmpty) const SizedBox(height: 12),
                    SectionLabel(
                      label: "Riwayat",
                      trailing: "${returned.length}",
                    ),
                    const SizedBox(height: 12),
                    for (final loan in returned) ...[
                      _loanTile(loan),
                      const SizedBox(height: 12),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    }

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
            Expanded(child: SafeArea(top: false, child: body)),
          ],
        ),
      ),
    );
  }
}
