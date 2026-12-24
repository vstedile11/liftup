import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../settings.dart';
import '../store.dart';
import '../widgets/pickers.dart';
import 'settings_common.dart';

/// Preferências de treino (descanso, séries, início automático e confirmação).
class WorkoutPrefsScreen extends StatelessWidget {
  const WorkoutPrefsScreen({super.key, required this.store});
  final AppStore store;

  Future<void> _apply(void Function(AppSettings) change) async {
    final next = store.settings.copy();
    change(next);
    await store.saveSettings(next);
  }

  String _restLabel(int s) {
    if (s <= 0) return tr('Desativado', 'Disabled', 'Desactivado');
    final m = s ~/ 60;
    final r = s % 60;
    if (m == 0) return '${r}s';
    if (r == 0) return '$m min';
    return '$m min ${r}s';
  }

  Future<void> _pickRest(BuildContext context) async {
    final current = store.settings.defaultRestSeconds;
    final values = <int>{0, 30, 45, 60, 90, 120, 150, 180, 240, 300};
    if (current >= 0) values.add(current);
    final options = (values.toList()..sort())
        .map((s) => (s, _restLabel(s), s == 0 ? tr('Sem descanso automático', 'No automatic rest', 'Sin descanso automático') : null))
        .toList();
    final picked = await showLiftChoiceSheet<int>(
      context,
      title: tr('Descanso padrão', 'Default rest', 'Descanso predeterminado'),
      subtitle: tr('Usado ao iniciar exercícios e novos treinos.', 'Used when starting exercises and new workouts.',
          'Se usa al iniciar ejercicios y nuevos entrenamientos.'),
      options: options,
      selected: current,
    );
    if (picked == null) return;
    await _apply((n) => n.defaultRestSeconds = picked);
  }

  Future<void> _pickSets(BuildContext context) async {
    final current = store.settings.defaultSets;
    final options = [for (var i = 1; i <= 10; i++) (i, tr('$i ${i == 1 ? 'série' : 'séries'}', '$i ${i == 1 ? 'set' : 'sets'}', '$i ${i == 1 ? 'serie' : 'series'}'), null)];
    final picked = await showLiftChoiceSheet<int>(
      context,
      title: tr('Séries padrão', 'Default sets', 'Series predeterminadas'),
      subtitle: tr('Quantidade inicial ao adicionar um exercício.', 'Starting amount when adding an exercise.',
          'Cantidad inicial al añadir un ejercicio.'),
      options: options,
      selected: current,
    );
    if (picked == null) return;
    await _apply((n) => n.defaultSets = picked);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = store.settings;
        return SettingsScaffold(
          title: tr('Treinos', 'Workouts', 'Entrenamientos'),
          subtitle: tr(
            'Ajustes usados durante os treinos e ao adicionar exercícios.',
            'Settings used during workouts and when adding exercises.',
            'Ajustes usados durante los entrenamientos y al añadir ejercicios.',
          ),
          children: [
            SettingsSection(tr('Padrões', 'Defaults', 'Valores predeterminados'), top: 4),
            SettingsCard(
              children: [
                SettingsNavRow(
                  icon: Icons.timer_outlined,
                  title: tr('Descanso padrão entre séries', 'Default rest between sets', 'Descanso predeterminado entre series'),
                  subtitle: _restLabel(s.defaultRestSeconds),
                  onTap: () => _pickRest(context),
                ),
                SettingsNavRow(
                  icon: Icons.format_list_numbered_rounded,
                  title: tr('Séries padrão por exercício', 'Default sets per exercise', 'Series predeterminadas por ejercicio'),
                  subtitle: tr('${s.defaultSets} ${s.defaultSets == 1 ? 'série' : 'séries'}',
                      '${s.defaultSets} ${s.defaultSets == 1 ? 'set' : 'sets'}',
                      '${s.defaultSets} ${s.defaultSets == 1 ? 'serie' : 'series'}'),
                  onTap: () => _pickSets(context),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SettingsSection(tr('Durante o treino', 'During workouts', 'Durante el entrenamiento'), top: 4),
            SettingsCard(
              children: [
                SettingsSwitchRow(
                  icon: Icons.hourglass_bottom_rounded,
                  title: tr('Iniciar descanso automaticamente', 'Start rest automatically', 'Iniciar descanso automáticamente'),
                  subtitle: tr(
                    'Ao concluir uma série, inicia o timer de descanso configurado no exercício.',
                    'When you complete a set, starts the rest timer set on the exercise.',
                    'Al completar una serie, inicia el temporizador de descanso del ejercicio.',
                  ),
                  value: s.autoStartRest,
                  onChanged: (v) => _apply((n) => n.autoStartRest = v),
                ),
                SettingsSwitchRow(
                  icon: Icons.delete_outline_rounded,
                  title: tr('Confirmar ao descartar treino', 'Confirm when discarding workout', 'Confirmar al descartar entrenamiento'),
                  subtitle: tr(
                    'Pede confirmação antes de apagar um treino em andamento.',
                    'Asks for confirmation before deleting an ongoing workout.',
                    'Pide confirmación antes de borrar un entrenamiento en curso.',
                  ),
                  value: s.confirmDiscard,
                  onChanged: (v) => _apply((n) => n.confirmDiscard = v),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SettingsInfoBox(
              text: tr(
                'O descanso padrão vale para novos exercícios e para os templates iniciados a partir de agora. Cada exercício pode ter seu próprio valor.',
                'The default rest applies to new exercises and to templates started from now on. Each exercise can still have its own value.',
                'El descanso predeterminado se aplica a nuevos ejercicios y a las plantillas iniciadas desde ahora. Cada ejercicio puede tener su propio valor.',
              ),
            ),
          ],
        );
      },
    );
  }
}
