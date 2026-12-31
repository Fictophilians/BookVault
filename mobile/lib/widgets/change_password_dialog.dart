import "package:flutter/material.dart";

import "../theme.dart";

typedef PasswordChanger =
    Future<void> Function({
      required String currentPassword,
      required String newPassword,
    });

/// Dialog for changing the signed-in member's password with inline validation
/// and independent visibility toggles for each field.
class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key, required this.onSave});

  final PasswordChanger onSave;

  static Future<bool?> show(
    BuildContext context, {
    required PasswordChanger onSave,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangePasswordDialog(onSave: onSave),
    );
  }

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validate() {
    final current = _currentController.text;
    final next = _newController.text;
    final confirm = _confirmController.text;
    if (current.isEmpty) {
      return "Password saat ini wajib diisi.";
    }
    if (next.length < 8) {
      return "Password baru minimal 8 karakter.";
    }
    if (next == current) {
      return "Password baru harus berbeda dari password saat ini.";
    }
    if (confirm != next) {
      return "Konfirmasi password baru tidak cocok.";
    }
    return null;
  }

  Future<void> _submit() async {
    if (_saving) return;
    final validationError = _validate();
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString();
      });
    }
  }

  Widget _toggleButton({
    required bool obscured,
    required String showTooltip,
    required String hideTooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: obscured ? showTooltip : hideTooltip,
      onPressed: onPressed,
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        "Ganti password",
        style: bookVaultSerif(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          height: 1.15,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _currentController,
              enabled: !_saving,
              obscureText: _obscureCurrent,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: "Password saat ini",
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: _toggleButton(
                  obscured: _obscureCurrent,
                  showTooltip: "Tampilkan password saat ini",
                  hideTooltip: "Sembunyikan password saat ini",
                  onPressed: () =>
                      setState(() => _obscureCurrent = !_obscureCurrent),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newController,
              enabled: !_saving,
              obscureText: _obscureNew,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: "Password baru",
                prefixIcon: const Icon(Icons.key_outlined),
                suffixIcon: _toggleButton(
                  obscured: _obscureNew,
                  showTooltip: "Tampilkan password baru",
                  hideTooltip: "Sembunyikan password baru",
                  onPressed: () => setState(() => _obscureNew = !_obscureNew),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              enabled: !_saving,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: "Ulangi password baru",
                prefixIcon: const Icon(Icons.lock_reset_outlined),
                suffixIcon: _toggleButton(
                  obscured: _obscureConfirm,
                  showTooltip: "Tampilkan konfirmasi password",
                  hideTooltip: "Sembunyikan konfirmasi password",
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: BookVaultColors.danger,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          child: const Text("Batal"),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: BookVaultColors.onPrimary,
                  ),
                )
              : const Text("Simpan"),
        ),
      ],
    );
  }
}
