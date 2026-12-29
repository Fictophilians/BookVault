import "package:flutter/material.dart";

import "../models/book_filter.dart";
import "../theme.dart";

/// Horizontal quick-filter chip strip for the catalog: opens the full filter
/// sheet (with active count badge), toggles availability, selects a genre, and
/// clears active filters in one tap.
class CatalogFilterBar extends StatelessWidget {
  const CatalogFilterBar({
    super.key,
    required this.filter,
    required this.genres,
    required this.onOpenSheet,
    required this.onFilterChanged,
    required this.onReset,
  });

  final BookFilter filter;
  final List<String> genres;
  final VoidCallback onOpenSheet;
  final ValueChanged<BookFilter> onFilterChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final activeCount = filter.activeFilterCount;
    final selectedGenre = filter.normalizedGenre;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterTriggerChip(activeCount: activeCount, onTap: onOpenSheet),
          const SizedBox(width: 8),
          _QuickChip(
            label: "Tersedia",
            selected: filter.availableOnly,
            icon: filter.availableOnly ? Icons.check_circle_outline : null,
            onTap: () => onFilterChanged(
              filter.copyWith(availableOnly: !filter.availableOnly),
            ),
          ),
          for (final genre in genres) ...[
            const SizedBox(width: 8),
            _QuickChip(
              label: genre,
              selected:
                  selectedGenre != null &&
                  selectedGenre.toLowerCase() == genre.toLowerCase(),
              onTap: () {
                final isSelected =
                    selectedGenre != null &&
                    selectedGenre.toLowerCase() == genre.toLowerCase();
                onFilterChanged(
                  isSelected
                      ? filter.copyWith(clearGenre: true)
                      : filter.copyWith(genre: genre),
                );
              },
            ),
          ],
          if (filter.hasActiveFilters) ...[
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.close, size: 16),
              label: const Text("Reset"),
              style: TextButton.styleFrom(
                foregroundColor: BookVaultColors.danger,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterTriggerChip extends StatelessWidget {
  const _FilterTriggerChip({required this.activeCount, required this.onTap});

  final int activeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = activeCount > 0;
    return Semantics(
      button: true,
      label: active
          ? "Filter buku, $activeCount filter aktif"
          : "Filter buku",
      child: Material(
        color: active ? BookVaultColors.ink : BookVaultColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BookVaultRadii.pill),
          side: BorderSide(
            color: active ? BookVaultColors.ink : BookVaultColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune,
                    size: 16,
                    color: active
                        ? BookVaultColors.onInk
                        : BookVaultColors.ink,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "Filter",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: active
                          ? BookVaultColors.onInk
                          : BookVaultColors.ink,
                    ),
                  ),
                  if (active) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: BookVaultColors.primary,
                        borderRadius: BorderRadius.circular(
                          BookVaultRadii.pill,
                        ),
                      ),
                      child: Text(
                        "$activeCount",
                        style: const TextStyle(
                          color: BookVaultColors.onPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? BookVaultColors.accentSoft : BookVaultColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BookVaultRadii.pill),
        side: BorderSide(
          color: selected ? BookVaultColors.primary : BookVaultColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected
                        ? BookVaultColors.primary
                        : BookVaultColors.muted,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? BookVaultColors.primary
                        : BookVaultColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
