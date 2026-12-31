import "package:flutter/material.dart";

import "../theme.dart";

/// Dialog for updating the signed-in member's display name.
class EditNameDialog extends StatefulWidget {
  const EditNameDialog({
    super.key,
    required this.initialName,
    required this.onSave,
  });

  final String initialName;
  final Future<void> Function(String name) onSave;

  static Future<String?> show(
    BuildContext context, {
    required String initialName,
    required Future<void> Function(String name) onSave,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditNameDialog(initialName: initialName, onSave: onSave),
    );
  }

  @override
  State<EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<EditNameDialog> {
  static const int _maxNameLength = 80;

  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = "Nama wajib diisi.");
      return;
    }
    if (name.length > _maxNameLength) {
      setState(() => _error = "Nama maksimal $_maxNameLength karakter.");
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(name);
      if (!mounted) return;
      Navigator.of(context).pop(name);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        "Ubah nama",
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
            const Text(
              "Nama ini dipakai di sapaan Beranda dan tab Akun.",
              style: TextStyle(
                color: BookVaultColors.muted,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              enabled: !_saving,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              maxLength: _maxNameLength,
              onSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: "Nama lengkap",
                prefixIcon: Icon(Icons.person_outline),
                counterText: "",
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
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
