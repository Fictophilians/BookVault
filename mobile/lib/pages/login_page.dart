import "package:flutter/material.dart";
import "package:flutter/services.dart";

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
  final _confirmController = TextEditingController();

  bool _isRegister = false;
  bool _submitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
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
    if (_isRegister && _confirmController.text != _passwordController.text) {
      return "Konfirmasi password tidak cocok.";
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

  void _switchMode() {
    FocusScope.of(context).unfocus();
    setState(() {
      _isRegister = !_isRegister;
      _error = null;
    });
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
    );
  }

  Widget _visibilityToggle({
    required bool obscured,
    required VoidCallback onTap,
  }) {
    return IconButton(
      tooltip: obscured ? "Tampilkan password" : "Sembunyikan password",
      onPressed: onTap,
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    );
  }

  Widget _buildSheet(BuildContext context) {
    final register = _isRegister;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      decoration: const BoxDecoration(
        color: BookVaultColors.paper,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BookVaultRadii.sheet),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              register ? "Buat akun baru" : "Selamat datang kembali",
              style: bookVaultSerif(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            register
                ? "Daftar untuk mulai meminjam koleksi perpustakaan."
                : "Masuk untuk meminjam buku dan melacak pinjamanmu.",
            style: const TextStyle(
              color: BookVaultColors.muted,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),
          if (register) ...[
            TextField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: _fieldDecoration(
                label: "Nama lengkap",
                icon: Icons.person_outline,
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: _fieldDecoration(
              label: "Email",
              icon: Icons.mail_outline,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: register
                ? TextInputAction.next
                : TextInputAction.done,
            onSubmitted: register ? null : (_) => _submit(),
            autofillHints: [
              register ? AutofillHints.newPassword : AutofillHints.password,
            ],
            decoration: _fieldDecoration(
              label: "Password",
              icon: Icons.lock_outline,
              suffixIcon: _visibilityToggle(
                obscured: _obscurePassword,
                onTap: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          if (register) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              autofillHints: const [AutofillHints.newPassword],
              decoration: _fieldDecoration(
                label: "Ulangi password",
                icon: Icons.lock_outline,
                suffixIcon: _visibilityToggle(
                  obscured: _obscureConfirm,
                  onTap: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.error_outline,
                      size: 18,
                      color: BookVaultColors.danger,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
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
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: BookVaultColors.onPrimary,
                    ),
                  )
                : Text(register ? "Daftar" : "Masuk"),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                register ? "Sudah punya akun?" : "Belum punya akun?",
                style: const TextStyle(
                  color: BookVaultColors.muted,
                  fontSize: 14,
                ),
              ),
              TextButton(
                onPressed: _submitting ? null : _switchMode,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 10,
                  ),
                  minimumSize: const Size(44, 44),
                ),
                child: Text(register ? "Masuk" : "Daftar"),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: BookVaultColors.ink,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = constraints.maxHeight;
            final heroHeight = (screenHeight * 0.36).clamp(230.0, 320.0);
            final sheetMinHeight = screenHeight - heroHeight + 24;
            return SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              child: Stack(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: heroHeight,
                    child: _AuthHero(
                      isRegister: _isRegister,
                      narrow: constraints.maxWidth < 360,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: heroHeight - 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: sheetMinHeight),
                      child: _buildSheet(context),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AuthHero extends StatelessWidget {
  const _AuthHero({required this.isRegister, required this.narrow});

  final bool isRegister;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final ink = BookVaultColors.ink;
    final photo = isRegister
        ? "assets/photos/auth-register-shelves.jpg"
        : "assets/photos/auth-login-reading.jpg";
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          photo,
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
              stops: const [0, 0.45, 1],
              colors: [
                ink.withValues(alpha: 0.72),
                ink.withValues(alpha: 0.44),
                ink.withValues(alpha: 0.90),
              ],
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 8, 16, narrow ? 36 : 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: "Kembali",
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back),
                      color: BookVaultColors.onInk,
                      style: IconButton.styleFrom(
                        backgroundColor: ink.withValues(alpha: 0.45),
                        minimumSize: const Size(44, 44),
                      ),
                    ),
                    const Spacer(),
                    const BrandMark(
                      markSize: 22,
                      wordmarkSize: 16,
                      variant: BrandMarkVariant.onTeal,
                    ),
                  ],
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          isRegister ? "BUAT AKUN" : "TEMUKAN BACAANMU",
                          style: bookVaultDisplay(
                            fontSize: narrow ? 28 : 34,
                            color: BookVaultColors.onInk,
                            height: 1.03,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isRegister
                            ? "Mulai koleksi bacaanmu di rak perpustakaan."
                            : "Rak perpustakaan sekolah, sekarang di ujung jempol.",
                        style: TextStyle(
                          color: BookVaultColors.onInkMuted,
                          fontSize: narrow ? 12 : 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
