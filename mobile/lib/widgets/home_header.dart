import "package:flutter/material.dart";

import "../theme.dart";
import "avatar_circle.dart";
import "brand_mark.dart";

String _initialsFor(String value) {
  final words = value
      .trim()
      .split(RegExp(r"\s+"))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return "?";
  if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
  return (words.first.substring(0, 1) + words.last.substring(0, 1))
      .toUpperCase();
}

/// Editorial dark-ink home header with brand mark, contextual admin/auth
/// actions, avatar greeting, and condensed display headline.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.greetingName,
    this.avatarPath,
    required this.isLoggedIn,
    required this.isAdmin,
    this.onOpenAdmin,
    this.onLoginTap,
    this.onLogout,
  });

  final String greetingName;
  final String? avatarPath;
  final bool isLoggedIn;
  final bool isAdmin;
  final VoidCallback? onOpenAdmin;
  final VoidCallback? onLoginTap;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final initials = _initialsFor(greetingName);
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
            return Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: BrandMark(
                                  markSize: 32,
                                  wordmarkSize: 22,
                                  variant: BrandMarkVariant.onTeal,
                                ),
                              ),
                            ),
                          ),
                          if (isAdmin && onOpenAdmin != null) ...[
                            _HeaderAction(
                              tooltip: "Panel Admin",
                              icon: Icons.admin_panel_settings_outlined,
                              onPressed: onOpenAdmin,
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (isLoggedIn && onLogout != null)
                            _HeaderAction(
                              tooltip: "Keluar",
                              icon: Icons.logout,
                              onPressed: onLogout,
                            )
                          else if (!isLoggedIn && onLoginTap != null)
                            _HeaderAction(
                              tooltip: "Masuk",
                              icon: Icons.login,
                              onPressed: onLoginTap,
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          AvatarCircle(
                            initials: initials,
                            size: 40,
                            avatarPath: avatarPath,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "Halo, $greetingName",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: BookVaultColors.onInk,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  "Perpustakaan BookVault",
                                  style: TextStyle(
                                    color: BookVaultColors.onInkMuted,
                                    fontSize: 12.5,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Semantics(
                        header: true,
                        child: Text(
                          "MAU BACA APA HARI INI?",
                          style: bookVaultDisplay(
                            fontSize: 32,
                            color: BookVaultColors.onInk,
                            height: 1.04,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 64,
                        height: 4,
                        decoration: BoxDecoration(
                          color: BookVaultColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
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

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 21),
      color: BookVaultColors.onInk,
      style: IconButton.styleFrom(
        backgroundColor: BookVaultColors.onInk.withValues(alpha: 0.08),
        minimumSize: const Size(44, 44),
        maximumSize: const Size(44, 44),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
