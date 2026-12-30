import "package:flutter/material.dart";

import "../theme.dart";

/// Bottom sheet prompting guests to sign in when they tap Borrow or Loans.
class GuestPromptSheet extends StatelessWidget {
  const GuestPromptSheet({
    super.key,
    required this.title,
    required this.message,
    this.onLoginTap,
  });

  final String title;
  final String message;
  final VoidCallback? onLoginTap;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    VoidCallback? onLoginTap,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => GuestPromptSheet(
        title: title,
        message: message,
        onLoginTap: onLoginTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: BookVaultColors.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline,
                  size: 24,
                  color: BookVaultColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: bookVaultSerif(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: BookVaultColors.muted,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onLoginTap == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      onLoginTap?.call();
                    },
              icon: const Icon(Icons.login, size: 20),
              label: const Text("Masuk / Daftar"),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text("Nanti saja"),
            ),
          ],
        ),
      ),
    );
  }
}
