import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity.dart';
import '../services/app_update_service.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/kayuh_ble_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_message_button.dart';
import 'kayuh_device_screen.dart';

export '../widgets/kayuh_message_button.dart';

/// Halaman Pesan & Notifikasi Kayuah:
/// 1. Status & waktu perangkat terhubung
/// 2. Notifikasi pengikut baru dari database
/// 3. Pencapaian semua aktivitas pengguna
/// 4. Riwayat pesan tersimpan (geser kiri atau kanan untuk menghapus)
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({
    super.key,
    required this.activities,
    required this.userName,
    this.followers = const [],
    this.storedMessages = const [],
    this.userId = 0,
    this.apiBaseUrl = 'https://kayuah.paradiseofmath.com',
  });

  final List<ActivityModel> activities;
  final String userName;
  final List<FollowerNotification> followers;
  final List<StoredMessage> storedMessages;
  final int userId;
  final String apiBaseUrl;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  static const String _dismissedPrefsKey = 'kayuah_dismissed_msg_keys_v1';

  late List<FollowerNotification> _followers;
  late List<StoredMessage> _storedMessages;
  Set<String> _dismissedKeys = <String>{};
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
    _followers = List.of(widget.followers);
    _storedMessages = List.of(widget.storedMessages);
    _loadDismissed();
    _refreshAll();
    _tickTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_dismissedPrefsKey) ?? const [];
    if (!mounted) return;
    setState(() => _dismissedKeys = saved.toSet());
  }

  Future<void> _dismissByKey(String key, {StoredMessage? stored}) async {
    setState(() {
      _dismissedKeys.add(key);
      if (stored != null) {
        _storedMessages.removeWhere((m) => m.id == stored.id);
      }
    });
    if (stored != null) {
      unawaited(DatabaseHelper.instance.deleteMessage(stored.id));
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_dismissedPrefsKey, _dismissedKeys.toList());
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Pesan dihapus.'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _refreshAll() async {
    final localMsgs = await DatabaseHelper.instance.getMessages();
    if (mounted && localMsgs.isNotEmpty) {
      setState(() {
        _storedMessages = localMsgs.map(StoredMessage.fromMap).toList();
      });
    }
    if (widget.userId <= 0) return;

    final results = await Future.wait([
      const AuthService().fetchFollowProfile(
        baseUrl: widget.apiBaseUrl,
        userId: widget.userId,
      ),
      const AuthService().fetchMessages(
        baseUrl: widget.apiBaseUrl,
        userId: widget.userId,
      ),
    ]);
    if (!mounted) return;
    final followRes = results[0];
    final msgRes = results[1];
    setState(() {
      if (followRes != null) {
        final raw = (followRes['followers'] as List?) ?? const [];
        _followers = raw
            .map((e) => FollowerNotification.fromMap(
                Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (msgRes != null) {
        final rawMsgs = (msgRes['messages'] as List?) ?? const [];
        if (rawMsgs.isNotEmpty) {
          _storedMessages = rawMsgs
              .map((e) =>
                  StoredMessage.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
      }
    });
  }

  Future<void> _markAllRead() async {
    await DatabaseHelper.instance.markAllMessagesRead();
    if (widget.userId > 0) {
      await const AuthService().markMessagesRead(
        baseUrl: widget.apiBaseUrl,
        userId: widget.userId,
      );
    }
    if (!mounted) return;
    setState(() {
      _storedMessages = _storedMessages
          .map((m) => StoredMessage(
                id: m.id,
                type: m.type,
                title: m.title,
                body: m.body,
                isRead: true,
                createdAt: m.createdAt,
              ))
          .toList();
    });
  }

  String _formatClock(DateTime dt) {
    final local = dt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatElapsed(DateTime dt) {
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.isNegative || diff.inSeconds < 60) return 'Sekarang';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  String _formatClockAndElapsed(DateTime dt) =>
      '${_formatElapsed(dt)} · ${_formatClock(dt)}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final greetingName = widget.userName.trim().isNotEmpty
        ? widget.userName.trim()
        : 'Pesepeda Padang';

    double totalDistanceMeters = 0;
    int totalDurationSeconds = 0;
    ActivityModel? bestActivity;
    for (final a in widget.activities) {
      totalDistanceMeters += a.distanceMeters;
      totalDurationSeconds += a.durationSeconds;
      if (bestActivity == null ||
          a.distanceMeters > bestActivity.distanceMeters) {
        bestActivity = a;
      }
    }

    final visibleFollowers = _followers
        .where((f) => !_dismissedKeys.contains('follower_${f.id}'))
        .toList();
    final visibleActivities = widget.activities
        .where((a) => !_dismissedKeys.contains('act_${a.id ?? a.startTime.toIso8601String()}'))
        .toList();

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: const Text(
          'Pesan & Notifikasi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_storedMessages.any((m) => !m.isRead))
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Tandai dibaca'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            AppUpdateService.instance,
            KayuhBleService.instance,
          ]),
          builder: (context, _) {
            final updater = AppUpdateService.instance;
            final ble = KayuhBleService.instance;
            final update = updater.availableUpdate;
            final connectedTime = ble.connectedAt ?? DateTime.now();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Geser pesan ke kiri atau kanan untuk menghapus',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (update != null &&
                    !_dismissedKeys.contains('update_${update.version}'))
                  _dismissibleCard(
                    context,
                    itemKey: 'update_${update.version}',
                    icon: Icons.system_update_rounded,
                    accent: AppColors.signOrange,
                    title: 'Pembaruan Tersedia · v${update.version}',
                    body: update.notes,
                    time: 'Sekarang',
                    trailing: FilledButton(
                      onPressed: updater.downloading
                          ? null
                          : updater.downloadAndInstallUpdate,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.signOrange,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(updater.downloading ? 'Mengunduh…' : 'Update'),
                    ),
                  ),
                if (!_dismissedKeys.contains('device_status'))
                  _dismissibleCard(
                    context,
                    itemKey: 'device_status',
                    icon: ble.isConnected
                        ? Icons.bluetooth_connected
                        : Icons.memory_outlined,
                    accent:
                        ble.isConnected ? AppColors.forest : AppColors.asphalt,
                    title: ble.isConnected
                        ? 'Perangkat ${ble.deviceName} Terhubung'
                        : 'Status Perangkat KAYUAH',
                    body: ble.isConnected
                        ? 'Tersampaikan sejak jam ${_formatClock(connectedTime)} '
                            '(${_formatElapsed(connectedTime)}). '
                            'Baterai ${ble.batteryPercent ?? 100}% · Sinyal ${ble.rssiDbm ?? '-'} dBm.'
                        : 'Hubungkan perangkat Arduino UNO R4 (Kayuh-R4) lewat tombol Perangkat di Beranda.',
                    time: ble.isConnected
                        ? _formatClockAndElapsed(connectedTime)
                        : 'Siap',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const KayuhDeviceScreen(),
                        ),
                      );
                    },
                  ),
                if (visibleFollowers.isNotEmpty) ...[
                  _sectionHeader(
                    context,
                    'Pengikut Baru (${visibleFollowers.length})',
                  ),
                  for (final f in visibleFollowers)
                    _dismissibleCard(
                      context,
                      itemKey: 'follower_${f.id}',
                      icon: Icons.person_add_alt_1_rounded,
                      accent: AppColors.signOrange,
                      title: '${f.name} mengikuti akunmu',
                      body:
                          '${f.name} (${f.email}) mulai mengikuti akun KAYUAH kamu.',
                      time: f.followedAt != null
                          ? _formatClockAndElapsed(f.followedAt!)
                          : 'Baru saja',
                    ),
                ],
                if (visibleActivities.isNotEmpty) ...[
                  _sectionHeader(
                    context,
                    'Pencapaian Aktivitas (${visibleActivities.length})',
                  ),
                  if (!_dismissedKeys.contains('activity_summary'))
                    _dismissibleCard(
                      context,
                      itemKey: 'activity_summary',
                      icon: Icons.emoji_events_rounded,
                      accent: const Color(0xFFD97706),
                      title:
                          'Total ${widget.activities.length} Aktivitas Tercapai!',
                      body:
                          'Total jarak ${formatDistance(totalDistanceMeters)} · '
                          'Waktu bergerak ${formatDuration(totalDurationSeconds)}'
                          '${bestActivity != null ? ' · Rekor terjauh: ${formatDistance(bestActivity.distanceMeters)}' : ''}.',
                      time: 'Rekap',
                    ),
                  for (final a in visibleActivities)
                    _dismissibleCard(
                      context,
                      itemKey: 'act_${a.id ?? a.startTime.toIso8601String()}',
                      icon: bestActivity?.id == a.id &&
                              widget.activities.length > 1
                          ? Icons.workspace_premium_rounded
                          : Icons.directions_bike,
                      accent: AppColors.signOrange,
                      title: bestActivity?.id == a.id &&
                              widget.activities.length > 1
                          ? 'Rekor Terjauh · ${a.title}'
                          : '${a.sportType}: ${a.title}',
                      body:
                          'Jarak ${formatDistance(a.distanceMeters)} dalam ${formatDuration(a.durationSeconds)} '
                          '(rata-rata ${formatSpeed(a.avgSpeedKmh)}).',
                      time: _formatClockAndElapsed(a.startTime),
                    ),
                ],
                if (_storedMessages.isNotEmpty) ...[
                  _sectionHeader(
                    context,
                    'Riwayat Pesan Database (${_storedMessages.length})',
                  ),
                  for (final m in _storedMessages)
                    _dismissibleCard(
                      context,
                      itemKey: 'stored_${m.id}',
                      stored: m,
                      icon: switch (m.type) {
                        'device_connected' => Icons.bluetooth_connected,
                        'follow' => Icons.person_add_alt_1_rounded,
                        'activity' => Icons.emoji_events_rounded,
                        _ => Icons.notifications_none_rounded,
                      },
                      accent: switch (m.type) {
                        'device_connected' => AppColors.forest,
                        'follow' => AppColors.signOrange,
                        'activity' => const Color(0xFFD97706),
                        _ => AppColors.asphalt,
                      },
                      title: m.isRead ? m.title : '● ${m.title}',
                      body: m.body,
                      time: _formatClockAndElapsed(m.createdAt),
                    ),
                ],
                if (!_dismissedKeys.contains('welcome_info'))
                  _dismissibleCard(
                    context,
                    itemKey: 'welcome_info',
                    icon: Icons.waving_hand_outlined,
                    accent: AppColors.forest,
                    title: 'Selamat datang, $greetingName!',
                    body:
                        'Rekam rute sepeda, lari, jalan, motor, atau mobil secara offline maupun online. Semua riwayat tersimpan rapi di akunmu.',
                    time: 'Info KAYUAH',
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8, left: 2),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _dismissibleCard(
    BuildContext context, {
    required String itemKey,
    StoredMessage? stored,
    required IconData icon,
    required Color accent,
    required String title,
    required String body,
    required String time,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return KayuhDismissibleMessageCard(
      itemKey: itemKey,
      icon: icon,
      accent: accent,
      title: title,
      body: body,
      time: time,
      trailing: trailing,
      onTap: onTap,
      onDismissed: () => _dismissByKey(itemKey, stored: stored),
    );
  }
}
