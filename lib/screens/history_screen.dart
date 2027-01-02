import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../models/activity_mode.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';
import 'activity_detail_screen.dart';

part 'history_sections.dart';
class _HistoryCategory {
  final String id;
  final String label;
  final String description;
  final ActivityMode? mode;
  final bool esp32;

  const _HistoryCategory({
    required this.id,
    required this.label,
    required this.description,
    this.mode,
    this.esp32 = false,
  });
}

class HistoryScreen extends StatefulWidget {
  final AppSettings settings;

  const HistoryScreen({super.key, required this.settings});

  @override
  State<HistoryScreen> createState() => HistoryScreenState();
}

class HistoryScreenState extends State<HistoryScreen> {
  List<ActivityModel> _activities = [];
  bool _loading = true;
  String _filter = 'Semua';

  static const _categories = [
    _HistoryCategory(
      id: 'Semua',
      label: 'Semua aktivitas',
      description: 'Semua mode dan sumber data',
    ),
    _HistoryCategory(
      id: 'Sepeda',
      label: 'Sepeda',
      description: 'Gowes santai sampai jarak jauh',
      mode: ActivityMode.sepeda,
    ),
    _HistoryCategory(
      id: 'Lari',
      label: 'Lari',
      description: 'Lari jalanan dan latihan tempo',
      mode: ActivityMode.lari,
    ),
    _HistoryCategory(
      id: 'Jalan',
      label: 'Jalan',
      description: 'Jalan santai dan langkah harian',
      mode: ActivityMode.jalan,
    ),
    _HistoryCategory(
      id: 'Motor',
      label: 'Motor',
      description: 'Perjalanan motor dan estimasi BBM',
      mode: ActivityMode.motor,
    ),
    _HistoryCategory(
      id: 'Mobil',
      label: 'Mobil',
      description: 'Perjalanan mobil dan estimasi BBM',
      mode: ActivityMode.mobil,
    ),
    _HistoryCategory(
      id: 'esp32',
      label: 'Dari JEJAK by Kayuah',
      description: 'Rute hasil sinkronisasi alat perekam',
      esp32: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.userId != widget.settings.userId) {
      DatabaseHelper.instance.activeUserId = widget.settings.userId;
      setState(() {
        _activities = [];
        _loading = true;
      });
      reload();
    }
  }

  Future<void> reload() async {
    final data = await DatabaseHelper.instance.syncAndLoadActivities(
      baseUrl: widget.settings.apiBaseUrl,
      userId: widget.settings.userId,
    );
    if (!mounted) return;
    setState(() {
      _activities = data;
      _loading = false;
    });
  }

  _HistoryCategory get _selectedCategory =>
      _categories.firstWhere((c) => c.id == _filter);

  int _countFor(_HistoryCategory category) {
    if (category.id == 'Semua') return _activities.length;
    if (category.esp32) {
      return _activities.where((a) => a.source == 'esp32').length;
    }
    return _activities.where((a) => a.mode == category.mode).length;
  }

  List<ActivityModel> get _filtered {
    final category = _selectedCategory;
    if (category.id == 'Semua') return _activities;
    if (category.esp32) {
      return _activities.where((a) => a.source == 'esp32').toList();
    }
    return _activities.where((a) => a.mode == category.mode).toList();
  }

