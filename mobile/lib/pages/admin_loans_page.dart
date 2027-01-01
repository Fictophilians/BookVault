import "package:flutter/material.dart";

import "../models/loan.dart";
import "../theme.dart";
import "../widgets/admin_loan_tile.dart";
import "../widgets/state_panel.dart";

typedef AdminLoansFetcher = Future<List<Loan>> Function(String status);
typedef AdminLoanReturner = Future<void> Function(Loan loan);

class AdminLoansPage extends StatefulWidget {
  const AdminLoansPage({
    super.key,
    required this.fetcher,
    required this.onForceReturn,
    this.onChanged,
  });

  final AdminLoansFetcher fetcher;
  final AdminLoanReturner onForceReturn;
  final Future<void> Function()? onChanged;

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
        content: Text(
          "${loan.bookTitle} milik ${loan.borrowerName} akan ditandai sudah kembali.",
        ),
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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text("Buku berhasil dikembalikan.")),
        );
      await _load();
      await widget.onChanged?.call();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 600 ? 24.0 : 16.0;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        for (var i = 0; i < _filters.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(_filters[i].$2),
                            selected: _status == _filters[i].$1,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            selectedColor: BookVaultColors.accentSoft,
                            backgroundColor: BookVaultColors.surface,
                            side: BorderSide(
                              color: _status == _filters[i].$1
                                  ? BookVaultColors.primary
                                  : BookVaultColors.border,
                            ),
                            labelStyle: TextStyle(
                              color: _status == _filters[i].$1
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
                              setState(() => _status = _filters[i].$1);
                              _load();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_loading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_hasError)
                    StatePanel(
                      icon: Icons.cloud_off_outlined,
                      iconColor: BookVaultColors.danger,
                      title: "Pinjaman tidak bisa dimuat",
                      message:
                          "Terjadi masalah saat mengambil data pinjaman. Coba lagi sebentar.",
                      action: OutlinedButton(
                        onPressed: _load,
                        child: const Text("Coba lagi"),
                      ),
                    )
                  else if (_loans.isEmpty)
                    const StatePanel(
                      icon: Icons.receipt_long_outlined,
                      title: "Tidak ada pinjaman untuk filter ini.",
                      message:
                          "Coba pilih filter lain atau tarik ke bawah untuk memuat ulang.",
                    )
                  else
                    for (var i = 0; i < _loans.length; i++) ...[
                      AdminLoanTile(
                        loan: _loans[i],
                        now: now,
                        onForceReturn: () => _confirmForceReturn(_loans[i]),
                      ),
                      const SizedBox(height: 14),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
