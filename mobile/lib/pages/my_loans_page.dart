import "package:flutter/material.dart";
import "package:intl/intl.dart";

import "../models/loan.dart";
import "../theme.dart";
import "../widgets/state_panel.dart";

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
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
      return (loan.fineAmount ?? 0) > 0 ? BookVaultColors.warning : BookVaultColors.success;
    }
    return DateTime.now().isAfter(loan.dueAt) ? BookVaultColors.danger : BookVaultColors.muted;
  }

  Widget _loanTile(Loan loan) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(color: BookVaultColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(loan.bookTitle.isEmpty ? "Buku" : loan.bookTitle, style: textTheme.titleLarge),
          if (loan.bookAuthor.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(loan.bookAuthor, style: const TextStyle(color: BookVaultColors.muted)),
          ],
          const SizedBox(height: 8),
          Text(
            _statusText(loan),
            style: TextStyle(color: _statusColor(loan), fontWeight: FontWeight.w600),
          ),
          if (loan.isActive) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => _confirmReturn(loan),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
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

    return Scaffold(
      appBar: AppBar(title: const Text("Pinjaman Saya")),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _hasError
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: StatePanel(
                        icon: Icons.cloud_off_outlined,
                        iconColor: BookVaultColors.danger,
                        title: "Pinjaman tidak bisa dimuat",
                        message: "Terjadi masalah saat mengambil data pinjaman. Coba lagi sebentar.",
                        action: FilledButton(onPressed: _load, child: const Text("Coba lagi")),
                      ),
                    ),
                  )
                : _loans.isEmpty
                    ? const Center(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(24),
                          child: StatePanel(
                            icon: Icons.menu_book_outlined,
                            title: "Belum ada pinjaman",
                            message: "Pinjam buku dari katalog untuk mulai membaca.",
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          if (active.isNotEmpty) ...[
                            Text("Aktif", style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 12),
                            for (final loan in active) ...[_loanTile(loan), const SizedBox(height: 12)],
                          ],
                          if (returned.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text("Riwayat", style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 12),
                            for (final loan in returned) ...[_loanTile(loan), const SizedBox(height: 12)],
                          ],
                        ],
                      ),
      ),
    );
  }
}
