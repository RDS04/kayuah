import 'package:material_ui/material_ui.dart';

import '../models/activity.dart';
import '../services/settings_service.dart';
import '../services/social_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/kayuh_widgets.dart';
import 'activity_detail_screen.dart';

/// Halaman profil pengguna lain: tampilkan info, tombol Ikuti / Batal Ikuti,
/// serta daftar aktivitas pengguna (terlihat penuh bila sudah mengikuti).
class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({
    super.key,
    required this.user,
    required this.settings,
  });

  final SocialUser user;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(
          user.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListenableBuilder(
        listenable: SocialService.instance,
        builder: (context, _) {
          final social = SocialService.instance;
          final following = social.isFollowing(user.id);
          final followers = social.followersFor(user);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF141916),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.signOrange,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            user.initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${user.city} · ${user.favoriteSport}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.70),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.bio,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _counter('Pengikut', formatNumber(followers)),
                        const SizedBox(width: 24),
                        _counter('Mengikuti', formatNumber(user.followingCount)),
                        const SizedBox(width: 24),
                        _counter('Aktivitas', '${user.activities.length}'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: following
                          ? OutlinedButton.icon(
                              onPressed: () async {
                                final ok = await confirmFollowToggleDialog(
                                  context,
                                  userName: user.name,
                                  currentlyFollowing: true,
                                );
                                if (!ok || !context.mounted) return;
                                await social.unfollow(user.id);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Berhenti mengikuti ${user.name}.',
                                    ),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.person_remove_outlined,
                                  size: 18),
                              label: const Text(
                                'Mengikuti · Batalkan Ikuti',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            )
                          : FilledButton.icon(
                              onPressed: () async {
                                final ok = await confirmFollowToggleDialog(
                                  context,
                                  userName: user.name,
                                  currentlyFollowing: false,
                                );
                                if (!ok || !context.mounted) return;
                                await social.toggleFollow(user.id);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Berhasil mengikuti ${user.name}.',
                                    ),
                                  ),
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.signOrange,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.person_add_alt_1, size: 18),
                              label: const Text(
                                'Ikuti Akun',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Aktivitas ${user.name}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              if (!following)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 34,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Ikuti ${user.name} untuk melihat detail aktivitas dan rute perjalanannya.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () async {
                          final ok = await confirmFollowToggleDialog(
                            context,
                            userName: user.name,
                            currentlyFollowing: false,
                          );
                          if (!ok || !context.mounted) return;
                          await social.toggleFollow(user.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Berhasil mengikuti ${user.name}.',
                              ),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.signOrange,
                        ),
                        child: const Text('Ikuti Sekarang'),
                      ),
                    ],
                  ),
                )
              else
                ...user.activities.map(
                  (activity) => _activityItem(context, activity),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _counter(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _activityItem(BuildContext context, ActivityModel activity) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.signOrange.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.route_outlined,
            color: AppColors.signOrange,
          ),
        ),
        title: Text(
          activity.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${formatDistance(activity.distanceMeters)} · '
          '${formatDuration(activity.durationSeconds)} · '
          '${formatSpeed(activity.avgSpeedKmh)}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ActivityDetailScreen(
                activity: activity,
                settings: settings,
              ),
            ),
          );
        },
      ),
    );
  }
}
