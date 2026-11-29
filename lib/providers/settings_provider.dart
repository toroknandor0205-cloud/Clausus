import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  static const _keyLimitMinutes = 'daily_limit_minutes';
  static const _keyReminderText = 'custom_reminder_text';
  static const _keyImportantApps = 'important_apps';
  static const _keyBreakMinutes = 'break_minutes';

  int _dailyLimitMinutes = 180; // 3 hours default
  String _customReminder = 'Menj ki az udvarra!';
  List<String> _importantPackages = [
    'com.android.dialer',
    'com.android.contacts',
    'com.android.mms',
    'com.google.android.apps.messaging',
    'com.android.phone',
    'com.whatsapp',
    'com.android.settings',
  ];
  int _breakMinutes = 20;

  int get dailyLimitMinutes => _dailyLimitMinutes;
  Duration get dailyLimit => Duration(minutes: _dailyLimitMinutes);
  String get customReminder => _customReminder;
  List<String> get importantPackages => List.unmodifiable(_importantPackages);
  int get breakMinutes => _breakMinutes;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _dailyLimitMinutes = prefs.getInt(_keyLimitMinutes) ?? 180;
    _customReminder = prefs.getString(_keyReminderText) ?? 'Menj ki az udvarra!';
    _importantPackages = prefs.getStringList(_keyImportantApps) ?? _importantPackages;
    _breakMinutes = prefs.getInt(_keyBreakMinutes) ?? 20;
    notifyListeners();
  }

  Future<void> setDailyLimitMinutes(int minutes) async {
    _dailyLimitMinutes = minutes.clamp(30, 720);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLimitMinutes, _dailyLimitMinutes);
    notifyListeners();
  }

  Future<void> setCustomReminder(String text) async {
    _customReminder = text.trim().isEmpty ? 'Menj ki az udvarra!' : text.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyReminderText, _customReminder);
    notifyListeners();
  }

  Future<void> toggleImportant(String package, bool value) async {
    if (value) {
      if (!_importantPackages.contains(package)) {
        _importantPackages.add(package);
      }
    } else {
      _importantPackages.remove(package);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyImportantApps, _importantPackages);
    notifyListeners();
  }

  Future<void> setBreakMinutes(int minutes) async {
    _breakMinutes = minutes.clamp(5, 60);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyBreakMinutes, _breakMinutes);
    notifyListeners();
  }

  bool isImportant(String package) => _importantPackages.contains(package);
}
