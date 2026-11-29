import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/screen_time_provider.dart';
import '../../providers/settings_provider.dart';

class AppsScreen extends StatelessWidget {
  const AppsScreen({super.key});

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<ScreenTimeProvider>();
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Text(
                'Alkalmazások',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Text(
                'Jelöld meg a fontos appokat. Ezek a limit után is elérhetők maradnak (kivéve a Play Store).',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
            Expanded(
              child: st.apps.isEmpty
                  ? const Center(
                      child: Text(
                        'Még nincs használati adat.\nEngedélyezd a Usage Access-t.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                      itemCount: st.apps.length,
                      itemBuilder: (context, i) {
                        final app = st.apps[i];
                        final isImportant = settings.isImportant(app.packageName);
                        final isPlayStore = app.packageName.contains('vending') ||
                            app.packageName.contains('play.store');

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isImportant
                                  ? AppColors.primary.withValues(alpha: 0.4)
                                  : AppColors.border,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: AppColors.surfaceElevated,
                              child: Text(
                                app.appName.isNotEmpty
                                    ? app.appName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(
                              app.appName,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              _fmt(app.usage) +
                                  (isPlayStore ? ' · Play Store' : ''),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            trailing: Switch.adaptive(
                              value: isImportant,
                              activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
                              activeThumbColor: AppColors.primary,
                              onChanged: isPlayStore
                                  ? null
                                  : (v) => settings.toggleImportant(
                                        app.packageName,
                                        v,
                                      ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
