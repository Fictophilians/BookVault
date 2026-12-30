import "package:flutter/material.dart";

import "../theme.dart";

enum AvatarAction { gallery, camera, remove }

/// Bottom sheet offering gallery pick, camera capture, and optional photo
/// removal for the user's profile avatar.
class AvatarActionSheet extends StatelessWidget {
  const AvatarActionSheet({super.key, required this.hasPhoto});

  final bool hasPhoto;

  static Future<AvatarAction?> show(
    BuildContext context, {
    required bool hasPhoto,
  }) {
    return showModalBottomSheet<AvatarAction>(
      context: context,
      useSafeArea: true,
      builder: (_) => AvatarActionSheet(hasPhoto: hasPhoto),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget option({
      required IconData icon,
      required String title,
      required String subtitle,
      required AvatarAction action,
      Color tint = BookVaultColors.primary,
    }) {
      return Material(
        color: BookVaultColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BookVaultRadii.card),
          side: const BorderSide(color: BookVaultColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).pop(action),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.09),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 21, color: tint),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: BookVaultColors.ink,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: BookVaultColors.muted,
                            fontSize: 12.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Ganti foto profil",
              style: bookVaultSerif(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            option(
              icon: Icons.photo_library_outlined,
              title: "Dari galeri",
              subtitle: "Pilih foto dari perangkatmu",
              action: AvatarAction.gallery,
            ),
            const SizedBox(height: 10),
            option(
              icon: Icons.photo_camera_outlined,
              title: "Ambil foto",
              subtitle: "Gunakan kamera sekarang",
              action: AvatarAction.camera,
            ),
            if (hasPhoto) ...[
              const SizedBox(height: 10),
              option(
                icon: Icons.delete_outline,
                title: "Hapus foto profil",
                subtitle: "Kembali ke inisial nama",
                action: AvatarAction.remove,
                tint: BookVaultColors.danger,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
