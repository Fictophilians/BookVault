import "package:flutter/material.dart";

import "../theme.dart";

/// Compact page-number pager for logged-in members: symbol arrows plus the
/// current page and its neighbours (first/last pinned with ellipses).
/// Every target stays at least 44px.
class CatalogPager extends StatelessWidget {
  const CatalogPager({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onPageSelected,
  });

  final int page;
  final int totalPages;
  final ValueChanged<int> onPageSelected;

  List<int?> _visiblePages() {
    if (totalPages <= 5) {
      return [for (var p = 1; p <= totalPages; p++) p];
    }
    final pages = <int>{
      1,
      totalPages,
      page - 1,
      page,
      page + 1,
    }.where((p) => p >= 1 && p <= totalPages).toList()..sort();
    final result = <int?>[];
    for (var i = 0; i < pages.length; i++) {
      if (i > 0 && pages[i] - pages[i - 1] > 1) result.add(null);
      result.add(pages[i]);
    }
    return result;
  }

  Widget _pageButton(int target, {required bool current}) {
    return Semantics(
      button: true,
      selected: current,
      label: "Halaman $target",
      child: Material(
        color: current ? BookVaultColors.primary : BookVaultColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BookVaultRadii.control),
          side: BorderSide(
            color: current ? BookVaultColors.primary : BookVaultColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: current ? null : () => onPageSelected(target),
          child: Container(
            key: ValueKey("page-$target"),
            width: 44,
            height: 44,
            alignment: Alignment.center,
            child: Text(
              "$target",
              style: TextStyle(
                color: current
                    ? BookVaultColors.onPrimary
                    : BookVaultColors.ink,
                fontSize: 14,
                fontWeight: current ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _arrowButton({
    required IconData icon,
    required String tooltip,
    required int target,
    required bool enabled,
  }) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        key: ValueKey(tooltip),
        onPressed: enabled ? () => onPageSelected(target) : null,
        icon: Icon(icon, size: 20),
        color: BookVaultColors.primary,
        disabledColor: BookVaultColors.muted.withValues(alpha: 0.4),
        style: IconButton.styleFrom(
          backgroundColor: BookVaultColors.surface,
          side: const BorderSide(color: BookVaultColors.border),
          minimumSize: const Size(44, 44),
          maximumSize: const Size(44, 44),
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: "Navigasi halaman katalog, halaman $page dari $totalPages",
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          _arrowButton(
            icon: Icons.chevron_left,
            tooltip: "Sebelumnya",
            target: page - 1,
            enabled: page > 1,
          ),
          for (final entry in _visiblePages()) ...[
            if (entry == null)
              const SizedBox(
                width: 24,
                height: 44,
                child: Center(
                  child: Text(
                    "…",
                    style: TextStyle(
                      color: BookVaultColors.muted,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else
              _pageButton(entry, current: entry == page),
          ],
          _arrowButton(
            icon: Icons.chevron_right,
            tooltip: "Berikutnya",
            target: page + 1,
            enabled: page < totalPages,
          ),
        ],
      ),
    );
  }
}
