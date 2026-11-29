class AppUsageInfo {
  final String packageName;
  final String appName;
  final Duration usage;
  final bool isImportant;
  final bool isSystem;

  AppUsageInfo({
    required this.packageName,
    required this.appName,
    required this.usage,
    this.isImportant = false,
    this.isSystem = false,
  });

  AppUsageInfo copyWith({
    String? packageName,
    String? appName,
    Duration? usage,
    bool? isImportant,
    bool? isSystem,
  }) {
    return AppUsageInfo(
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      usage: usage ?? this.usage,
      isImportant: isImportant ?? this.isImportant,
      isSystem: isSystem ?? this.isSystem,
    );
  }
}
