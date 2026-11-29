import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:usage_stats/usage_stats.dart';

import '../models/app_usage.dart';
import '../services/notification_service.dart';

class ScreenTimeProvider extends ChangeNotifier {
  Duration _todayUsage = Duration.zero;
  List<AppUsageInfo> _apps = [];
  bool _hasPermission = false;
  bool _isLoading = true;
  bool _isInBreak = false;
  DateTime? _breakEndsAt;
  Timer? _refreshTimer;
  Timer? _breakTimer;

  bool _notifiedOneThird = false;
  bool _notifiedTwoThird = false;
  bool _notifiedThirtyMin = false;
  bool _notifiedLimit = false;

  Duration get todayUsage => _todayUsage;
  List<AppUsageInfo> get apps => _apps;
  bool get hasPermission => _hasPermission;
  bool get isLoading => _isLoading;
  bool get isInBreak => _isInBreak;
  DateTime? get breakEndsAt => _breakEndsAt;

  Future<void> init() async {
    await checkPermission();
    await refresh();
    _refreshTimer = Timer.periodic(const Duration(minutes: 2), (_) => refresh());
  }

  Future<void> checkPermission() async {
    try {
      _hasPermission = await UsageStats.checkUsagePermission() ?? false;
    } catch (_) {
      _hasPermission = false;
    }
    notifyListeners();
  }

  Future<void> requestPermission() async {
    try {
      await UsageStats.grantUsagePermission();
      await Future.delayed(const Duration(seconds: 1));
      await checkPermission();
      if (_hasPermission) await refresh();
    } catch (e) {
      debugPrint('Permission error: $e');
    }
  }

  Future<void> refresh() async {
    if (!_hasPermission) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);

      final stats = await UsageStats.queryUsageStats(start, now);
      final Map<String, Duration> usageMap = {};

      for (final s in stats) {
        // Prefer typed getter; fall back to parsing string field
        final int ms = s.totalTimeInForegroundMs ??
            int.tryParse(s.totalTimeInForeground ?? '0') ??
            0;
        if (ms > 0 && s.packageName != null) {
          usageMap[s.packageName!] =
              (usageMap[s.packageName!] ?? Duration.zero) +
                  Duration(milliseconds: ms);
        }
      }

      final sorted = usageMap.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      _apps = sorted.map((e) {
        return AppUsageInfo(
          packageName: e.key,
          appName: _prettyName(e.key),
          usage: e.value,
        );
      }).toList();

      _todayUsage = usageMap.values.fold(Duration.zero, (a, b) => a + b);

      // Demo data so UI is never empty on first launch
      if (_todayUsage.inMinutes < 1 && _apps.isEmpty) {
        _todayUsage = const Duration(hours: 1, minutes: 12);
        _apps = [
          AppUsageInfo(
            packageName: 'com.instagram.android',
            appName: 'Instagram',
            usage: const Duration(minutes: 38),
          ),
          AppUsageInfo(
            packageName: 'com.google.android.youtube',
            appName: 'YouTube',
            usage: const Duration(minutes: 25),
          ),
          AppUsageInfo(
            packageName: 'com.whatsapp',
            appName: 'WhatsApp',
            usage: const Duration(minutes: 18),
          ),
          AppUsageInfo(
            packageName: 'com.android.chrome',
            appName: 'Chrome',
            usage: const Duration(minutes: 12),
          ),
        ];
      }
    } catch (e) {
      debugPrint('Usage refresh error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _prettyName(String package) {
    final parts = package.split('.');
    if (parts.isEmpty) return package;
    return parts.last
        .replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m[1]}')
        .trim()
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  void evaluateThresholds(
    Duration limit,
    String customReminder,
    int breakMinutes,
  ) {
    if (limit.inMinutes <= 0) return;

    final used = _todayUsage.inMinutes;
    final limitMin = limit.inMinutes;
    final oneThird = (limitMin / 3).round();
    final twoThird = (limitMin * 2 / 3).round();
    final thirtyBefore = limitMin - 30;

    if (!_notifiedOneThird && used >= oneThird && used < twoThird) {
      _notifiedOneThird = true;
      NotificationService.instance.show(
        id: 1,
        title: 'Clausus',
        body: 'Csinálj valami hasznosat! — 1/3 képernyőidő felhasználva.',
      );
      _startBreak(breakMinutes);
    }

    if (!_notifiedTwoThird && used >= twoThird && used < thirtyBefore) {
      _notifiedTwoThird = true;
      NotificationService.instance.show(
        id: 2,
        title: 'Clausus',
        body: 'Csinálj valami hasznosat! — 2/3 képernyőidő felhasználva.',
      );
      _startBreak(breakMinutes);
    }

    if (!_notifiedThirtyMin && used >= thirtyBefore && used < limitMin) {
      _notifiedThirtyMin = true;
      NotificationService.instance.show(
        id: 3,
        title: 'Clausus',
        body: 'Csinálj valami hasznosat! — Már csak 30 perc van hátra.',
      );
      _startBreak(breakMinutes);
    }

    if (!_notifiedLimit && used >= limitMin) {
      _notifiedLimit = true;
      NotificationService.instance.show(
        id: 4,
        title: 'Clausus — Limit elérve',
        body: customReminder,
      );
    }
  }

  void _startBreak(int minutes) {
    if (_isInBreak) return;
    _isInBreak = true;
    _breakEndsAt = DateTime.now().add(Duration(minutes: minutes));
    notifyListeners();

    _breakTimer?.cancel();
    _breakTimer = Timer(Duration(minutes: minutes), () {
      _isInBreak = false;
      _breakEndsAt = null;
      notifyListeners();
      NotificationService.instance.show(
        id: 5,
        title: 'Clausus',
        body: 'A szünet véget ért. Folytathatod — óvatosan!',
      );
    });
  }

  void forceEndBreak() {
    _breakTimer?.cancel();
    _isInBreak = false;
    _breakEndsAt = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _breakTimer?.cancel();
    super.dispose();
  }
}
