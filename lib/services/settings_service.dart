import 'package:shared_preferences/shared_preferences.dart';

import '../utils/formatters.dart';


/// Pengaturan pengguna yang disimpan lokal dengan shared_preferences.
class AppSettings {
  /// Nilai target kalori sesuai periode yang dipilih.
  final double calorieTargetValue;
  final bool calorieTargetWeekly;
  final int stepsTarget;
  final int activeMinutesTarget;
  final double currentWeightKg;
  final double targetWeightKg;
  final bool autoPauseEnabled;
  final bool voiceEnabled;
  final int voiceIntervalMeters;

  final String liveRecipient;
  final int liveDurationHours;
  final String liveCode;
  final bool liveActive;
  final DateTime? liveStartedAt;

  final int userId;
  final String userName;
  final String userEmail;
  final DateTime? birthDate;
  final bool isLoggedIn;
  final bool hasSeenGuide;
  final String apiBaseUrl;

  const AppSettings({
    this.calorieTargetValue = 600,
    this.calorieTargetWeekly = false,
    this.stepsTarget = 10000,
    this.activeMinutesTarget = 120,
    this.currentWeightKg = 70,
    this.targetWeightKg = 65,
    this.autoPauseEnabled = true,
    this.voiceEnabled = true,
    this.voiceIntervalMeters = 1000,
    this.liveRecipient = 'Ibu',
    this.liveDurationHours = 2,
    this.liveCode = '',
    this.liveActive = false,
    this.liveStartedAt,
    this.userId = 0,
    this.userName = '',
    this.userEmail = '',
    this.birthDate,
    this.isLoggedIn = false,
    this.hasSeenGuide = false,
    this.apiBaseUrl = 'https://kayuah.paradiseofmath.com',
  });

  bool get hasCompletedOnboarding =>
      isLoggedIn && userName.trim().isNotEmpty;

  double get dailyCalorieTarget =>
      calorieTargetWeekly ? calorieTargetValue / 7 : calorieTargetValue;

  double get weeklyCalorieTarget =>
      calorieTargetWeekly ? calorieTargetValue : calorieTargetValue * 7;

  /// Perkiraan memakai patokan 1 kg lemak ≈ 7.700 kkal defisit.
  /// Asumsinya makanan berada di kebutuhan pemeliharaan, sehingga kalori
  /// aktif yang terbakar menjadi defisit.
  double get projectedKgPerWeek => weeklyCalorieTarget / 7700;
  double get projectedKgPerMonth => dailyCalorieTarget * 30.44 / 7700;

  double get weightToLoseKg => currentWeightKg - targetWeightKg;

  double? get projectedWeeksToTarget {
    if (weightToLoseKg <= 0 || projectedKgPerWeek <= 0) return null;
    return weightToLoseKg / projectedKgPerWeek;
  }

  bool get calorieTargetTooAggressive => dailyCalorieTarget > 1000;

  AppSettings copyWith({
    double? calorieTargetValue,
    bool? calorieTargetWeekly,
    int? stepsTarget,
    int? activeMinutesTarget,
    double? currentWeightKg,
    double? targetWeightKg,
    bool? autoPauseEnabled,
    bool? voiceEnabled,
    int? voiceIntervalMeters,
    String? liveRecipient,
    int? liveDurationHours,
    String? liveCode,
    bool? liveActive,
    DateTime? liveStartedAt,
    bool clearLiveStartedAt = false,
    int? userId,
    String? userName,
    String? userEmail,
    DateTime? birthDate,
    bool? isLoggedIn,
    bool? hasSeenGuide,
    String? apiBaseUrl,
  }) {
    return AppSettings(
      calorieTargetValue: calorieTargetValue ?? this.calorieTargetValue,
      calorieTargetWeekly: calorieTargetWeekly ?? this.calorieTargetWeekly,
      stepsTarget: stepsTarget ?? this.stepsTarget,
      activeMinutesTarget: activeMinutesTarget ?? this.activeMinutesTarget,
      currentWeightKg: currentWeightKg ?? this.currentWeightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      autoPauseEnabled: autoPauseEnabled ?? this.autoPauseEnabled,
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      voiceIntervalMeters: voiceIntervalMeters ?? this.voiceIntervalMeters,
      liveRecipient: liveRecipient ?? this.liveRecipient,
      liveDurationHours: liveDurationHours ?? this.liveDurationHours,
      liveCode: liveCode ?? this.liveCode,
      liveActive: liveActive ?? this.liveActive,
      liveStartedAt:
          clearLiveStartedAt ? null : liveStartedAt ?? this.liveStartedAt,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      birthDate: birthDate ?? this.birthDate,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      hasSeenGuide: hasSeenGuide ?? this.hasSeenGuide,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
    );
  }
}

