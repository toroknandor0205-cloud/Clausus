import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../providers/screen_time_provider.dart';
import '../../providers/settings_provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  String _safeDate() {
    try {
      return DateFormat('EEEE, d MMMM', 'hu').format(DateTime.now());
    } catch (_) {
      return DateFormat('EEEE, d MMMM').format(DateTime.now());
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<ScreenTimeProvider>();
    final settings = context.watch<SettingsProvider>();

    final used = st.todayUsage;
    final limit = settings.dailyLimit;
    final percent = limit.inMinutes > 0
        ? (used.inMinutes / limit.inMinutes).clamp(0.0, 1.0)
        : 0.0;
    final remaining = limit - used;
    final isOver = used > limit;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      st.evaluateThresholds(
        settings.dailyLimit,
        settings.customReminder,
        settings.breakMinutes,
      );
    });

    // Use local helper to avoid widget name typos
    Widget box(Widget child) => SliverToBoxAdapter(child: child);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            box(
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Clausus',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _safeDate(),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (!st.hasPermission)
                      TextButton.icon(
                        onPressed: () => st.requestPermission(),
                        icon: const Icon(Icons.lock_open_rounded, size: 18),
                        label: const Text('Engedély'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.warning,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            box(
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      CircularPercentIndicator(
                        radius: 110,
                        lineWidth: 14,
                        percent: percent,
                        animation: true,
                        animationDuration: 900,
                        circularStrokeCap: CircularStrokeCap.round,
                        backgroundColor: AppColors.surfaceElevated,
                        progressColor: isOver
                            ? AppColors.danger
                            : percent > 0.75
                                ? AppColors.warning
                                : AppColors.primary,
                        center: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _fmt(used),
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isOver ? 'Túllépve' : 'ma felhasználva',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _StatChip(
                            label: 'Limit',
                            value: _fmt(limit),
                            color: AppColors.accent,
                          ),
                          _StatChip(
                            label: isOver ? 'Túllépés' : 'Hátralévő',
                            value: isOver
                                ? _fmt(used - limit)
                                : _fmt(remaining.isNegative ? Duration.zero : remaining),
                            color: isOver ? AppColors.danger : AppColors.success,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (st.isInBreak)
              box(
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.self_improvement, color: AppColors.warning),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Fókusz szünet aktív',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.warning,
                                ),
                              ),
                              Text(
                                st.breakEndsAt != null
                                    ? 'Vége: ${DateFormat.Hm().format(st.breakEndsAt!)}'
                                    : '20 perc',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            box(
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
                child: Row(
                  children: [
                    const Text(
                      'Mai aktivitás',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${st.apps.length} app',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final app = st.apps[i];
                    final maxUsage = st.apps.isNotEmpty
                        ? st.apps.first.usage.inMinutes.toDouble()
                        : 1.0;
                    final ratio = (app.usage.inMinutes / maxUsage).clamp(0.0, 1.0);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                app.appName.isNotEmpty
                                    ? app.appName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  app.appName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 5,
                                    backgroundColor: AppColors.surfaceElevated,
                                    valueColor: AlwaysStoppedAnimation(
                                      AppColors.primary.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _fmt(app.usage),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  childCount: st.apps.length.clamp(0, 8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
