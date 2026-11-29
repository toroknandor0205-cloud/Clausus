import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/screen_time_provider.dart';
import '../../providers/settings_provider.dart';
import 'dashboard_screen.dart';
import 'apps_screen.dart';
import 'stats_screen.dart';
import 'settings_screen.dart';
import 'focus_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  final _pages = const [
    DashboardScreen(),
    AppsScreen(),
    StatsScreen(),
    FocusScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final st = context.read<ScreenTimeProvider>();
      final settings = context.read<SettingsProvider>();
      st.evaluateThresholds(
        settings.dailyLimit,
        settings.customReminder,
        settings.breakMinutes,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<ScreenTimeProvider>();
    final settings = context.watch<SettingsProvider>();
    final locked = st.isInBreak || st.todayUsage > settings.dailyLimit;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: _pages,
          ),
          // Soft lock overlay when break / limit exceeded
          if (locked && _index != 3 && _index != 4)
            _LockOverlay(
              isBreak: st.isInBreak,
              endsAt: st.breakEndsAt,
              onOpenFocus: () => setState(() => _index = 3),
            ),
        ],
      ),
      bottomNavigationBar: _FloatingDock(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _LockOverlay extends StatelessWidget {
  final bool isBreak;
  final DateTime? endsAt;
  final VoidCallback onOpenFocus;

  const _LockOverlay({
    required this.isBreak,
    required this.endsAt,
    required this.onOpenFocus,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Material(
        color: Colors.black.withValues(alpha: 0.82),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 40, 28, 120),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isBreak ? Icons.self_improvement_rounded : Icons.timer_off_rounded,
                  size: 72,
                  color: isBreak ? AppColors.warning : AppColors.danger,
                ),
                const SizedBox(height: 20),
                Text(
                  isBreak ? 'Fókusz szünet' : 'Napi limit elérve',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isBreak
                      ? (endsAt != null
                          ? 'Visszajöhetsz: ${endsAt!.hour.toString().padLeft(2, '0')}:${endsAt!.minute.toString().padLeft(2, '0')}'
                          : '20 perces szünet')
                      : 'A fontos appok továbbra is elérhetők.\nA többi alkalmazás blokkolva van.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: onOpenFocus,
                  child: const Text('Focus képernyő'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _FloatingDock({
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: const Color(0xE6111824),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: List.generate(5, (i) {
              const icons = [
                Icons.home_rounded,
                Icons.apps_rounded,
                Icons.bar_chart_rounded,
                Icons.self_improvement_rounded,
                Icons.settings_rounded,
              ];
              const labels = ['Home', 'Apps', 'Stats', 'Focus', 'Settings'];
              final selected = currentIndex == i;
              return Expanded(
                child: _DockItem(
                  icon: icons[i],
                  label: labels[i],
                  selected: selected,
                  onTap: () => onTap(i),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DockItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      splashColor: AppColors.primary.withValues(alpha: 0.12),
      highlightColor: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 24,
            color: selected ? AppColors.primary : AppColors.textMuted,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: selected ? 14 : 0,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
