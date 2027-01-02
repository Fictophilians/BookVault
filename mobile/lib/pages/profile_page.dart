import "package:flutter/material.dart";

import "../theme.dart";
import "../widgets/avatar_circle.dart";
import "../widgets/section_label.dart";

/// Masks an email for display on the profile: keeps the first two characters
/// of the local part and the full domain, e.g. `ad***@gmail.com`.
String maskEmail(String? email) {
  final trimmed = email?.trim() ?? "";
  if (trimmed.isEmpty) return "Email belum tersedia";
  final at = trimmed.indexOf("@");
  if (at <= 0 || at == trimmed.length - 1) return "***";
  final local = trimmed.substring(0, at);
  final domain = trimmed.substring(at + 1);
  final visible = local.length <= 2
      ? local.substring(0, 1)
      : local.substring(0, 2);
  return "$visible***@$domain";
}

String _initialsFor(String value) {
  final words = value
      .trim()
      .split(RegExp(r"\s+"))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return "?";
  if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
  return (words.first.substring(0, 1) + words.last.substring(0, 1))
      .toUpperCase();
}

/// Akun tab: editorial identity hero, loan statistics shared with the
/// Pinjaman tab, and grouped account actions. Guests see a Tamu identity
/// with a single sign-in call to action.
class ProfileTab extends StatelessWidget {
  const ProfileTab({
    super.key,
    required this.isLoggedIn,
    required this.userName,
    required this.userEmail,
    required this.isAdmin,
    required this.activeCount,
    required this.overdueCount,
    required this.returnedCount,
    required this.loansLoading,
    required this.onOpenLoans,
    this.savedCount = 0,
    this.onOpenSavedBooks,
    this.avatarPath,
    this.onChangePhoto,
    this.onEditName,
    this.onChangePassword,
    this.onOpenAdmin,
    this.onLoginTap,
    this.onLogout,
  });

  final bool isLoggedIn;
  final String? userName;
  final String? userEmail;
  final bool isAdmin;
  final int activeCount;
  final int overdueCount;
  final int returnedCount;
  final bool loansLoading;
  final VoidCallback onOpenLoans;
  final int savedCount;
  final VoidCallback? onOpenSavedBooks;
  final String? avatarPath;
  final VoidCallback? onChangePhoto;
  final VoidCallback? onEditName;
  final VoidCallback? onChangePassword;
  final VoidCallback? onOpenAdmin;
  final VoidCallback? onLoginTap;
  final VoidCallback? onLogout;