class SettingsService {
  const SettingsService();

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final started = prefs.getString('liveStartedAt');
    final birthRaw = prefs.getString('birthDate');
    final savedUrl = (prefs.getString('apiBaseUrl') ?? '').trim();
    final resolvedApiUrl = (savedUrl.isEmpty ||
            savedUrl == 'http://localhost:3000' ||
            savedUrl == 'http://127.0.0.1:3000')
        ? 'https://kayuah.paradiseofmath.com'
        : savedUrl;
    return AppSettings(
      calorieTargetValue: prefs.getDouble('calorieTargetValue') ?? 600,
      calorieTargetWeekly: prefs.getBool('calorieTargetWeekly') ?? false,
      stepsTarget: prefs.getInt('stepsTarget') ?? 10000,
      activeMinutesTarget: prefs.getInt('activeMinutesTarget') ?? 120,
      currentWeightKg: prefs.getDouble('currentWeightKg') ?? 70,
      targetWeightKg: prefs.getDouble('targetWeightKg') ?? 65,
      autoPauseEnabled: prefs.getBool('autoPauseEnabled') ?? true,
      voiceEnabled: prefs.getBool('voiceEnabled') ?? true,
      voiceIntervalMeters: prefs.getInt('voiceIntervalMeters') ?? 1000,
      liveRecipient: prefs.getString('liveRecipient') ?? 'Ibu',
      liveDurationHours: prefs.getInt('liveDurationHours') ?? 2,
      liveCode: prefs.getString('liveCode') ?? '',
      liveActive: prefs.getBool('liveActive') ?? false,
      liveStartedAt: started == null ? null : DateTime.tryParse(started),
      userId: prefs.getInt('userId') ?? 0,
      userName: prefs.getString('userName') ?? '',
      userEmail: prefs.getString('userEmail') ?? '',
      birthDate: birthRaw == null ? null : DateTime.tryParse(birthRaw),
      isLoggedIn: prefs.getBool('isLoggedIn') ?? false,
      hasSeenGuide: prefs.getBool('hasSeenGuide') ?? false,
      apiBaseUrl: resolvedApiUrl,
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('calorieTargetValue', settings.calorieTargetValue);
    await prefs.setBool('calorieTargetWeekly', settings.calorieTargetWeekly);
    await prefs.setInt('stepsTarget', settings.stepsTarget);
    await prefs.setInt('activeMinutesTarget', settings.activeMinutesTarget);
    await prefs.setDouble('currentWeightKg', settings.currentWeightKg);
    await prefs.setDouble('targetWeightKg', settings.targetWeightKg);
    await prefs.setBool('autoPauseEnabled', settings.autoPauseEnabled);
    await prefs.setBool('voiceEnabled', settings.voiceEnabled);
    await prefs.setInt('voiceIntervalMeters', settings.voiceIntervalMeters);
    await prefs.setString('liveRecipient', settings.liveRecipient);
    await prefs.setInt('liveDurationHours', settings.liveDurationHours);
    await prefs.setString('liveCode', settings.liveCode);
    await prefs.setBool('liveActive', settings.liveActive);
    await prefs.setInt('userId', settings.userId);
    await prefs.setString('userName', settings.userName);
    await prefs.setString('userEmail', settings.userEmail);
    await prefs.setBool('isLoggedIn', settings.isLoggedIn);
    await prefs.setBool('hasSeenGuide', settings.hasSeenGuide);
    await prefs.setString('apiBaseUrl', settings.apiBaseUrl);
    if (settings.birthDate == null) {
      await prefs.remove('birthDate');
    } else {
      await prefs.setString(
        'birthDate',
        settings.birthDate!.toIso8601String(),
      );
    }
    if (settings.liveStartedAt == null) {
      await prefs.remove('liveStartedAt');
    } else {
      await prefs.setString(
        'liveStartedAt',
        settings.liveStartedAt!.toIso8601String(),
      );
    }
  }
}

class DailyStat {
  final DateTime date;
  final double calories;
  final double steps;
  final double activeMinutes;
  final bool isSample;

  const DailyStat({
    required this.date,
    required this.calories,
    required this.steps,
    required this.activeMinutes,
    this.isSample = false,
  });

  DailyStat plus({
    double calories = 0,
    double steps = 0,
    double activeMinutes = 0,
  }) {
    return DailyStat(
      date: date,
      calories: this.calories + calories,
      steps: this.steps + steps,
      activeMinutes: this.activeMinutes + activeMinutes,
      isSample: isSample,
    );
  }
}

/// Nilai harian untuk cincin Statistik.
///
/// Langkah dan waktu aktif sepanjang hari nantinya berasal dari
/// Redmi Watch 3 melalui Mi Fitness / Health Connect. Untuk sekarang,
/// bila belum ada nilai tersimpan, aplikasi membuat seed contoh yang
/// diberi label jelas di UI. Aktivitas non-contoh yang direkam Kayuh
/// ditambahkan di Beranda.
class DailyStatsService {
  const DailyStatsService();

  String _key(DateTime date, String field, int userId) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return 'daily_u${userId}_$y$m${d}_$field';
  }

  Future<List<DailyStat>> loadWeek(
    DateTime anyDayInWeek, {
    int userId = 0,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final monday = mondayOf(anyDayInWeek);
    final today = dateOnly(DateTime.now());
    return List.generate(7, (i) {
      final date = monday.add(Duration(days: i));
      if (date.isAfter(today)) {
        return DailyStat(date: date, calories: 0, steps: 0, activeMinutes: 0);
      }
      return DailyStat(
        date: date,
        calories: prefs.getDouble(_key(date, 'calories', userId)) ?? 0,
        steps: prefs.getDouble(_key(date, 'steps', userId)) ?? 0,
        activeMinutes:
            prefs.getDouble(_key(date, 'activeMinutes', userId)) ?? 0,
        isSample: prefs.getBool(_key(date, 'isSample', userId)) ?? false,
      );
    });
  }
}
