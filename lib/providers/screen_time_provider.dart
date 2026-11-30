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
  String _dataSource = '';
  Timer? _refreshTimer;
  Timer? _breakTimer;

  bool _notifiedOneThird = false;
  bool _notifiedTwoThird = false;
  bool _notifiedThirtyMin = false;
  bool _notifiedLimit = false;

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
    'com.clausus.clausus': 'Clausus',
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
    'com.android.providers',
    'com.google.android.apps.nexuslauncher',
    'com.android.phone',
    'com.android.server.telecom',
    'android',
  ];

  // Android UsageEvents.Event constants
  static const int _fg = 1; // MOVE_TO_FOREGROUND / ACTIVITY_RESUMED
  static const int _bg = 2; // MOVE_TO_BACKGROUND / ACTIVITY_PAUSED
  static const int _activityStopped = 23;

  Duration get todayUsage => _todayUsage;
  List<AppUsageInfo> get apps => _apps;
  bool get hasPermission => _hasPermission;
  bool get isLoading => _isLoading;
  bool get isInBreak => _isInBreak;
  DateTime? get breakEndsAt => _breakEndsAt;
  String? get error => _error;
  String get dataSource => _dataSource;

  Future<void> init() async {
    await checkPermission();
    await refresh();
    _refreshTimer = Timer.periodic(const Duration(seconds: 20), (_) => refresh());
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
      for (var i = 0; i < 10; i++) {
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

  /// Exact-ish foreground time from raw events (recommended for "today").
  Future<Map<String, int>> _usageFromEvents(
    DateTime start,
    DateTime end,
    Set<String> allowedPackages,
  ) async {
    final Map<String, int> msByPkg = {};
    // Slight slack past "now" so future-dated buckets on some phones still match
    final queryEnd = end.add(const Duration(hours: 12));

    List<EventUsageInfo> events;
    try {
      events = await UsageStats.queryEvents(start, queryEnd);
    } catch (e) {
      debugPrint('queryEvents failed: $e');
      return msByPkg;
    }

    // Sort by timestamp ascending
    final parsed = <({String pkg, int type, int ts})>[];
    for (final e in events) {
      final pkg = e.packageName;
      if (pkg == null || pkg.isEmpty) continue;
      if (_isIgnored(pkg)) continue;
      if (allowedPackages.isNotEmpty && !allowedPackages.contains(pkg)) continue;

      final type = e.eventTypeValue ?? int.tryParse(e.eventType ?? '');
      final ts = int.tryParse(e.timeStamp ?? '') ?? 0;
      if (type == null || ts <= 0) continue;
      // Drop events stamped far after "now" (clock skew noise)
      if (ts > end.millisecondsSinceEpoch + 5000) continue;
      if (ts < start.millisecondsSinceEpoch) continue;

      if (type == _fg || type == _bg || type == _activityStopped) {
        parsed.add((pkg: pkg, type: type, ts: ts));
      }
    }
    parsed.sort((a, b) => a.ts.compareTo(b.ts));

    final Map<String, int?> openSince = {};
    final endMs = end.millisecondsSinceEpoch;
    final startMs = start.millisecondsSinceEpoch;

    for (final e in parsed) {
      if (e.type == _fg) {
        // Close previous open session for this pkg if any (activity switch)
        final prev = openSince[e.pkg];
        if (prev != null) {
          final from = prev < startMs ? startMs : prev;
          final to = e.ts > endMs ? endMs : e.ts;
          if (to > from) {
            msByPkg[e.pkg] = (msByPkg[e.pkg] ?? 0) + (to - from);
          }
        }
        openSince[e.pkg] = e.ts;
      } else {
        // background / stopped
        final prev = openSince[e.pkg];
        if (prev != null) {
          final from = prev < startMs ? startMs : prev;
          final to = e.ts > endMs ? endMs : e.ts;
          if (to > from) {
            msByPkg[e.pkg] = (msByPkg[e.pkg] ?? 0) + (to - from);
          }
          openSince[e.pkg] = null;
        }
      }
    }

    // Still open at "end" → count until now
    openSince.forEach((pkg, since) {
      if (since == null) return;
      final from = since < startMs ? startMs : since;
      if (endMs > from) {
        msByPkg[pkg] = (msByPkg[pkg] ?? 0) + (endMs - from);
      }
    });

    return msByPkg;
  }

  /// Fallback: aggregated UsageStats (can overspill bucket boundaries).
  Future<Map<String, int>> _usageFromAggregate(
    DateTime start,
    DateTime end,
    Set<String> allowedPackages,
  ) async {
    final Map<String, int> msByPkg = {};
    try {
      final aggregated =
          await UsageStats.queryAndAggregateUsageStats(start, end);
      aggregated.forEach((pkg, info) {
        if (_isIgnored(pkg)) return;
        if (allowedPackages.isNotEmpty && !allowedPackages.contains(pkg)) {
          return;
        }
        final last = info.lastTimeUsedDate;
        if (last != null && last.isBefore(start)) return;

        final ms = info.totalTimeInForegroundMs ??
            int.tryParse(info.totalTimeInForeground ?? '0') ??
            0;
        if (ms > 0) msByPkg[pkg] = ms;
      });
    } catch (e) {
      debugPrint('aggregate failed: $e');
    }
    return msByPkg;
  }

  Future<void> refresh() async {
    await checkPermission();
    if (!_hasPermission) {
      _isLoading = false;
      _apps = [];
      _todayUsage = Duration.zero;
      _dataSource = '';
      _error = null;
      notifyListeners();
      return;
    }

    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final maxDayMs = now.difference(startOfDay).inMilliseconds;

      final installed = await _installedAppNames();
      final allowed = installed.keys.toSet();

      // Primary: event-based (accurate for "today")
      var msByPkg = await _usageFromEvents(startOfDay, now, allowed);
      var source = 'events';

      // If events are empty/sparse, merge aggregate as fallback
      final eventsTotal =
          msByPkg.values.fold<int>(0, (a, b) => a + b);
      if (eventsTotal < 30 * 1000) {
        final agg = await _usageFromAggregate(startOfDay, now, allowed);
        if (agg.isNotEmpty) {
          // Prefer aggregate when events clearly incomplete
          final aggTotal = agg.values.fold<int>(0, (a, b) => a + b);
          if (aggTotal > eventsTotal) {
            msByPkg = agg;
            source = 'aggregate';
          }
        }
      }

      // Cap each app and total to wall-clock since midnight
      msByPkg.updateAll((_, ms) => ms.clamp(0, maxDayMs));
      msByPkg.removeWhere((_, ms) => ms < 3000); // < 3s noise

      final sorted = msByPkg.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      _apps = sorted.map((e) {
        final pkg = e.key;
        final display =
            _knownNames[pkg] ?? installed[pkg] ?? _prettyName(pkg);
        return AppUsageInfo(
          packageName: pkg,
          appName: display,
          usage: Duration(milliseconds: e.value),
        );
      }).toList();

      var totalMs = msByPkg.values.fold<int>(0, (a, b) => a + b);
      totalMs = totalMs.clamp(0, maxDayMs);
      _todayUsage = Duration(milliseconds: totalMs);
      _dataSource = source;
      _error = null;
    } catch (e, st) {
      debugPrint('Usage refresh error: $e\n$st');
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
