import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:installed_apps/installed_apps.dart';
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

  /// Known friendly names (package → display name)
  static const Map<String, String> _knownNames = {
    'com.zhiliaoapp.musically': 'TikTok',
    'com.ss.android.ugc.trill': 'TikTok',
    'com.instagram.android': 'Instagram',
    'com.facebook.katana': 'Facebook',
    'com.facebook.orca': 'Messenger',
    'com.whatsapp': 'WhatsApp',
    'com.whatsapp.w4b': 'WhatsApp Business',
    'com.google.android.youtube': 'YouTube',
    'com.google.android.apps.youtube.music': 'YouTube Music',
    'com.snapchat.android': 'Snapchat',
    'com.twitter.android': 'X (Twitter)',
    'com.reddit.frontpage': 'Reddit',
    'com.discord': 'Discord',
    'com.spotify.music': 'Spotify',
    'com.netflix.mediaclient': 'Netflix',
    'com.android.chrome': 'Chrome',
    'com.android.vending': 'Play Store',
    'com.google.android.gm': 'Gmail',
    'com.google.android.apps.maps': 'Google Maps',
    'com.google.android.googlequicksearchbox': 'Google',
    'org.telegram.messenger': 'Telegram',
    'com.viber.voip': 'Viber',
    'com.linkedin.android': 'LinkedIn',
    'com.pinterest': 'Pinterest',
    'com.amazon.mShop.android.shopping': 'Amazon',
    'com.brave.browser': 'Brave',
    'org.mozilla.firefox': 'Firefox',
  };

  static const _ignoredPrefixes = [
    'com.android.systemui',
    'com.android.launcher',
    'com.google.android.apps.nexuslauncher',
    'com.sec.android.app.launcher',
    'com.miui.home',
    'com.huawei.android.launcher',
    'com.oppo.launcher',
    'com.android.settings',
    'com.google.android.packageinstaller',
    'com.google.android.permissioncontroller',
    'com.android.permissioncontroller',
    'com.google.android.inputmethod',
    'com.android.inputmethod',
    'com.samsung.android.app.cocktailbarservice',
    'com.samsung.android.honeyboard',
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

  /// Currently installed launchable packages + their display names
  Future<Map<String, String>> _installedAppNames() async {
    final Map<String, String> map = {};
    try {
      final list = await InstalledApps.getInstalledApps(
        excludeSystemApps: false,
        excludeNonLaunchableApps: true,
        withIcon: false,
      );
      for (final app in list) {
        final pkg = app.packageName;
        if (pkg == null || pkg.isEmpty) continue;
        final name = (app.name ?? '').trim();
        map[pkg] = name.isNotEmpty ? name : pkg;
      }
    } catch (e) {
      debugPrint('Installed apps query failed: $e');
    }
    return map;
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
      final startOfDay = DateTime(now.year, now.month, now.day);

      // 1) Only packages that are ACTUALLY installed right now
      final installed = await _installedAppNames();

      // 2) Usage stats for today
      Map<String, UsageInfo> aggregated = {};
      try {
        aggregated =
            await UsageStats.queryAndAggregateUsageStats(startOfDay, now);
      } catch (_) {
        aggregated = {};
      }

      final Map<String, Duration> usageMap = {};
      final Map<String, DateTime?> lastUsedMap = {};

      void consider(String pkg, UsageInfo info) {
        if (_isIgnored(pkg)) return;
        // Skip if not currently installed → kills Musical.ly ghosts etc.
        if (installed.isNotEmpty && !installed.containsKey(pkg)) return;

        final ms = info.totalTimeInForegroundMs ??
            int.tryParse(info.totalTimeInForeground ?? '0') ??
            0;
        if (ms <= 0) return;

        // Prefer entries that were used today
        final last = info.lastTimeUsedDate;
        if (last != null && last.isBefore(startOfDay)) {
          // Old residual stats without today's use — skip
          return;
        }

        usageMap[pkg] = Duration(milliseconds: ms);
        lastUsedMap[pkg] = last;
      }

      if (aggregated.isNotEmpty) {
        aggregated.forEach(consider);
      } else {
        final stats = await UsageStats.queryUsageStats(startOfDay, now);
        for (final s in stats) {
          final pkg = s.packageName;
          if (pkg == null) continue;
          consider(pkg, s);
        }
      }

      // Minimum threshold: ignore < 5 seconds noise
      usageMap.removeWhere((_, d) => d.inSeconds < 5);

      final sorted = usageMap.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      _apps = sorted.map((e) {
        final pkg = e.key;
        final display = _knownNames[pkg] ??
            installed[pkg] ??
            _prettyName(pkg);
        return AppUsageInfo(
          packageName: pkg,
          appName: display,
          usage: e.value,
        );
      }).toList();

      _todayUsage = usageMap.values.fold(Duration.zero, (a, b) => a + b);
      _error = null;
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

  void startTestBreak([int minutes = 1]) => _startBreak(minutes);

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _breakTimer?.cancel();
    super.dispose();
  }
}
