// auth_screen.dart — Tampilan Login & Register Kayuah
// Meniru desain layar Masuk & Daftar dengan aksen oranye, blob atas,
// garis rute titik-titik, tab kapsul, serta koneksi ke MySQL `kayuah`.

import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/settings_service.dart';
import '../widgets/kayuh_widgets.dart';

const _orange = Color(0xFFD94F1E);
const _black = Color(0xFF171A17);
const _forest = Color(0xFF245C40);

/// Wrapper yang menghubungkan tampilan [KayuahAuth] dengan backend MySQL `kayuah`.
class AuthScreen extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onAuthenticated;

  const AuthScreen({
    super.key,
    required this.settings,
    required this.onAuthenticated,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _authService = const AuthService();
  bool _loading = false;
  String? _error;
  late String _serverUrl;

  @override
  void initState() {
    super.initState();
    _serverUrl = widget.settings.apiBaseUrl;
  }

  Future<void> _editServerUrl() async {
    final controller = TextEditingController(text: _serverUrl);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('URL Server MySQL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan alamat server API MySQL (database kayuah). '
              'Di Chrome gunakan http://localhost:3000, di HP gunakan IP laptop (mis. http://192.168.1.10:3000).',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL Server',
                hintText: 'http://192.168.1.10:3000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && updated.isNotEmpty && mounted) {
      setState(() => _serverUrl = updated);
    }
  }

  Future<void> _handleAuth({
    required bool isSignUp,
    String nama = '',
    required String email,
    required String password,
  }) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = isSignUp
          ? await _authService.signUp(
              baseUrl: _serverUrl,
              name: nama,
              email: email,
              password: password,
            )
          : await _authService.login(
              baseUrl: _serverUrl,
              email: email,
              password: password,
            );

      if (!isSignUp) {
        final remote = await _authService.fetchActivities(
          baseUrl: _serverUrl,
          userId: user.id,
        );
        if (remote.isNotEmpty) {
          final local = await DatabaseHelper.instance.getAllActivities();
          final existingKeys = local
              .map((a) => '${a.startTime.toIso8601String()}_${a.title}')
              .toSet();
          for (final item in remote) {
            final key = '${item.startTime.toIso8601String()}_${item.title}';
            if (!existingKeys.contains(key)) {
              await DatabaseHelper.instance.insertActivity(item);
            }
          }
        }
      }

      if (!mounted) return;
      widget.onAuthenticated(
        widget.settings.copyWith(
          userId: user.id,
          userName: user.name,
          userEmail: user.email,
          isLoggedIn: true,
          hasSeenGuide: isSignUp ? false : widget.settings.hasSeenGuide,
          apiBaseUrl: _serverUrl,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _handleGuest() {
    widget.onAuthenticated(
      widget.settings.copyWith(
        userId: 0,
        userName: 'Tamu Kayuah',
        userEmail: '',
        isLoggedIn: true,
        apiBaseUrl: _serverUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KayuahAuth(
      loading: _loading,
      errorMessage: _error,
      onServerSettings: _editServerUrl,
      onLoginWithPassword: (email, password) => _handleAuth(
        isSignUp: false,
        email: email,
        password: password,
      ),
      onRegisterWithPassword: (nama, email, password) => _handleAuth(
        isSignUp: true,
        nama: nama,
        email: email,
        password: password,
      ),
      onGuest: _handleGuest,
      onGoogle: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Masuk dengan Google akan tersedia pada pembaruan berikutnya.',
            ),
          ),
        );
      },
    );
  }
}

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
                        const Row(
                          children: [
                            Expanded(
                              child: Divider(color: Color(0xFFE3DCD4)),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'ATAU',
                                style: TextStyle(
                                  color: Color(0xFF7B8078),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(color: Color(0xFFE3DCD4)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: widget.loading ? null : widget.onGoogle,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(
                              color: Color(0xFFDDD6CE),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'G',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF4285F4),
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Masuk dengan Google',
                                style: TextStyle(
                                  color: _black,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_isLogin) ...[
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Belum mau daftar? ',
                                style: TextStyle(
                                  color: Color(0xFF6B7069),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              GestureDetector(
                                onTap: widget.loading ? null : widget.onGuest,
                                child: const Text(
                                  'Lanjut sebagai tamu',
                                  style: TextStyle(
                                    color: _black,
                                    fontWeight: FontWeight.w800,
                                    decoration: TextDecoration.underline,
                                    decorationColor: _orange,
                                    decorationThickness: 2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isLogin
                                  ? 'Belum punya akun? '
                                  : 'Sudah punya akun? ',
                              style: const TextStyle(
                                color: Color(0xFF6B7069),
                                fontSize: 13.5,
                              ),
                            ),
                            GestureDetector(
                              onTap: widget.loading
                                  ? null
                                  : () => setState(() => _isLogin = !_isLogin),
                              child: Text(
                                _isLogin ? 'Daftar di sini' : 'Masuk di sini',
                                style: const TextStyle(
                                  color: _orange,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.onServerSettings != null)
                  Positioned(
                    top: 6,
                    right: 10,
                    child: IconButton(
                      tooltip: 'Atur URL Server MySQL',
                      onPressed:
                          widget.loading ? null : widget.onServerSettings,
                      icon: const Icon(
                        Icons.dns_outlined,
                        color: Color(0xFF7B8078),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Column(
      children: [
        const KayuhLogo(size: 52),
        const SizedBox(height: 10),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              color: _black,
            ),
            children: [
              TextSpan(text: 'KA'),
              TextSpan(text: 'Y', style: TextStyle(color: _orange)),
              TextSpan(text: 'UA'),
              TextSpan(text: 'H', style: TextStyle(color: _orange)),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _isLogin
                ? const Column(
                    key: ValueKey('header_login'),
                    children: [
                      SizedBox(height: 4),
                      Text(
                        'Rekam rute, jalan tanpa internet.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7069),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 12),
                      SizedBox(
                        width: 210,
                        height: 22,
                        child: CustomPaint(painter: _RouteArcPainter()),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _tabs() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF6ECE6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                alignment:
                    _isLogin ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  width: pillWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: _orange,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _orange.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  _tab('Masuk', _isLogin, () => setState(() => _isLogin = true)),
                  _tab(
                    'Daftar',
                    !_isLogin,
                    () => setState(() => _isLogin = false),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: active ? Colors.white : const Color(0xFF6B7069),
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }

  Widget _strengthSegments() {
    final s = _strength;
    final activeColor = switch (s) {
      0 || 1 => Colors.red,
      2 => _orange,
      3 => Colors.amber.shade700,
      _ => _forest,
    };
    return Row(
      children: List.generate(4, (i) {
        final filled = i < s;
        return Expanded(
          child: Container(
            height: 4,
            margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
            decoration: BoxDecoration(
              color: filled ? activeColor : const Color(0xFFE5DDD4),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        );
      }),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboard,
    Widget? suffix,
    void Function(String)? onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: _black,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboard,
          onChanged: onChanged,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Color(0xFF9A9E96),
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: Icon(icon, color: const Color(0xFF7B8078), size: 20),
            suffixIcon: suffix,
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: Color(0xFFDDD6CE), width: 1.2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: Color(0xFFDDD6CE), width: 1.2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: _orange, width: 1.6),
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final blobPath = Path()
      ..moveTo(size.width * 0.22, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.28)
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.36,
        size.width * 0.48,
        size.height * 0.33,
      )
      ..quadraticBezierTo(
        size.width * 0.14,
        size.height * 0.30,
        size.width * 0.12,
        size.height * 0.16,
      )
      ..quadraticBezierTo(
        size.width * 0.11,
        size.height * 0.06,
        size.width * 0.22,
        0,
      )
      ..close();

    canvas.drawPath(
      blobPath,
      Paint()..color = const Color(0xFFFBE9DD),
    );
  }

  @override
  bool shouldRepaint(_AuthBackdropPainter oldDelegate) => false;
}

class _RouteArcPainter extends CustomPainter {
  const _RouteArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(10, size.height * 0.68);
    final end = Offset(size.width - 12, size.height * 0.68);
    final ctrl = Offset(size.width / 2, -size.height * 0.15);

    const dots = 15;
    final dotPaint = Paint()..color = _orange;
    for (var i = 1; i < dots; i++) {
      final t = i / dots;
      final omt = 1 - t;
      final x = omt * omt * start.dx + 2 * omt * t * ctrl.dx + t * t * end.dx;
      final y = omt * omt * start.dy + 2 * omt * t * ctrl.dy + t * t * end.dy;
      canvas.drawCircle(Offset(x, y), 2.1, dotPaint);
    }

    canvas.drawCircle(start, 4.5, Paint()..color = _forest);

    const d = 6.0;
    final diamond = Path()
      ..moveTo(end.dx, end.dy - d)
      ..lineTo(end.dx + d, end.dy)
      ..lineTo(end.dx, end.dy + d)
      ..lineTo(end.dx - d, end.dy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = _orange);
  }

  @override
  bool shouldRepaint(_RouteArcPainter oldDelegate) => false;
}
