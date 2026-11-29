import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/settings_provider.dart';
import '../../providers/screen_time_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _reminderCtrl;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _reminderCtrl = TextEditingController(text: settings.customReminder);
  }

  @override
  void dispose() {
    _reminderCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final st = context.watch<ScreenTimeProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 120),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Beállítások',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 28),
              _SectionTitle('Napi képernyőidő limit'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Limit'),
                        Text(
                          '${settings.dailyLimitMinutes ~/ 60} óra ${settings.dailyLimitMinutes % 60} perc',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: settings.dailyLimitMinutes.toDouble(),
                      min: 30,
                      max: 720,
                      divisions: 23,
                      activeColor: AppColors.primary,
                      onChanged: (v) =>
                          settings.setDailyLimitMinutes(v.round()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              _SectionTitle('Szünet hossza (küszöbök után)'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Szünet'),
                        Text(
                          '${settings.breakMinutes} perc',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: settings.breakMinutes.toDouble(),
                      min: 5,
                      max: 60,
                      divisions: 11,
                      activeColor: AppColors.warning,
                      onChanged: (v) => settings.setBreakMinutes(v.round()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              _SectionTitle('Limit utáni emlékeztető'),
              const SizedBox(height: 12),
              TextField(
                controller: _reminderCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Pl. Menj ki az udvarra!',
                ),
                onChanged: (v) => settings.setCustomReminder(v),
              ),
              const SizedBox(height: 28),
              _SectionTitle('Engedélyek'),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: ListTile(
                  leading: Icon(
                    st.hasPermission
                        ? Icons.check_circle
                        : Icons.warning_amber_rounded,
                    color: st.hasPermission
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                  title: const Text('Usage Access'),
                  subtitle: Text(
                    st.hasPermission
                        ? 'Engedélyezve'
                        : 'Szükséges a használat méréséhez',
                  ),
                  trailing: st.hasPermission
                      ? null
                      : TextButton(
                          onPressed: () => st.requestPermission(),
                          child: const Text('Engedélyez'),
                        ),
                ),
              ),
              const SizedBox(height: 40),
              Center(
                child: Text(
                  'Clausus v1.0.0',
                  style: TextStyle(
                    color: AppColors.textMuted.withOpacity(0.6),
                    fontSize: 12,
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

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }
}
