import 'package:material_ui/material_ui.dart';

import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';

/// Layar sambutan pengguna baru untuk mengisi nama serta tanggal, bulan,
/// dan tahun lahir sebelum masuk ke aplikasi utama.
class OnboardingScreen extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onComplete;

  const OnboardingScreen({
    super.key,
    required this.settings,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  DateTime? _birthDate;
  String? _birthError;

  @override
  void initState() {
    super.initState();
    if (widget.settings.userName.isNotEmpty) {
      _nameController.text = widget.settings.userName;
    }
    _birthDate = widget.settings.birthDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 22, 1, 1),
      firstDate: DateTime(1920),
      lastDate: now,
      helpText: 'Pilih Tanggal, Bulan, Tahun Lahir',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null && mounted) {
      setState(() {
        _birthDate = picked;
        _birthError = null;
      });
    }
  }

  void _submit() {
    final validName = _formKey.currentState?.validate() ?? false;
    if (_birthDate == null) {
      setState(() => _birthError = 'Pilih tanggal, bulan, dan tahun lahir');
    }
    if (!validName || _birthDate == null) return;

    widget.onComplete(
      widget.settings.copyWith(
        userName: _nameController.text.trim(),
        birthDate: _birthDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: KayuhBackground(
        seed: 2,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: KayuhCard(
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: KayuhLogo(size: 72)),
                        const SizedBox(height: 16),
                        const Text(
                          'Selamat Datang di Kayuh',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Masukkan nama dan tanggal lahir Anda untuk memulai perjalanan pertama.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 22),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Nama Lengkap',
                            hintText: 'Contoh: Budi Santoso',
                            prefixIcon: const Icon(Icons.person_outline),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nama wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        InkWell(
                          onTap: _pickBirthDate,
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Tanggal, Bulan & Tahun Lahir',
                              prefixIcon:
                                  const Icon(Icons.cake_outlined),
                              suffixIcon:
                                  const Icon(Icons.calendar_today_outlined),
                              errorText: _birthError,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              _birthDate == null
                                  ? 'Ketuk untuk memilih tanggal lahir'
                                  : formatDate(_birthDate!),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: _birthDate == null
                                    ? FontWeight.w400
                                    : FontWeight.w700,
                                color: _birthDate == null
                                    ? scheme.onSurfaceVariant
                                    : scheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        FilledButton.icon(
                          onPressed: _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.signOrange,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text(
                            'Simpan & Mulai',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
