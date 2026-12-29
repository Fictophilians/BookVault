import "package:flutter/material.dart";

import "../models/book_filter.dart";
import "../theme.dart";
import "section_label.dart";

/// Bottom sheet for editing catalog genre, availability, and sort order.
/// Returns the applied [BookFilter], or null if dismissed.
class CatalogFilterSheet extends StatefulWidget {
  const CatalogFilterSheet({
    super.key,
    required this.initialFilter,
    required this.genres,
  });

  final BookFilter initialFilter;
  final List<String> genres;

  static Future<BookFilter?> show(
    BuildContext context, {
    required BookFilter initialFilter,
    required List<String> genres,
  }) {
    return showModalBottomSheet<BookFilter>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) =>
          CatalogFilterSheet(initialFilter: initialFilter, genres: genres),
    );
  }

  @override
  State<CatalogFilterSheet> createState() => _CatalogFilterSheetState();
}

class _CatalogFilterSheetState extends State<CatalogFilterSheet> {
  late BookFilter _draft = widget.initialFilter;

  void _reset() {
    setState(() => _draft = BookFilter.empty);
  }

  @override
  Widget build(BuildContext context) {
    final selectedGenre = _draft.normalizedGenre;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Filter & Urutkan",
                    style: bookVaultSerif(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _draft.hasActiveFilters ? _reset : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                  ),
                  child: const Text("Reset"),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const SectionLabel(label: "Ketersediaan"),
            const SizedBox(height: 10),
            Material(
              color: BookVaultColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BookVaultRadii.card),
                side: const BorderSide(color: BookVaultColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                value: _draft.availableOnly,
                onChanged: (value) =>
                    setState(() => _draft = _draft.copyWith(availableOnly: value)),
                title: const Text(
                  "Hanya buku tersedia",
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  "Sembunyikan buku yang sedang habis dipinjam",
                  style: TextStyle(fontSize: 12.5, color: BookVaultColors.muted),
                ),
                activeThumbColor: BookVaultColors.primary,
              ),
            ),
            if (widget.genres.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionLabel(label: "Genre"),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SheetOptionChip(
                    label: "Semua genre",
                    selected: selectedGenre == null,
                    onTap: () => setState(
                      () => _draft = _draft.copyWith(clearGenre: true),
                    ),
                  ),
                  for (final genre in widget.genres)
                    _SheetOptionChip(
                      label: genre,
                      selected:
                          selectedGenre != null &&
                          selectedGenre.toLowerCase() == genre.toLowerCase(),
                      onTap: () => setState(
                        () => _draft = _draft.copyWith(genre: genre),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            const SectionLabel(label: "Urutkan"),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in BookSort.values)
                  _SheetOptionChip(
                    label: option.label,
                    selected: _draft.sort == option,
                    onTap: () => setState(
                      () => _draft = _draft.copyWith(sort: option),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_draft),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: const Text("Terapkan"),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetOptionChip extends StatelessWidget {
  const _SheetOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: selected ? BookVaultColors.primary : BookVaultColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
