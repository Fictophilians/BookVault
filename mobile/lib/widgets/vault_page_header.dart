import "package:flutter/material.dart";

import "../theme.dart";

/// Ink hero header for inner pages: back button, mono eyebrow, Anton title,
/// muted subtitle, and an optional bottom slot (for example admin tabs).
class VaultPageHeader extends StatelessWidget {
  const VaultPageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.bottom,
    this.onBack,
    this.showBack = true,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget? bottom;
  final VoidCallback? onBack;

  /// Bottom-nav tabs set this false: the tab itself is the way back.
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: BookVaultColors.ink,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(BookVaultRadii.sheet),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth >= 600 ? 24.0 : 16.0;
            final narrow = constraints.maxWidth < 360;
            return Padding(
              padding: EdgeInsets.fromLTRB(
                horizontal,
                showBack ? 8 : 20,
                horizontal,
                bottom == null ? 24 : 0,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showBack) ...[
                        Row(
                          children: [
                            IconButton(
                              tooltip: "Kembali",
                              onPressed:
                                  onBack ??
                                  () => Navigator.of(context).maybePop(),
                              icon: const Icon(Icons.arrow_back),
                              color: BookVaultColors.onInk,
                              style: IconButton.styleFrom(
                                backgroundColor: BookVaultColors.onInk
                                    .withValues(alpha: 0.08),
                                minimumSize: const Size(44, 44),
                                maximumSize: const Size(44, 44),
                                padding: EdgeInsets.zero,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],
                      Text(
                        eyebrow.toUpperCase(),
                        style: bookVaultMono(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.3,
                          color: BookVaultColors.onInkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        header: true,
                        child: Text(
                          title.toUpperCase(),
                          style: bookVaultDisplay(
                            fontSize: narrow ? 30 : 34,
                            color: BookVaultColors.onInk,
                            height: 1.04,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            color: BookVaultColors.onInkMuted,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (bottom != null) ...[
                        const SizedBox(height: 14),
                        bottom!,
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
