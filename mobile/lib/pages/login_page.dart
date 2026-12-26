import "package:flutter/material.dart";

import "../models/app_user.dart";
import "../services/api_client.dart";
import "../theme.dart";
import "../widgets/brand_mark.dart";

typedef Authenticator =
    Future<AuthSession> Function({
      required bool isRegister,
      required String name,
      required String email,
      required String password,
    });

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onSuccess, this.authenticator});

  final Future<void> Function(AuthSession session) onSuccess;
  final Authenticator? authenticator;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegister = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<AuthSession> _defaultAuthenticate({
    required bool isRegister,
    required String name,
    required String email,
    required String password,
  }) {
    final client = ApiClient();
    return isRegister
        ? client.registerSession(name, email, password)
        : client.loginSession(email, password);
  }

  String? _validate() {
    if (_isRegister && _nameController.text.trim().isEmpty) {
      return "Nama wajib diisi.";
    }
    if (!_emailController.text.contains("@")) {
      return "Format email tidak valid.";
    }
    if (_isRegister && _passwordController.text.length < 8) {
      return "Password minimal 8 karakter.";
    }
    if (!_isRegister && _passwordController.text.isEmpty) {
      return "Password wajib diisi.";
    }
    return null;
  }

  Future<void> _submit() async {
    final validationError = _validate();
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final authenticate = widget.authenticator ?? _defaultAuthenticate;
      final session = await authenticate(
        isRegister: _isRegister,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      await widget.onSuccess(session);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _modeButton(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: selected ? BookVaultColors.primary : Colors.transparent,
          foregroundColor: selected ? BookVaultColors.onPrimary : BookVaultColors.muted,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
        child: Text(label),
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: BookVaultColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: BookVaultColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: BookVaultColors.border),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: BookVaultColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          children: [
            const Center(
              child: BrandMark(markSize: 54, wordmarkSize: 28),
            ),
            const SizedBox(height: 18),
            Text(
              _isRegister ? "Buat akun baru" : "Selamat datang kembali",
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: 28,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _isRegister
                  ? "Daftar untuk mulai meminjam koleksi perpustakaan."
                  : "Masuk untuk meminjam buku dan melacak pinjamanmu.",
              style: const TextStyle(color: BookVaultColors.muted),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: BookVaultColors.surface,
                border: Border.all(color: BookVaultColors.border),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  _modeButton("Masuk", !_isRegister, () => setState(() => _isRegister = false)),
                  _modeButton("Daftar", _isRegister, () => setState(() => _isRegister = true)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_isRegister) ...[
              TextField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: _decoration("Nama", Icons.person_outline),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: _decoration("Email", Icons.mail_outline),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _passwordController,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: _decoration("Password", Icons.lock_outline),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: const TextStyle(color: BookVaultColors.danger, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: BookVaultColors.primary,
                foregroundColor: BookVaultColors.onPrimary,
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(_isRegister ? "Buat akun" : "Masuk"),
            ),
          ],
        ),
      ),
    );
  }
}
