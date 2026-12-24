import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/pickers.dart';
import 'settings_common.dart';

/// Unidades de peso: quilogramas ou libras (conversão apenas na exibição).
class UnitsScreen extends StatelessWidget {
  const UnitsScreen({super.key, required this.store});
  final AppStore store;

  Future<void> _pick(BuildContext context) async {
    final current = store.settings.weightUnit;
    final picked = await showLiftChoiceSheet<WeightUnit>(
      context,
      title: tr('Unidades de peso', 'Weight units', 'Unidades de peso'),
      options: [
        (
          WeightUnit.kg,
          tr('Quilogramas (kg)', 'Kilograms (kg)', 'Kilogramos (kg)'),
          tr('Ex.: 20 kg, 100 kg', 'E.g.: 20 kg, 100 kg', 'Ej.: 20 kg, 100 kg'),
        ),
        (
          WeightUnit.lb,
          tr('Libras (lb)', 'Pounds (lb)', 'Libras (lb)'),
          tr('Ex.: 44,1 lb, 220,5 lb', 'E.g.: 44.1 lb, 220.5 lb', 'Ej.: 44,1 lb, 220,5 lb'),
        ),
      ],
      selected: current,
    );
    if (picked == null || picked == current) return;
    final next = store.settings.copy()..weightUnit = picked;
    await store.saveSettings(next);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = store.settings;
        return SettingsScaffold(
          title: tr('Unidades', 'Units', 'Unidades'),
          subtitle: tr(
            'Escolha como cargas e volumes são exibidos em todo o app.',
            'Choose how loads and volume are displayed across the app.',
            'Elige cómo se muestran las cargas y el volumen en toda la app.',
          ),
          children: [
            SettingsSection(tr('Peso', 'Weight', 'Peso'), top: 4),
            SettingsCard(
              children: [
                SettingsChoice(
                  title: tr('Quilogramas (kg)', 'Kilograms (kg)', 'Kilogramos (kg)'),
                  subtitle: tr('Padrão do Liftup', 'Liftup default', 'Predeterminado de Liftup'),
                  selected: s.weightUnit == WeightUnit.kg,
                  onTap: () => _pick(context),
                  leading: const Icon(Icons.fitness_center_rounded, size: 21, color: L.ink),
                ),
                SettingsChoice(
                  title: tr('Libras (lb)', 'Pounds (lb)', 'Libras (lb)'),
                  subtitle: tr('Converte automaticamente os valores', 'Automatically converts values', 'Convierte automáticamente los valores'),
                  selected: s.weightUnit == WeightUnit.lb,
                  onTap: () => _pick(context),
                  leading: const Icon(Icons.monitor_weight_outlined, size: 21, color: L.ink),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: L.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: L.line.withValues(alpha: 0.7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Prévia', 'Preview', 'Vista previa'),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: L.faint),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${store.weightText(20)} · ${store.weightText(100)} · ${store.weightText(200)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SettingsInfoBox(
              text: tr(
                'As cargas continuam salvas em quilogramas; a conversão acontece apenas na exibição e na digitação dentro do treino.',
                'Loads are still saved in kilograms; conversion only happens when displaying and typing during a workout.',
                'Las cargas siguen guardadas en kilogramos; la conversión solo ocurre al mostrar y al escribir durante el entrenamiento.',
              ),
            ),
          ],
        );
      },
    );
  }
}
