import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../settings.dart';
import '../store.dart';
import 'settings_common.dart';

/// Privacidade e visibilidade do perfil no dispositivo.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key, required this.store});
  final AppStore store;

  Future<void> _apply(void Function(AppSettings) change) async {
    final next = store.settings.copy();
    change(next);
    await store.saveSettings(next);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = store.settings;
        return SettingsScaffold(
          title: tr('Privacidade e social', 'Privacy & social', 'Privacidad y social'),
          subtitle: tr(
            'Controle o que aparece no seu perfil e como outras pessoas podem interagir.',
            'Control what appears on your profile and how others can interact.',
            'Controla lo que aparece en tu perfil y cómo pueden interactuar otras personas.',
          ),
          children: [
            SettingsSection(tr('Perfil', 'Profile', 'Perfil'), top: 4),
            SettingsCard(
              children: [
                SettingsSwitchRow(
                  icon: Icons.lock_outline_rounded,
                  title: tr('Perfil privado', 'Private profile', 'Perfil privado'),
                  subtitle: tr(
                    'Exibe um selo de perfil privado e oculta seus dados públicos na tela de perfil.',
                    'Shows a private profile badge and hides your public details on the profile screen.',
                    'Muestra una insignia de perfil privado y oculta tus datos públicos en la pantalla de perfil.',
                  ),
                  value: s.privateProfile,
                  onChanged: (v) => _apply((n) => n.privateProfile = v),
                ),
                SettingsSwitchRow(
                  icon: Icons.bar_chart_rounded,
                  title: tr('Mostrar estatísticas no perfil', 'Show statistics on profile', 'Mostrar estadísticas en el perfil'),
                  subtitle: tr(
                    'Exibe o gráfico de evolução, o total de horas e o painel de estatísticas.',
                    'Shows the progress chart, total hours and the statistics panel.',
                    'Muestra el gráfico de evolución, el total de horas y el panel de estadísticas.',
                  ),
                  value: s.showProfileStats,
                  onChanged: (v) => _apply((n) => n.showProfileStats = v),
                ),
                SettingsSwitchRow(
                  icon: Icons.history_rounded,
                  title: tr('Mostrar histórico no perfil', 'Show history on profile', 'Mostrar historial en el perfil'),
                  subtitle: tr(
                    'Exibe os treinos recentes na sua tela de perfil.',
                    'Shows recent workouts on your profile screen.',
                    'Muestra los entrenamientos recientes en tu pantalla de perfil.',
                  ),
                  value: s.showProfileHistory,
                  onChanged: (v) => _apply((n) => n.showProfileHistory = v),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SettingsSection(tr('Social', 'Social', 'Social'), top: 4),
            SettingsCard(
              children: [
                SettingsSwitchRow(
                  icon: Icons.alternate_email_rounded,
                  title: tr('Permitir menções', 'Allow mentions', 'Permitir menciones'),
                  subtitle: tr(
                    'Permite que outros atletas mencionem você com @ nas interações.',
                    'Lets other athletes mention you with @ in interactions.',
                    'Permite que otros atletas te mencionen con @ en las interacciones.',
                  ),
                  value: s.allowMentions,
                  onChanged: (v) => _apply((n) => n.allowMentions = v),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SettingsInfoBox(
              text: tr(
                'Tudo fica salvo somente neste dispositivo. O Liftup não envia seus dados para servidores.',
                'Everything is stored only on this device. Liftup does not send your data to servers.',
                'Todo se guarda solo en este dispositivo. Liftup no envía tus datos a servidores.',
              ),
            ),
          ],
        );
      },
    );
  }
}
