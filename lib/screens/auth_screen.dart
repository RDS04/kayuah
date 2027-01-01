// auth_screen.dart — Tampilan Login & Register Kayuah
// Meniru desain layar Masuk & Daftar dengan aksen oranye, blob atas,
// garis rute titik-titik, tab kapsul, serta koneksi ke MySQL `kayuah`.

import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/google_oauth_service.dart';
import '../services/settings_service.dart';
import '../widgets/kayuh_widgets.dart';

part 'auth_form.dart';
part 'auth_widgets.dart';
part 'auth_painters.dart';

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
              'Masukkan alamat server API KAYUAH. '
              'Untuk server hosting gunakan https://kayuah.paradiseofmath.com, atau http://192.168.1.10:3000 untuk server lokal.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL Server',
                hintText: 'https://kayuah.paradiseofmath.com',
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

      DatabaseHelper.instance.activeUserId = user.id;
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

  Future<void> _handleGoogle() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await GoogleOAuthService.signIn(baseUrl: _serverUrl);
      DatabaseHelper.instance.activeUserId = user.id;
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
      if (!mounted) return;
      widget.onAuthenticated(
        widget.settings.copyWith(
          userId: user.id,
          userName: user.name,
          userEmail: user.email,
          isLoggedIn: true,
          hasSeenGuide: widget.settings.hasSeenGuide,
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
    DatabaseHelper.instance.activeUserId = 0;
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
      onGoogle: _handleGoogle,
    );
  }
}

