import "package:flutter/material.dart";
import "package:intl/intl.dart";

import "../models/loan.dart";
import "../theme.dart";
import "../widgets/state_panel.dart";

typedef AdminLoansFetcher = Future<List<Loan>> Function(String status);
typedef AdminLoanReturner = Future<void> Function(Loan loan);

class AdminLoansPage extends StatefulWidget {
  const AdminLoansPage({super.key, required this.fetcher, required this.onForceReturn});

  final AdminLoansFetcher fetcher;
  final AdminLoanReturner onForceReturn;

  @override
  State<AdminLoansPage> createState() => _AdminLoansPageState();
}

class _AdminLoansPageState extends State<AdminLoansPage> {
  static const _filters = [
    ("all", "Semua"),
    ("active", "Aktif"),
    ("overdue", "Terlambat"),
    ("returned", "Selesai"),
  ];

  List<Loan> _loans = const [];
  bool _loading = true;
  bool _hasError = false;
  String _status = "all";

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
      final loans = await widget.fetcher(_status);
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

  Future<void> _confirmForceReturn(Loan loan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Kembalikan paksa?"),
        content: Text("${loan.bookTitle} milik ${loan.borrowerName} akan ditandai sudah kembali."),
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
      await widget.onForceReturn(loan);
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

  bool _isOverdue(Loan loan) => loan.isActive && DateTime.now().isAfter(loan.dueAt);

  String _statusText(Loan loan) {
    final now = DateTime.now();
    if (loan.returnedAt != null) {
      final fine = loan.fineAmount ?? 0;
      return fine > 0 ? "Selesai · Denda Rp$fine" : "Selesai dikembalikan";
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
    return _isOverdue(loan) ? BookVaultColors.danger : BookVaultColors.muted;
  }

  Widget _loanTile(Loan loan) {
    final overdue = _isOverdue(loan);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(
          color: overdue ? BookVaultColors.warning : BookVaultColors.border,
          width: overdue ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loan.bookTitle.isEmpty ? "Buku" : loan.bookTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            loan.borrowerName.isEmpty
                ? loan.borrowerEmail
                : "${loan.borrowerName} · ${loan.borrowerEmail}",
            style: const TextStyle(color: BookVaultColors.muted),
          ),
          const SizedBox(height: 8),
          Text(
            _statusText(loan),
            style: TextStyle(color: _statusColor(loan), fontWeight: FontWeight.w600),
          ),
          if (loan.isActive) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => _confirmForceReturn(loan),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              child: const Text("Kembalikan paksa"),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (value, label) in _filters)
              ChoiceChip(
                label: Text(label),
                selected: _status == value,
                showCheckmark: false,
                selectedColor: BookVaultColors.accentSoft,
                backgroundColor: BookVaultColors.surface,
                side: BorderSide(
                  color: _status == value
                      ? BookVaultColors.primary
                      : BookVaultColors.border,
                ),
                labelStyle: TextStyle(
                  color: _status == value
                      ? BookVaultColors.primary
                      : BookVaultColors.ink,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                onSelected: (selected) {
                  if (!selected) return;
                  setState(() => _status = value);
                  _load();
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_hasError)
          StatePanel(
            icon: Icons.cloud_off_outlined,
            iconColor: BookVaultColors.danger,
            title: "Pinjaman tidak bisa dimuat",
            message: "Terjadi masalah saat mengambil data pinjaman. Coba lagi sebentar.",
            action: OutlinedButton(onPressed: _load, child: const Text("Coba lagi")),
          )
        else if (_loans.isEmpty)
          const StatePanel(
            icon: Icons.receipt_long_outlined,
            title: "Tidak ada pinjaman untuk filter ini.",
            message: "Coba pilih filter lain atau muat ulang daftar pinjaman.",
          )
        else
          for (final loan in _loans) ...[_loanTile(loan), const SizedBox(height: 12)],
      ],
    );
  }
}