  void _showPhotoPreview(
    BuildContext context, {
    required String initials,
    required String displayName,
    required String role,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: BookVaultColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BookVaultRadii.sheet),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: AvatarCircle(
                  initials: initials,
                  size: 240,
                  avatarPath: avatarPath,
                  semanticLabel: "Foto profil $displayName",
                ),
              ),
              const SizedBox(height: 16),
              Text(
                displayName,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: bookVaultSerif(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: BookVaultColors.accentSoft,
                    borderRadius: BorderRadius.circular(BookVaultRadii.pill),
                  ),
                  child: Text(
                    role.toUpperCase(),
                    style: bookVaultMono(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: BookVaultColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: "Tutup",
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close, size: 22),
                  color: BookVaultColors.ink,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    maximumSize: const Size(44, 44),
                    padding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = userName?.trim();
    final displayName = isLoggedIn
        ? ((trimmed != null && trimmed.isNotEmpty) ? trimmed : "Pembaca")
        : "Tamu";
    final role = isLoggedIn ? (isAdmin ? "Admin" : "Anggota") : "Tamu";
    final initials = _initialsFor(displayName);
    final maskedEmail = isLoggedIn
        ? maskEmail(userEmail)
        : "Belum masuk sebagai pembaca";
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 600 ? 24.0 : 16.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: BookVaultColors.ink,
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(BookVaultRadii.sheet),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        "AKUN SAYA",
                        style: bookVaultMono(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.3,
                          color: BookVaultColors.onInkMuted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          SizedBox(
                            width: 80,
                            height: 80,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  left: 0,
                                  top: 0,
                                  child: Semantics(
                                    button: true,
                                    label: "Lihat foto profil $displayName",
                                    child: GestureDetector(
                                      key: const ValueKey("avatar-preview"),
                                      onTap: () => _showPhotoPreview(
                                        context,
                                        initials: initials,
                                        displayName: displayName,
                                        role: role,
                                      ),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: BookVaultColors.onInk
                                                .withValues(alpha: 0.08),
                                          ),
                                        ),
                                        child: AvatarCircle(
                                          initials: initials,
                                          size: 64,
                                          avatarPath: avatarPath,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (isLoggedIn && onChangePhoto != null)
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: IconButton(
                                      tooltip: "Ganti foto profil",
                                      onPressed: onChangePhoto,
                                      icon: Container(
                                        width: 24,
                                        height: 24,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: BookVaultColors.primary,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: BookVaultColors.surface,
                                            width: 2,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.edit_outlined,
                                          size: 12,
                                          color: BookVaultColors.onPrimary,
                                        ),
                                      ),
                                      style: IconButton.styleFrom(
                                        minimumSize: const Size(44, 44),
                                        maximumSize: const Size(44, 44),
                                        padding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: bookVaultSerif(
                                          fontSize: 25,
                                          fontWeight: FontWeight.w700,
                                          height: 1.15,
                                          color: BookVaultColors.onInk,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isAdmin
                                            ? BookVaultColors.onInk.withValues(
                                                alpha: 0.10,
                                              )
                                            : BookVaultColors.primaryBright
                                                  .withValues(alpha: 0.14),
                                        border: Border.all(
                                          color: isAdmin
                                              ? BookVaultColors.onInkMuted
                                                    .withValues(alpha: 0.5)
                                              : BookVaultColors.primaryBright
                                                    .withValues(alpha: 0.55),
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          BookVaultRadii.pill,
                                        ),
                                      ),
                                      child: Text(
                                        role.toUpperCase(),
                                        style: bookVaultMono(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.2,
                                          color: isAdmin
                                              ? BookVaultColors.brassBright
                                              : BookVaultColors.primaryBright,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.mail_outline,
                                      size: 15,
                                      color: BookVaultColors.onInkMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        maskedEmail,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: BookVaultColors.onInkMuted,
                                          fontSize: 13,
                                          height: 1.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: 48,
                        height: 3,
                        color: BookVaultColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 28),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isLoggedIn) ...[
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                value: loansLoading ? "—" : "$activeCount",
                                label: "Sedang dipinjam",
                                valueColor: BookVaultColors.ink,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StatCard(
                                value: loansLoading ? "—" : "$overdueCount",
                                label: "Telat",
                                valueColor: overdueCount > 0
                                    ? BookVaultColors.danger
                                    : BookVaultColors.ink,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StatCard(
                                value: loansLoading ? "—" : "$returnedCount",
                                label: "Selesai",
                                valueColor: BookVaultColors.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                      ] else ...[
                        const Text(
                          "Masuk untuk meminjam buku dan melacak pinjamanmu.",
                          style: TextStyle(
                            color: BookVaultColors.muted,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (onLoginTap != null)
                          FilledButton.icon(
                            onPressed: onLoginTap,
                            icon: const Icon(Icons.login, size: 20),
                            label: const Text("Masuk / Daftar"),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                            ),
                          ),
                        const SizedBox(height: 22),
                      ],
                      const SectionLabel(label: "Menu"),
                      const SizedBox(height: 12),
                      _ProfileAction(
                        icon: Icons.menu_book_outlined,
                        title: "Pinjaman Saya",
                        subtitle: isLoggedIn
                            ? (activeCount > 0
                                  ? "$activeCount buku sedang kamu baca"
                                  : "Tenggat dan riwayat pinjamanmu")
                            : "Masuk untuk melihat pinjamanmu",
                        onTap: onOpenLoans,
                      ),
                      if (onOpenSavedBooks != null) ...[
                        const SizedBox(height: 10),
                        _ProfileAction(
                          icon: Icons.bookmark_outline,
                          title: "Disimpan",
                          subtitle: savedCount > 0
                              ? "$savedCount buku tersimpan"
                              : "Simpan buku untuk dibaca nanti",
                          onTap: onOpenSavedBooks!,
                        ),
                      ],
                      if (isAdmin && onOpenAdmin != null) ...[
                        const SizedBox(height: 10),
                        _ProfileAction(
                          icon: Icons.admin_panel_settings_outlined,
                          title: "Panel Admin",
                          subtitle: "Kelola katalog dan pinjaman",
                          onTap: onOpenAdmin!,
                        ),
                      ],
                      if (isLoggedIn &&
                          (onEditName != null || onChangePassword != null)) ...[
                        const SizedBox(height: 24),
                        const SectionLabel(label: "Keamanan & Akun"),
                        const SizedBox(height: 12),
                        if (onEditName != null)
                          _ProfileAction(
                            icon: Icons.badge_outlined,
                            title: "Ubah nama",
                            subtitle: "Perbarui nama tampilan di aplikasi",
                            onTap: onEditName!,
                          ),
                        if (onEditName != null && onChangePassword != null)
                          const SizedBox(height: 10),
                        if (onChangePassword != null)
                          _ProfileAction(
                            icon: Icons.lock_reset_outlined,
                            title: "Ganti password",
                            subtitle: "Perbarui kata sandi akunmu",
                            onTap: onChangePassword!,
                          ),
                      ],
                      const SizedBox(height: 24),
                      const SectionLabel(label: "Aturan Pinjam"),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: BookVaultColors.surface,
                          border: Border.all(color: BookVaultColors.border),
                          borderRadius: BorderRadius.circular(
                            BookVaultRadii.card,
                          ),
                        ),
                        child: const Column(
                          children: [
                            _RuleRow(
                              icon: Icons.date_range_outlined,
                              text: "7 hari masa pinjam per buku",
                            ),
                            SizedBox(height: 12),
                            _RuleRow(
                              icon: Icons.layers_outlined,
                              text: "Maksimal 3 pinjaman aktif",
                            ),
                            SizedBox(height: 12),
                            _RuleRow(
                              icon: Icons.payments_outlined,
                              text: "Denda Rp1.000 per hari telat",
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const SectionLabel(label: "Tentang"),
                      const SizedBox(height: 12),
                      const Text(
                        "BookVault adalah katalog perpustakaan umum untuk semua pembaca: cari buku, pinjam selama 7 hari, lalu kembalikan tepat waktu tanpa antre di meja sirkulasi.",
                        style: TextStyle(
                          color: BookVaultColors.muted,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                      if (isLoggedIn && onLogout != null) ...[
                        const SizedBox(height: 24),
                        _ProfileAction(
                          icon: Icons.logout,
                          title: "Keluar",
                          subtitle: "Akhiri sesi di perangkat ini",
                          tint: BookVaultColors.danger,
                          onTap: onLogout!,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: BookVaultColors.surface,
        border: Border.all(color: BookVaultColors.border),
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: bookVaultDisplay(fontSize: 26, color: valueColor, height: 1),
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: bookVaultMono(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: BookVaultColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.tint = BookVaultColors.primary,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BookVaultColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BookVaultRadii.card),
        side: const BorderSide(color: BookVaultColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: BookVaultColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
