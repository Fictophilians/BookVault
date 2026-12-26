import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../theme.dart";
import "../widgets/brand_mark.dart";

/// Pre-auth splash: full-bleed library photo, BookVault stamp, condensed
/// headline, and two honest ways forward (start auth or browse as guest).
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, required this.onStart, required this.onBrowse});

  final VoidCallback onStart;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final ink = BookVaultColors.ink;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: ink,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              "assets/photos/welcome-library.jpg",
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (context, error, stackTrace) =>
                  const ColoredBox(color: BookVaultColors.ink),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.42, 1],
                  colors: [
                    ink.withValues(alpha: 0.50),
                    ink.withValues(alpha: 0.68),
                    ink.withValues(alpha: 0.94),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 36,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Spacer(flex: 2),
                            Semantics(
                              container: true,
                              label: "BookVault",
                              excludeSemantics: true,
                              child: Column(
                                children: [
                                  Container(
                                    width: 96,
                                    height: 96,
                                    decoration: BoxDecoration(
                                      color: BookVaultColors.paper,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: BookVaultColors.onInk
                                            .withValues(alpha: 0.55),
                                        width: 1.5,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: const BrandMark(
                                      markSize: 58,
                                      showWordmark: false,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    "BookVault",
                                    style: bookVaultSerif(
                                      fontSize: 28,
                                      color: BookVaultColors.onInk,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 30),
                            Center(
                              child: Container(
                                width: 48,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: BookVaultColors.brassBright,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Semantics(
                              header: true,
                              child: Text(
                                "PINJAM BUKU\nTANPA ANTRE.",
                                textAlign: TextAlign.center,
                                style: bookVaultDisplay(
                                  fontSize: 42,
                                  color: BookVaultColors.onInk,
                                  height: 1.03,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              "Katalog perpustakaan sekolah dalam satu genggaman. "
                              "Cari, pinjam, dan kembalikan tanpa harus menyusuri rak.",
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: BookVaultColors.onInkMuted,
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),
                            const Spacer(flex: 3),
                            FilledButton(
                              onPressed: onStart,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text("Mulai"),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward, size: 18),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: onBrowse,
                              style: TextButton.styleFrom(
                                foregroundColor: BookVaultColors.onInk,
                                minimumSize: const Size.fromHeight(48),
                              ),
                              child: const Text("Jelajahi katalog dulu"),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
