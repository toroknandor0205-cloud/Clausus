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
    // Evaluate thresholds after first frame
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
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: _pages,
      ),
      bottomNavigationBar: _FloatingDock(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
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
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: AppColors.dockBg,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border.withOpacity(0.6)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.45),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _DockItem(
                icon: Icons.home_rounded,
                label: 'Home',
                selected: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              _DockItem(
                icon: Icons.apps_rounded,
                label: 'Apps',
                selected: currentIndex == 1,
                onTap: () => onTap(1),
              ),
              _DockItem(
                icon: Icons.bar_chart_rounded,
                label: 'Stats',
                selected: currentIndex == 2,
                onTap: () => onTap(2),
              ),
              _DockItem(
                icon: Icons.self_improvement_rounded,
                label: 'Focus',
                selected: currentIndex == 3,
                onTap: () => onTap(3),
              ),
              _DockItem(
                icon: Icons.settings_rounded,
                label: 'Settings',
                selected: currentIndex == 4,
                onTap: () => onTap(4),
              ),
            ],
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
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withOpacity(0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 24,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
