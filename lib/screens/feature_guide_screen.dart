import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/kayuh_widgets.dart';

class _GuideStep {
  final String stepLabel;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final List<String> highlights;

  const _GuideStep({
    required this.stepLabel,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.highlights,
  });
}

/// Panduan langkah demi langkah untuk pengguna baru mengenal semua fitur Kayuh.
class FeatureGuideScreen extends StatefulWidget {
  final VoidCallback onDone;

  const FeatureGuideScreen({
    super.key,
    required this.onDone,
  });

  @override
  State<FeatureGuideScreen> createState() => _FeatureGuideScreenState();
}

class _FeatureGuideScreenState extends State<FeatureGuideScreen> {
  final PageController _pageController = PageController();
  int _page = 0;

  static const _steps = [
    _GuideStep(
      stepLabel: 'LANGKAH 1 DARI 5',
      title: 'Rekam Rute & Peta Interaktif',
      description:
          'Ketuk tombol sepeda oranye di tengah bawah untuk mulai merekam aktivitas.',
      icon: Icons.directions_bike,
      accent: AppColors.signOrange,
      highlights: [
        '5 mode gerak: Sepeda, Lari, Jalan, Motor, dan Mobil',
        'Pilih peta Jalan (OpenStreetMap) atau Satelit tanpa API Key',
        'Tarik panel ke bawah atau tekan ikon layar penuh untuk memperbesar peta',
        'Auto-pause otomatis menjeda waktu & jarak saat berhenti',
      ],
    ),
    _GuideStep(
      stepLabel: 'LANGKAH 2 DARI 5',
      title: 'Beranda, Target & Berat Badan',
      description:
          'Pantau progres kalori, langkah, jam aktif, dan target mingguan langsung di Beranda.',
      icon: Icons.track_changes_outlined,
      accent: AppColors.forest,
      highlights: [
        'Ketuk cincin Statistik untuk mengatur target kalori & berat badan',
        'Lihat estimasi penurunan kg per minggu & bulan secara otomatis',
        'Cek prakiraan cuaca Padang per jam beserta saran berangkat',
      ],
    ),
    _GuideStep(
      stepLabel: 'LANGKAH 3 DARI 5',
      title: 'Riwayat & Studio Bagikan',
      description:
          'Semua aktivitas akun Anda tersimpan di database dan bisa ditinjau kapan saja.',
      icon: Icons.auto_awesome_outlined,
      accent: AppColors.leaf,
      highlights: [
        'Saring riwayat per kategori (Sepeda, Lari, Jalan, Motor, Mobil, ESP32)',
        'Putar ulang rute, lihat grafik elevasi, dan split per kilometer',
        'Ekspor kartu aktivitas PNG transparan atau bertema lewat Studio Bagikan',
      ],
    ),
    _GuideStep(
      stepLabel: 'LANGKAH 4 DARI 5',
      title: 'Peta Area Sumatera Barat',
      description:
          'Kelola area peta favorit dan pratinjau wilayah langsung dari menu Peta.',
      icon: Icons.map_outlined,
      accent: AppColors.river,
      highlights: [
        'Cari 15 lokasi populer Sumatera Barat (Padang, Bukittinggi, dll.)',
        'Pilih tingkat detail Hemat, Standar, atau Detail sesuai penyimpanan',
      ],
    ),
    _GuideStep(
      stepLabel: 'LANGKAH 5 DARI 5',
      title: 'Live Tracking & Alat ESP32-S3',
      description:
          'Hubungkan perangkat IoT sepeda dan bagikan status perjalanan ke keluarga.',
      icon: Icons.bluetooth_connected,
      accent: AppColors.signOrange,
      highlights: [
        'Pindai & sambungkan alat ESP32-S3 lewat Bluetooth BLE di menu Profil',
        'Buat kode keselamatan KAYUH-XXXX di menu Live Tracking',
        'Lihat rekor pribadi terjauh, terlama, tertinggi, dan tercepat',
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page >= _steps.length - 1) {
      widget.onDone();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLast = _page == _steps.length - 1;

    return Scaffold(
      body: KayuhBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
                child: Row(
                  children: [
                    const KayuhLogo(size: 34),
                    const SizedBox(width: 10),
                    const Text(
                      'Panduan Kayuh',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: widget.onDone,
                      child: const Text('Lewati'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _steps.length,
                  onPageChanged: (index) => setState(() => _page = index),
                  itemBuilder: (context, index) {
                    final step = _steps[index];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: KayuhCard(
                            padding: const EdgeInsets.all(22),
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: step.accent
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                        child: Icon(
                                          step.icon,
                                          color: step.accent,
                                          size: 28,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              step.stepLabel,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.2,
                                                color: step.accent,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              step.title,
                                              style: const TextStyle(
                                                fontSize: 19,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    step.description,
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  for (final item in step.highlights)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.check_circle,
                                            size: 18,
                                            color: step.accent,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              item,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                height: 1.35,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Row(
                  children: [
                    Row(
                      children: List.generate(
                        _steps.length,
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.only(right: 6),
                          width: i == _page ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? AppColors.signOrange
                                : scheme.outlineVariant,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (_page > 0)
                      TextButton(
                        onPressed: () {
                          _pageController.previousPage(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        child: const Text('Kembali'),
                      ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: _next,
                      icon: Icon(
                        isLast ? Icons.check : Icons.arrow_forward,
                      ),
                      label: Text(isLast ? 'Mulai Pakai' : 'Lanjut'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
