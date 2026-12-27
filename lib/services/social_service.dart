import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity.dart';

class SocialUser {
  final String id;
  final String name;
  final String city;
  final String bio;
  final String favoriteSport;
  final int baseFollowers;
  final int followingCount;
  final List<ActivityModel> activities;

  const SocialUser({
    required this.id,
    required this.name,
    required this.city,
    required this.bio,
    required this.favoriteSport,
    required this.baseFollowers,
    required this.followingCount,
    required this.activities,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'K';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

/// Mengelola daftar teman/komunitas serta status Follow / Unfollow secara lokal
/// menggunakan SharedPreferences.
class SocialService extends ChangeNotifier {
  SocialService._();
  static final SocialService instance = SocialService._();

  static const _prefsKey = 'kayuah_following_ids_v1';

  final Set<String> _followingIds = {'rani', 'sari'};
  bool _loaded = false;

  List<SocialUser> get users => _communityUsers;

  bool isFollowing(String userId) => _followingIds.contains(userId);

  int get totalFollowing => _followingIds.length;

  int followersFor(SocialUser user) =>
      user.baseFollowers + (isFollowing(user.id) ? 1 : 0);

  List<({SocialUser user, ActivityModel activity})> get followedActivities {
    final list = <({SocialUser user, ActivityModel activity})>[];
    for (final u in _communityUsers) {
      if (!isFollowing(u.id)) continue;
      for (final a in u.activities) {
        list.add((user: u, activity: a));
      }
    }
    list.sort((a, b) => b.activity.startTime.compareTo(a.activity.startTime));
    return list;
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_prefsKey);
      if (saved != null) {
        _followingIds
          ..clear()
          ..addAll(saved);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> toggleFollow(String userId) async {
    if (_followingIds.contains(userId)) {
      _followingIds.remove(userId);
    } else {
      _followingIds.add(userId);
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, _followingIds.toList());
    } catch (_) {}
  }

  Future<void> unfollow(String userId) async {
    if (!_followingIds.contains(userId)) return;
    _followingIds.remove(userId);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, _followingIds.toList());
    } catch (_) {}
  }
}

List<TrackPoint> _buildRoute(
  double startLat,
  double startLng,
  double dLat,
  double dLng,
  DateTime start,
) {
  return List.generate(
    18,
    (i) => TrackPoint(
      lat: startLat + dLat * (i / 17),
      lng: startLng + dLng * (i / 17) + (i.isEven ? 0.0005 : -0.0005),
      elevation: 6.0 + (i % 5) * 3.0,
      timestamp: start.add(Duration(minutes: i * 3)),
    ),
  );
}

final List<SocialUser> _communityUsers = [
  SocialUser(
    id: 'rani',
    name: 'Rani Amelia',
    city: 'Padang',
    bio: 'Gowes pagi sepanjang Pantai Padang & Teluk Bayur.',
    favoriteSport: 'Sepeda',
    baseFollowers: 412,
    followingCount: 128,
    activities: [
      ActivityModel(
        id: -101,
        title: 'Gowes Pantai Padang → Teluk Bayur',
        sportType: 'Sepeda',
        startTime: DateTime.now().subtract(const Duration(hours: 5)),
        durationSeconds: 3120,
        distanceMeters: 18450,
        avgSpeedKmh: 21.3,
        maxSpeedKmh: 34.8,
        elevationGainMeters: 84,
        points: _buildRoute(
          -0.9492,
          100.3543,
          -0.042,
          0.025,
          DateTime.now().subtract(const Duration(hours: 5)),
        ),
      ),
    ],
  ),
  SocialUser(
    id: 'dimas',
    name: 'Dimas Pratama',
    city: 'Bukittinggi',
    bio: 'Penikmat tanjakan Lembah Anai & Jam Gadang.',
    favoriteSport: 'Sepeda',
    baseFollowers: 890,
    followingCount: 215,
    activities: [
      ActivityModel(
        id: -102,
        title: 'Tanjakan Lembah Anai',
        sportType: 'Sepeda',
        startTime: DateTime.now().subtract(const Duration(hours: 14)),
        durationSeconds: 4680,
        distanceMeters: 26300,
        avgSpeedKmh: 20.2,
        maxSpeedKmh: 42.1,
        elevationGainMeters: 420,
        points: _buildRoute(
          -0.4612,
          100.3350,
          0.06,
          0.03,
          DateTime.now().subtract(const Duration(hours: 14)),
        ),
      ),
    ],
  ),
  SocialUser(
    id: 'sari',
    name: 'Sari Wulandari',
    city: 'Padang Panjang',
    bio: 'Lari tempo 5K–10K rutin setiap akhir pekan.',
    favoriteSport: 'Lari',
    baseFollowers: 305,
    followingCount: 94,
    activities: [
      ActivityModel(
        id: -103,
        title: 'Lari Pagi GOR Agus Salim',
        sportType: 'Lari',
        startTime: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
        durationSeconds: 2150,
        distanceMeters: 6400,
        avgSpeedKmh: 10.7,
        maxSpeedKmh: 14.2,
        elevationGainMeters: 22,
        points: _buildRoute(
          -0.9310,
          100.3588,
          0.014,
          0.011,
          DateTime.now().subtract(const Duration(days: 1, hours: 2)),
        ),
      ),
    ],
  ),
  SocialUser(
    id: 'fajar',
    name: 'Fajar Ramadhan',
    city: 'Solok',
    bio: 'Touring motor lintas Danau Singkarak.',
    favoriteSport: 'Motor',
    baseFollowers: 520,
    followingCount: 162,
    activities: [
      ActivityModel(
        id: -104,
        title: 'Touring Danau Singkarak',
        sportType: 'Motor',
        startTime: DateTime.now().subtract(const Duration(days: 2)),
        durationSeconds: 3840,
        distanceMeters: 42800,
        avgSpeedKmh: 40.1,
        maxSpeedKmh: 68.5,
        elevationGainMeters: 210,
        points: _buildRoute(
          -0.6300,
          100.5400,
          0.08,
          0.05,
          DateTime.now().subtract(const Duration(days: 2)),
        ),
      ),
    ],
  ),
];
