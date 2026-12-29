import 'package:material_ui/material_ui.dart';

import '../services/app_update_service.dart';
import '../services/kayuh_ble_service.dart';
import '../theme/app_theme.dart';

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

class KayuhDismissibleMessageCard extends StatelessWidget {
  const KayuhDismissibleMessageCard({
    super.key,
    required this.itemKey,
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
    required this.time,
    required this.onDismissed,
    this.trailing,
    this.onTap,
  });

  final String itemKey;
  final IconData icon;
  final Color accent;
  final String title;
  final String body;
  final String time;
  final VoidCallback onDismissed;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget swipeBg(Alignment alignment) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: alignment,
          decoration: BoxDecoration(
            color: scheme.error,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_outline_rounded, color: Colors.white),
              SizedBox(width: 6),
              Text('Hapus', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ],
          ),
        );

    return Dismissible(
      key: ValueKey(itemKey),
      direction: DismissDirection.horizontal,
      background: swipeBg(Alignment.centerLeft),
      secondaryBackground: swipeBg(Alignment.centerRight),
      onDismissed: (_) => onDismissed(),
      child: Container(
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
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            time,
                            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13, height: 1.4),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(height: 10),
                        trailing!,
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
