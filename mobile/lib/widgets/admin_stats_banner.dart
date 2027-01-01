import "package:flutter/material.dart";
import "package:intl/intl.dart";

import "../models/admin_stats.dart";
import "../theme.dart";

/// Compact editorial summary strip rendered inside the admin panel.
/// Uses a single horizontally scrollable row on narrow screens (< 600px) so it
/// never crowds the catalog/loans list, and five equal columns on wide screens.
class AdminStatsBanner extends StatelessWidget {
  const AdminStatsBanner({
    super.key,
    required this.stats,
    this.isLoading = false,
  });

  final AdminStats? stats;
  final bool isLoading;

  String _formatRupiah(int amount) {
    final formatted = NumberFormat.decimalPattern("id_ID").format(amount);
    return "Rp$formatted";
  }

  @override
  Widget build(BuildContext context) {
    final data = stats;
    final overdue = data?.overdueLoans ?? 0;
    final items = [
      (
        label: "Judul buku",
        value: data == null ? "—" : "${data.totalBooks}",
        color: BookVaultColors.ink,
        accent: false,
      ),
      (
        label: "Salinan siap",
        value: data == null
            ? "—"
            : "${data.availableCopies}/${data.totalCopies}",
        color: BookVaultColors.primary,
        accent: false,
      ),
      (
        label: "Pinjam aktif",
        value: data == null ? "—" : "${data.activeLoans}",
        color: BookVaultColors.ink,
        accent: false,
      ),
      (
        label: "Telat",
        value: data == null ? "—" : "$overdue",
        color: overdue > 0 ? BookVaultColors.danger : BookVaultColors.ink,
        accent: overdue > 0,
      ),
      (
        label: "Total denda",
        value: data == null ? "—" : _formatRupiah(data.totalFines),
        color: (data?.totalFines ?? 0) > 0
            ? BookVaultColors.warning
            : BookVaultColors.ink,
        accent: false,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 600;
        const spacing = 10.0;

        final tiles = [
          for (final item in items)
            _StatTile(
              label: item.label,
              value: item.value,
              valueColor: item.color,
              showAlertIcon: item.accent,
            ),
        ];

        final content = wide
            ? Row(
                children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(width: spacing),
                    Expanded(child: tiles[i]),
                  ],
                ],
              )
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    for (var i = 0; i < tiles.length; i++) ...[
                      if (i > 0) const SizedBox(width: spacing),
                      SizedBox(
                        width: i == tiles.length - 1 ? 136 : 112,
                        child: tiles[i],
                      ),
                    ],
                  ],
                ),
              );

        return Semantics(
          label: isLoading
              ? "Memuat ringkasan perpustakaan"
              : "Ringkasan statistik perpustakaan",
          child: content,
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.showAlertIcon,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool showAlertIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(
          color: showAlertIcon
              ? BookVaultColors.danger
              : BookVaultColors.border,
          width: showAlertIcon ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (showAlertIcon) ...[
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: BookVaultColors.danger,
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bookVaultDisplay(
                    fontSize: 21,
                    color: valueColor,
                    height: 1.05,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: bookVaultMono(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.9,
              color: BookVaultColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
