part of 'auth_screen.dart';

class KayuahAuth extends StatefulWidget {
  final void Function(String email)? onLogin;
  final void Function(String nama, String email)? onRegister;
  final void Function(String email, String password)? onLoginWithPassword;
  final void Function(String nama, String email, String password)?
      onRegisterWithPassword;
  final VoidCallback? onGuest;
  final VoidCallback? onGoogle;
  final VoidCallback? onServerSettings;
  final bool loading;
  final String? errorMessage;

  const KayuahAuth({
    super.key,
    this.onLogin,
    this.onRegister,
    this.onLoginWithPassword,
    this.onRegisterWithPassword,
    this.onGuest,
    this.onGoogle,
    this.onServerSettings,
    this.loading = false,
    this.errorMessage,
  });

  @override
  State<KayuahAuth> createState() => _KayuahAuthState();
}

class _KayuahAuthState extends State<KayuahAuth> {
  bool _isLogin = true;
  bool _showPass = false;
  bool _showPass2 = false;
  bool _remember = true;

  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  void _updateState(VoidCallback fn) => setState(fn);

  int get _strength {
    final s = _pass.text;
    var score = 0;
    if (s.length >= 6) score++;
    if (s.length >= 10) score++;
    if (RegExp(r'[A-Z]').hasMatch(s) && RegExp(r'[a-z]').hasMatch(s)) score++;
    if (RegExp(r'[0-9]').hasMatch(s) || RegExp(r'[^A-Za-z0-9]').hasMatch(s)) {
      score++;
    }
    return score; // 0..4
  }

  void _submit() {
    if (widget.loading) return;
    if (!_formKey.currentState!.validate()) return;
    final email = _email.text.trim();
    final pass = _pass.text;
    if (_isLogin) {
      widget.onLoginWithPassword?.call(email, pass);
      widget.onLogin?.call(email);
    } else {
      final nama = _nama.text.trim();
      widget.onRegisterWithPassword?.call(nama, email, pass);
      widget.onRegister?.call(nama, email);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _AuthBackdropPainter(),
            ),
          ),
          SafeArea(
            child: Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _header(),
                        const SizedBox(height: 18),
                        _tabs(),
                        const SizedBox(height: 22),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.08),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: Column(
                            key: ValueKey(_isLogin),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _isLogin
                                    ? 'Selamat datang kembali'
                                    : 'Buat akun Kayuah',
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w900,
                                  color: _black,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _isLogin
                                    ? 'Masuk untuk lanjut merekam rute, melihat riwayat, dan statistik perjalananmu.'
                                    : 'Gratis, semenit jadi. Rute, rekor, dan statistikmu tersimpan rapi di akunmu.',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: Color(0xFF6B7069),
                                  height: 1.4,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (widget.errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.red.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              widget.errorMessage!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        AnimatedSize(
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: _isLogin
                                ? const SizedBox.shrink()
                                : Column(
                                    key: const ValueKey('signup_name'),
                                    children: [
                                      _field(
                                        controller: _nama,
                                        label: 'Nama lengkap',
                                        hint: 'Namamu',
                                        icon: Icons.person_outline,
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                                ? 'Namanya diisi dulu ya.'
                                                : null,
                                      ),
                                      const SizedBox(height: 14),
                                    ],
                                  ),
                          ),
                        ),
                        _field(
                          controller: _email,
                          label: 'Email',
                          hint: 'nama@email.com',
                          icon: Icons.mail_outline,
                          keyboard: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Emailnya diisi dulu ya.';
                            }
                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(v.trim())) {
                              return 'Format emailnya belum benar.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        _field(
                          controller: _pass,
                          label: 'Kata sandi',
                          hint: _isLogin
                              ? 'Kata sandimu'
                              : 'Minimal 6 karakter',
                          icon: Icons.lock_outline,
                          obscure: !_showPass,
                          onChanged: (_) => setState(() {}),
                          suffix: IconButton(
                            icon: Icon(
                              _showPass
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: const Color(0xFF7B8078),
                            ),
                            onPressed: () =>
                                setState(() => _showPass = !_showPass),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Kata sandinya diisi dulu ya.';
                            }
                            if (v.length < 6) {
                              return 'Kata sandi minimal 6 karakter.';
                            }
                            return null;
                          },
                        ),
                        if (!_isLogin) ...[
                          const SizedBox(height: 10),
                          _strengthSegments(),
                          const SizedBox(height: 6),
                          const Text(
                            'Campur huruf, angka, dan simbol biar kuat.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7069),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _field(
                            controller: _pass2,
                            label: 'Ulangi kata sandi',
                            hint: 'Ketik ulang kata sandimu',
                            icon: Icons.lock_outline,
                            obscure: !_showPass2,
                            suffix: IconButton(
                              icon: Icon(
                                _showPass2
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: const Color(0xFF7B8078),
                              ),
                              onPressed: () =>
                                  setState(() => _showPass2 = !_showPass2),
                            ),
                            validator: (v) => v != _pass.text
                                ? 'Ulangi kata sandinya belum sama.'
                                : null,
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (_isLogin)
                          Row(
                            children: [
                              Transform.scale(
                                scale: 0.9,
                                child: Switch(
                                  value: _remember,
                                  activeTrackColor: _orange,
                                  activeThumbColor: Colors.white,
                                  onChanged: (v) =>
                                      setState(() => _remember = v),
                                ),
                              ),
                              const Text(
                                'Ingat saya',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _black,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () {},
                                child: const Text(
                                  'Lupa kata sandi?',
                                  style: TextStyle(
                                    color: _orange,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              children: [
                                const Text(
                                  'Dengan mendaftar, kamu menyetujui',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF6B7069),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                RichText(
                                  textAlign: TextAlign.center,
                                  text: const TextSpan(
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF6B7069),
                                    ),
                                    children: [
                                      TextSpan(
                                        text: 'Syarat & Ketentuan',
                                        style: TextStyle(
                                          color: _orange,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      TextSpan(text: ' dan '),
                                      TextSpan(
                                        text: 'Kebijakan Privasi',
                                        style: TextStyle(
                                          color: _orange,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: widget.loading ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: _orange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: widget.loading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _isLogin
                                          ? 'Masuk'
                                          : 'Daftar & mulai kayuh',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(Icons.arrow_forward, size: 19),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 16),
                        _socialAndFooter(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.onServerSettings != null)
            Positioned(
              top: 6,
              right: 10,
              child: IconButton(
                tooltip: 'Atur URL Server MySQL',
                onPressed: widget.loading ? null : widget.onServerSettings,
                icon: const Icon(
                  Icons.dns_outlined,
                  color: Color(0xFF7B8078),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

