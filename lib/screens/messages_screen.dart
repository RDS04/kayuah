import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../services/app_update_service.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/kayuh_ble_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'kayuh_device_screen.dart';

class StoredMessage {
  final int id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const StoredMessage({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory StoredMessage.fromMap(Map<String, dynamic> map) {
    final rawRead = map['isRead'];
    final isRead = rawRead is bool ? rawRead : (rawRead == 1);
    return StoredMessage(
      id: (map['id'] as num?)?.toInt() ?? 0,
      type: (map['type'] as String?) ?? 'info',
      title: (map['title'] as String?) ?? 'Notifikasi',
      body: (map['body'] as String?) ?? '',
      isRead: isRead,
      createdAt:
          DateTime.tryParse('${map['createdAt'] ?? ''}')?.toLocal() ??
              DateTime.now(),
    );
  }
}

class FollowerNotification {
  final int id;
  final String name;
  final String email;
  final DateTime? followedAt;

  const FollowerNotification({
    required this.id,
    required this.name,
    required this.email,
    this.followedAt,
  });

  factory FollowerNotification.fromMap(Map<String, dynamic> map) {
    return FollowerNotification(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: (map['name'] as String?) ?? 'Pengguna Kayuah',
      email: (map['email'] as String?) ?? '',
      followedAt: DateTime.tryParse('${map['followedAt'] ?? ''}')?.toLocal(),
    );
  }
}

/// Tombol ikon Pesan untuk header Beranda, tepat di sebelah tombol Perangkat,
/// lengkap dengan lencana angka jumlah pesan masuk.
class KayuhMessageButton extends StatelessWidget {
  const KayuhMessageButton({
    super.key,
    required this.onTap,
    this.unreadCount = 0,
  });

  final VoidCallback onTap;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AppUpdateService.instance,
        KayuhBleService.instance,
      ]),
      builder: (context, _) {
        final totalCount = unreadCount +
            (AppUpdateService.instance.hasUpdate ? 1 : 0) +
            (KayuhBleService.instance.isConnected ? 1 : 0);
        final badgeText = totalCount > 99 ? '99+' : '$totalCount';

        return Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: const BorderSide(color: Color(0xFFE3E0DA)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: onTap,
            child: SizedBox(
              width: 42,
              height: 40,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.mail_outline_rounded,
                    size: 20,
                    color: Color(0xFF232323),
                  ),
                  if (totalCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.signOrange,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Halaman Pesan & Notifikasi Kayuah:
/// 1. Status & waktu perangkat terhubung (jam + durasi tersampaikan)
/// 2. Notifikasi pengikut baru dari database
/// 3. Pencapaian semua aktivitas pengguna
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({
    super.key,
    required this.activities,
    required this.userName,
    this.followers = const [],
    this.storedMessages = const [],
    this.userId = 0,
    this.apiBaseUrl = 'http://localhost:3000',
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
  late List<FollowerNotification> _followers;
  late List<StoredMessage> _storedMessages;
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
    _followers = List.of(widget.followers);
    _storedMessages = List.of(widget.storedMessages);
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

  String _formatClockAndElapsed(DateTime dt) {
    return '${_formatElapsed(dt)} · ${_formatClock(dt)}';
  }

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
                if (update != null)
                  _messageCard(
                    context,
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

                // 1. Notifikasi Perangkat Terhubung
                _messageCard(
                  context,
                  icon: ble.isConnected
                      ? Icons.bluetooth_connected
                      : Icons.memory_outlined,
                  accent: ble.isConnected ? AppColors.forest : AppColors.asphalt,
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

                // 2. Notifikasi Pengikut Baru
                if (_followers.isNotEmpty) ...[
                  _sectionHeader(
                    context,
                    'Pengikut Baru (${_followers.length})',
                  ),
                  for (final f in _followers)
                    _messageCard(
                      context,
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

                // 3. Pencapaian Semua Aktivitas
                if (widget.activities.isNotEmpty) ...[
                  _sectionHeader(
                    context,
                    'Pencapaian Aktivitas (${widget.activities.length})',
                  ),
                  _messageCard(
                    context,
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
                  for (final a in widget.activities)
                    _messageCard(
                      context,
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

                // 4. Riwayat Pesan Tersimpan di Database
                if (_storedMessages.isNotEmpty) ...[
                  _sectionHeader(
                    context,
                    'Riwayat Pesan Database (${_storedMessages.length})',
                  ),
                  for (final m in _storedMessages)
                    _messageCard(
                      context,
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

                _messageCard(
                  context,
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

  Widget _messageCard(
    BuildContext context, {
    required IconData icon,
    required Color accent,
    required String title,
    required String body,
    required String time,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          time,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(height: 10),
                      trailing,
                    ],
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
