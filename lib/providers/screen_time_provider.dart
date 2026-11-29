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
  String? _error;
  Timer? _refreshTimer;
  Timer? _breakTimer;

  bool _notifiedOneThird = false;
  bool _notifiedTwoThird = false;
  bool _notifiedThirtyMin = false;
  bool _notifiedLimit = false;

  // Packages that inflate totals and are not user apps
  static const _ignoredPrefixes = [
    'com.android.systemui',
    'com.android.launcher',
    'com.google.android.apps.nexuslauncher',
    'com.sec.android.app.launcher',
    'com.miui.home',
    'com.huawei.android.launcher',
    'com.oppo.launcher',
    'com.android.settings',
    'android',
  ];

  Duration get todayUsage => _todayUsage;
  List<AppUsageInfo> get apps => _apps;
  bool get hasPermission => _hasPermission;
  bool get isLoading => _isLoading;
  bool get isInBreak => _isInBreak;
  DateTime? get breakEndsAt => _breakEndsAt;
  String? get error => _error;

  Future<void> init() async {
    await checkPermission();
    await refresh();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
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
      // User returns from settings – poll a few times
      for (var i = 0; i < 8; i++) {
        await Future.delayed(const Duration(seconds: 1));
        await checkPermission();
        if (_hasPermission) {
          await refresh();
          return;
        }
      }
    } catch (e) {
      debugPrint('Permission error: $e');
      _error = e.toString();
      notifyListeners();
    }
  }

  bool _isIgnored(String package) {
    for (final p in _ignoredPrefixes) {
      if (package == p || package.startsWith('$p.')) return true;
    }
    return false;
  }

  Future<void> refresh() async {
    await checkPermission();
    if (!_hasPermission) {
      _isLoading = false;
      _apps = [];
      _todayUsage = Duration.zero;
      _error = null;
      notifyListeners();
      return;
    }

    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);

      // Prefer aggregated map API when available
      Map<String, UsageInfo> aggregated = {};
      try {
        aggregated = await UsageStats.queryAndAggregateUsageStats(start, now);
      } catch (_) {
        aggregated = {};
      }

      final Map<String, Duration> usageMap = {};

      if (aggregated.isNotEmpty) {
        aggregated.forEach((pkg, info) {
          if (_isIgnored(pkg)) return;
          final ms = info.totalTimeInForegroundMs ??
              int.tryParse(info.totalTimeInForeground ?? '0') ??
              0;
          if (ms > 0) {
            usageMap[pkg] = Duration(milliseconds: ms);
          }
        });
      } else {
        final stats = await UsageStats.queryUsageStats(start, now);
        for (final s in stats) {
          final pkg = s.packageName;
          if (pkg == null || _isIgnored(pkg)) continue;
          final ms = s.totalTimeInForegroundMs ??
              int.tryParse(s.totalTimeInForeground ?? '0') ??
              0;
          if (ms > 0) {
            usageMap[pkg] =
                (usageMap[pkg] ?? Duration.zero) + Duration(milliseconds: ms);
          }
        }
      }

      final sorted = usageMap.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      _apps = sorted
          .map(
            (e) => AppUsageInfo(
              packageName: e.key,
              appName: _prettyName(e.key),
              usage: e.value,
            ),
          )
          .toList();

      _todayUsage = usageMap.values.fold(Duration.zero, (a, b) => a + b);
      _error = null;

      // No fake data when permission is granted – show zeros honestly
    } catch (e) {
      debugPrint('Usage refresh error: $e');
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _prettyName(String package) {
    final parts = package.split('.');
    if (parts.isEmpty) return package;
    var name = parts.last;
    if (name == 'android' && parts.length > 1) name = parts[parts.length - 2];
    return name
        .replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m[1]}')
        .replaceAll('_', ' ')
        .trim()
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  void evaluateThresholds(
    Duration limit,
    String customReminder,
    int breakMinutes,
  ) {
    if (limit.inMinutes <= 0 || !_hasPermission) return;

    final used = _todayUsage.inMinutes;
    final limitMin = limit.inMinutes;
    final oneThird = (limitMin / 3).round();
    final twoThird = (limitMin * 2 / 3).round();
    final thirtyBefore = (limitMin - 30).clamp(0, limitMin);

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

  /// Manual test: start a short break
  void startTestBreak([int minutes = 1]) => _startBreak(minutes);

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _breakTimer?.cancel();
    super.dispose();
  }
}