  Future<void> _delete(
    ActivityModel activity, {
    bool skipConfirm = false,
  }) async {
    if (activity.id == null) return;
    if (!skipConfirm) {
      final ok = await _confirmDelete(activity);
      if (!ok || !mounted) return;
    }
    await DatabaseHelper.instance.deleteActivity(activity.id!);
    if (widget.settings.userId > 0) {
      await const AuthService().deleteActivity(
        baseUrl: widget.settings.apiBaseUrl,
        userId: widget.settings.userId,
        activity: activity,
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${activity.title}" dihapus.')),
    );
    await reload();
  }

  Future<void> _openCategoryDropdown() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.outline,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionTitle(
                    title: 'Kategori riwayat',
                    subtitle: 'Pilih mode atau sumber aktivitas.',
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _categories.length,
                      itemBuilder: (context, index) {
                        final category = _categories[index];
                        final active = category.id == _filter;
                        return Column(
                          children: [
                            if (category.esp32)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: _DashedDivider(),
                              ),
                            KayuhCard(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: EdgeInsets.zero,
                              color: active
                                  ? (category.esp32
                                      ? AppColors.forest.withValues(alpha: 0.12)
                                      : AppColors.signOrange.withValues(alpha: 0.10))
                                  : null,
                              child: ListTile(
                                leading: _categoryLeading(category, active),
                                title: Text(
                                  category.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                subtitle: Text(category.description),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text('${_countFor(category)}'),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      active
                                          ? Icons.check_circle
                                          : Icons.circle_outlined,
                                      color: active
                                          ? (category.esp32
                                              ? AppColors.forest
                                              : AppColors.signOrange)
                                          : Theme.of(context)
                                              .colorScheme
                                              .outline,
                                    ),
                                  ],
                                ),
                                onTap: () =>
                                    Navigator.of(context).pop(category.id),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
          ),
        );
      },
    );
    if (selected != null && mounted) {
      setState(() => _filter = selected);
    }
  }

  Widget _categoryLeading(_HistoryCategory category, bool active) {
    if (category.esp32) {
      return const CircleAvatar(
        backgroundColor: Color(0xFFE1EFE5),
        child: Icon(Icons.memory_outlined, color: AppColors.forest),
      );
    }
    if (category.mode == null) {
      return CircleAvatar(
        backgroundColor: AppColors.asphalt,
        child: Icon(
          Icons.layers_outlined,
          color: active ? Colors.white : AppColors.cream,
        ),
      );
    }
    return SizedBox(
      width: 40,
      height: 50,
      child: ClipPath(
        clipper: const DiamondClipper(),
        child: Container(
          color: active
              ? AppColors.signOrange
              : AppColors.signOrange.withValues(alpha: 0.13),
          alignment: Alignment.center,
          child: ModePictogram(
            mode: category.mode!,
            color: active ? Colors.white : AppColors.signOrange,
            size: 29,
          ),
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final selected = _selectedCategory;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            KayuhLogo(size: 36),
            SizedBox(width: 10),
            Text('Riwayat Aktivitas'),
          ],
        ),
      ),
      body: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Semua tersimpan di HP ini',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: _openCategoryDropdown,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.asphalt,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          if (selected.mode != null)
                            SizedBox(
                              width: 36,
                              height: 45,
                              child: ClipPath(
                                clipper: const DiamondClipper(),
                                child: Container(
                                  color: selected.esp32
                                      ? AppColors.forest
                                      : AppColors.signOrange,
                                  alignment: Alignment.center,
                                  child: ModePictogram(
                                    mode: selected.mode!,
                                    color: Colors.white,
                                    size: 27,
                                  ),
                                ),
                              ),
                            )
                          else
                            CircleAvatar(
                              backgroundColor: selected.esp32
                                  ? AppColors.forest
                                  : AppColors.signOrange,
                              child: Icon(
                                selected.esp32
                                    ? Icons.memory_outlined
                                    : Icons.layers_outlined,
                                color: Colors.white,
                              ),
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selected.label,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  selected.description,
                                  style: const TextStyle(
                                    color: Color(0xFFD8DED2),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: Colors.white,
                            label: Text('${_countFor(selected)}'),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: KayuhCard(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const KayuhLogo(size: 64),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Belum ada aktivitas ${selected.label.toLowerCase()}.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Rekam aktivitas pertamamu dari tab Rekam.',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: reload,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                            itemCount: _filtered.length,
                            itemBuilder: (context, i) {
                              final activity = _filtered[i];
                              return Dismissible(
                                key: ValueKey(
                                  activity.id ?? activity.startTime,
                                ),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 18),
                                  margin: const EdgeInsets.only(bottom: 10),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.error,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Icon(
                                    Icons.delete,
                                    color: Colors.white,
                                  ),
                                ),
                                confirmDismiss: (_) => _confirmDelete(activity),
                                onDismissed: (_) =>
                                    _delete(activity, skipConfirm: true),
                                child: _activityCard(activity),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

}
