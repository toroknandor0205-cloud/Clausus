import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../providers/screen_time_provider.dart';
import '../../providers/settings_provider.dart';

class FocusScreen extends StatelessWidget {
  const FocusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<ScreenTimeProvider>();
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Fókusz',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Amikor eléred a küszöböket, a Clausus szünetet indít és blokkolja a nem fontos appokat az alkalmazáson belül.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 32),
              Expanded(
                child: Center(
                  child: st.isInBreak
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 140,
                              height: 140,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.warning.withValues(alpha: 0.15),
                                border: Border.all(
                                  color: AppColors.warning.withValues(alpha: 0.5),
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.self_improvement_rounded,
                                size: 64,
                                color: AppColors.warning,
                              ),
                            ),
                            const SizedBox(height: 28),
                            const Text(
                              'Szünet folyamatban',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              st.breakEndsAt != null
                                  ? 'Vége: ${DateFormat.Hm().format(st.breakEndsAt!)}'
                                  : '${settings.breakMinutes} perc',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Csinálj valami hasznosat!',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 32),
                            TextButton(
                              onPressed: () => st.forceEndBreak(),
                              child: const Text('Szünet befejezése'),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 140,
                              height: 140,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary.withValues(alpha: 0.12),
                                border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.4),
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 64,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 28),
                            const Text(
                              'Nincs aktív szünet',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Amikor eléred az 1/3, 2/3 vagy a 30 perces küszöböt,\nautomatikusan elindul a fókusz szünet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 28),
                            OutlinedButton.icon(
                              onPressed: () => st.startTestBreak(1),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Teszt szünet (1 perc)'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
