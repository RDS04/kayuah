import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity.dart';
import 'auth_service.dart';

class SocialUser {
  final String id;
  final String name;
  final String city;
  final String bio;
  final String favoriteSport;
  final int baseFollowers;
  final int followingCount;
  final bool initialFollowing;
  final List<ActivityModel> activities;

  const SocialUser({
    required this.id,
    required this.name,
    required this.city,
    required this.bio,
    required this.favoriteSport,
    required this.baseFollowers,
    required this.followingCount,
    this.initialFollowing = false,
    required this.activities,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'K';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

/// Mengelola daftar teman/komunitas asli dari database MySQL `kayuah`
/// serta status Follow / Unfollow yang tersinkron ke server.
class SocialService extends ChangeNotifier {
  SocialService._();
  static final SocialService instance = SocialService._();

  static const _prefsKey = 'kayuah_following_ids_v2';

  final Set<String> _followingIds = {};
  List<SocialUser> _users = [];
  String _baseUrl = '';
  int _currentUserId = 0;

  List<SocialUser> get users => _users;

  bool isFollowing(String userId) => _followingIds.contains(userId);

  int get totalFollowing => _followingIds.length;

  int followersFor(SocialUser user) {
    final wasFollowing = user.initialFollowing;
    final nowFollowing = isFollowing(user.id);
    if (wasFollowing == nowFollowing) return user.baseFollowers;
    if (nowFollowing) return user.baseFollowers + 1;
    return (user.baseFollowers - 1).clamp(0, 999999);
  }

  List<({SocialUser user, ActivityModel activity})> get followedActivities {
    final list = <({SocialUser user, ActivityModel activity})>[];
    for (final u in _users) {
      if (!isFollowing(u.id)) continue;
      for (final a in u.activities) {
        list.add((user: u, activity: a));
      }
    }
    list.sort((a, b) => b.activity.startTime.compareTo(a.activity.startTime));
    return list;
  }

  Future<void> load({String? baseUrl, int userId = 0}) async {
    if (baseUrl != null && baseUrl.trim().isNotEmpty) {
      _baseUrl = baseUrl.trim();
    }
    if (userId > 0) {
      _currentUserId = userId;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_prefsKey);
      if (saved != null && _users.isEmpty) {
        _followingIds
          ..clear()
          ..addAll(saved);
      }
    } catch (_) {}

    if (_currentUserId > 0 && _baseUrl.isNotEmpty) {
      final res = await const AuthService().fetchFollowProfile(
        baseUrl: _baseUrl,
        userId: _currentUserId,
      );
      if (res != null && res['users'] is List) {
        final rawUsers = res['users'] as List;
        final nextUsers = <SocialUser>[];
        final serverFollowing = <String>{};

        for (final raw in rawUsers) {
          final m = Map<String, dynamic>.from(raw as Map);
          final uid = ((m['id'] as num?)?.toInt() ?? 0).toString();
          final isFollow = m['isFollowing'] == true;
          if (isFollow) serverFollowing.add(uid);

          final rawActs = (m['activities'] as List?) ?? const [];
          final parsedActs = rawActs.map((aRaw) {
            final am = Map<String, dynamic>.from(aRaw as Map);
            List<TrackPoint> pts = const [];
            try {
              final decoded =
                  jsonDecode((am['points_json'] as String?) ?? '[]') as List;
              pts = decoded
                  .map((p) =>
                      TrackPoint.fromMap(Map<String, dynamic>.from(p as Map)))
                  .toList();
            } catch (_) {}
            return ActivityModel(
              id: (am['id'] as num?)?.toInt(),
              title: (am['title'] as String?) ?? 'Aktivitas',
              sportType: (am['sport_type'] as String?) ?? 'Sepeda',
              startTime:
                  DateTime.tryParse((am['start_time'] as String?) ?? '') ??
                      DateTime.now(),
              durationSeconds:
                  (am['duration_seconds'] as num?)?.toInt() ?? 0,
              distanceMeters:
                  (am['distance_meters'] as num?)?.toDouble() ?? 0,
              avgSpeedKmh: (am['avg_speed_kmh'] as num?)?.toDouble() ?? 0,
              maxSpeedKmh: (am['max_speed_kmh'] as num?)?.toDouble() ?? 0,
              elevationGainMeters:
                  (am['elevation_gain_meters'] as num?)?.toDouble() ?? 0,
              stoppedSeconds: (am['stopped_seconds'] as num?)?.toInt() ?? 0,
              source: (am['source'] as String?) ?? 'manual',
              points: pts,
            );
          }).toList();

          final actCount = (m['activitiesCount'] as num?)?.toInt() ?? 0;
          final email = (m['email'] as String?) ?? '';
          nextUsers.add(
            SocialUser(
              id: uid,
              name: (m['name'] as String?) ?? 'Pengguna Kayuah',
              city: email.isNotEmpty ? email : 'Pengguna KAYUAH',
              bio: actCount > 0
                  ? '$actCount aktivitas terekam di KAYUAH.'
                  : 'Pengguna baru KAYUAH.',
              favoriteSport: (m['favoriteSport'] as String?) ?? 'Sepeda',
              baseFollowers: (m['followersCount'] as num?)?.toInt() ?? 0,
              followingCount: (m['followingCount'] as num?)?.toInt() ?? 0,
              initialFollowing: isFollow,
              activities: parsedActs,
            ),
          );
        }

        _users = nextUsers;
        _followingIds
          ..clear()
          ..addAll(serverFollowing);
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setStringList(_prefsKey, _followingIds.toList());
        } catch (_) {}
      }
    }

    notifyListeners();
  }

  Future<void> toggleFollow(String userId) async {
    if (_followingIds.contains(userId)) {
      _followingIds.remove(userId);
    } else {
      _followingIds.add(userId);
    }
    notifyListeners();

    final targetId = int.tryParse(userId) ?? 0;
    if (_currentUserId > 0 && targetId > 0 && _baseUrl.isNotEmpty) {
      await const AuthService().toggleFollowUser(
        baseUrl: _baseUrl,
        followerId: _currentUserId,
        followingId: targetId,
      );
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, _followingIds.toList());
    } catch (_) {}
  }

  Future<void> unfollow(String userId) async {
    if (!_followingIds.contains(userId)) return;
    await toggleFollow(userId);
  }

  void reset() {
    _followingIds.clear();
    _users = [];
    _baseUrl = '';
    _currentUserId = 0;
    notifyListeners();
  }
}
