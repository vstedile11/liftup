import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../settings.dart';
import '../store.dart';
import '../widgets/pickers.dart';
import 'settings_common.dart';

/// Notificações e lembretes locais do Liftup.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.store});
  final AppStore store;

  Future<void> _apply(void Function(AppSettings) change) async {
    final next = store.settings.copy();
    change(next);
    await store.saveSettings(next);
  }

  Future<void> _pickTime(BuildContext context) async {
    final s = store.settings;
    final result = await showLiftTimePicker(
      context,
      hour: s.reminderHour,
      minute: s.reminderMinute,
      title: tr('Horário do lembrete', 'Reminder time', 'Hora del recordatorio'),
    );
    if (result == null) return;
    await _apply((n) {
      n.reminderHour = result.$1;
      n.reminderMinute = result.$2;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = store.settings;
        return SettingsScaffold(
          title: tr('Notificações', 'Notifications', 'Notificaciones'),
          subtitle: tr(
            'Escolha quais avisos o Liftup mostra enquanto o app está aberto.',
            'Choose which alerts Liftup shows while the app is open.',
            'Elige qué avisos muestra Liftup mientras la app está abierta.',
          ),
          children: [
            SettingsSection(tr('Lembretes', 'Reminders', 'Recordatorios'), top: 4),
            SettingsCard(
              children: [
                SettingsSwitchRow(
                  icon: Icons.fitness_center_rounded,
                  title: tr('Lembrete de treino', 'Workout reminder', 'Recordatorio de entrenamiento'),
                  subtitle: tr(
                    'Avisa no horário escolhido quando não há treino ativo.',
                    'Alerts at the chosen time when there is no active workout.',
                    'Avisa a la hora elegida cuando no hay entrenamiento activo.',
                  ),
                  value: s.notifyWorkoutReminder,
                  onChanged: (v) => _apply((n) => n.notifyWorkoutReminder = v),
                ),
                SettingsNavRow(
                  icon: Icons.schedule_rounded,
                  title: tr('Horário do lembrete', 'Reminder time', 'Hora del recordatorio'),
                  subtitle: formatTimeHm(s.reminderHour, s.reminderMinute),
                  onTap: () => _pickTime(context),
                ),
                SettingsSwitchRow(
                  icon: Icons.timer_outlined,
                  title: tr('Aviso de descanso', 'Rest timer alert', 'Aviso de descanso'),
                  subtitle: tr(
                    'Mostra um aviso quando o descanso chega ao fim.',
                    'Shows an alert when the rest timer reaches zero.',
                    'Muestra un aviso cuando el descanso llega a cero.',
                  ),
                  value: s.notifyRestTimer,
                  onChanged: (v) => _apply((n) => n.notifyRestTimer = v),
                ),
                SettingsSwitchRow(
                  icon: Icons.calendar_view_week_rounded,
                  title: tr('Resumo semanal', 'Weekly summary', 'Resumen semanal'),
                  subtitle: tr(
                    'Às segundas-feiras, no horário do lembrete, mostra o total da semana.',
                    'On Mondays at the reminder time, shows your weekly total.',
                    'Los lunes a la hora del recordatorio, muestra el total de la semana.',
                  ),
                  value: s.notifyWeeklySummary,
                  onChanged: (v) => _apply((n) => n.notifyWeeklySummary = v),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SettingsInfoBox(
              text: tr(
                'Os avisos são exibidos dentro do app enquanto ele está aberto, sem depender de serviços externos de notificação.',
                'Alerts are shown inside the app while it is open, without relying on external notification services.',
                'Los avisos se muestran dentro de la app mientras está abierta, sin depender de servicios externos de notificación.',
              ),
            ),
          ],
        );
      },
    );
  }
}
