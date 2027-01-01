import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../models/book.dart";
import "../theme.dart";

/// Dialog for admins to update a book's `copiesTotal`. Keeps the dialog open
/// and surfaces inline errors (e.g. server 409 when lowered below active loans).
class EditBookCopiesDialog extends StatefulWidget {
  const EditBookCopiesDialog({
    super.key,
    required this.book,
    required this.onSave,
  });

  final Book book;
  final Future<void> Function(int copiesTotal) onSave;

  static Future<bool?> show(
    BuildContext context, {
    required Book book,
    required Future<void> Function(int copiesTotal) onSave,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => EditBookCopiesDialog(book: book, onSave: onSave),
    );
  }

  @override
  State<EditBookCopiesDialog> createState() => _EditBookCopiesDialogState();
}

class _EditBookCopiesDialogState extends State<EditBookCopiesDialog> {
  late final _controller = TextEditingController(
    text: "${widget.book.copiesTotal}",
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _parsedValue => int.tryParse(_controller.text.trim()) ?? -1;

  void _step(int delta) {
    final current = _parsedValue < 0 ? widget.book.copiesTotal : _parsedValue;
    final next = (current + delta).clamp(0, 999);
    setState(() {
      _controller.text = "$next";
      _error = null;
    });
  }

  Future<void> _submit() async {
    final raw = int.tryParse(_controller.text.trim());
    if (raw == null || raw < 0) {
      setState(() => _error = "Jumlah salinan minimal 0.");
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(raw);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeLoans = (widget.book.copiesTotal - widget.book.availableCopies)
        .clamp(0, widget.book.copiesTotal);

    return AlertDialog(
      title: Text(
        "Ubah stok buku",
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
            Text(
              widget.book.title,
              style: bookVaultSerif(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              "${widget.book.author} · ${widget.book.genre}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: BookVaultColors.muted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "${widget.book.availableCopies} tersedia · $activeLoans sedang dipinjam",
              style: const TextStyle(
                color: BookVaultColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: "Kurangi salinan",
                  onPressed: _saving ? null : () => _step(-1),
                  icon: const Icon(Icons.remove),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.center,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: "Total salinan",
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: "Tambah salinan",
                  onPressed: _saving ? null : () => _step(1),
                  icon: const Icon(Icons.add),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: BookVaultColors.danger,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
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
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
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
