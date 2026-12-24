import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import 'settings_common.dart';

/// Tema do app: sistema, claro ou escuro.
class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key, required this.store});
  final AppStore store;

  Future<void> _pick(AppThemeMode mode) async {
    if (mode == store.settings.themeMode) return;
    final next = store.settings.copy()..themeMode = mode;
    await store.saveSettings(next);
  }

  String _label(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => tr('Seguir o sistema', 'Follow system', 'Seguir al sistema'),
        AppThemeMode.light => tr('Claro', 'Light', 'Claro'),
        AppThemeMode.dark => tr('Escuro', 'Dark', 'Oscuro'),
      };

  String _detail(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => tr(
            'Usa o tema claro ou escuro conforme a configuração do aparelho.',
            'Uses light or dark theme according to the device setting.',
            'Usa el tema claro u oscuro según la configuración del dispositivo.',
          ),
        AppThemeMode.light => tr(
            'Fundo claro com texto escuro, mantendo o contraste do Liftup.',
            'Light background with dark text, keeping Liftup contrast.',
            'Fondo claro con texto oscuro, manteniendo el contraste de Liftup.',
          ),
        AppThemeMode.dark => tr(
            'Tema padrão do Liftup: preto absoluto, superfícies grafite e tipografia branca.',
            'Liftup default theme: absolute black, graphite surfaces and white type.',
            'Tema predeterminado de Liftup: negro absoluto, superficies grafito y tipografía blanca.',
          ),
      };

  IconData _icon(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => Icons.brightness_auto_rounded,
        AppThemeMode.light => Icons.light_mode_rounded,
        AppThemeMode.dark => Icons.dark_mode_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final current = store.settings.themeMode;
        return SettingsScaffold(
          title: tr('Tema', 'Theme', 'Tema'),
          subtitle: tr(
            'Escolha a aparência da interface.',
            'Choose the look of the interface.',
            'Elige la apariencia de la interfaz.',
          ),
          children: [
            SettingsSection(tr('Aparência', 'Appearance', 'Apariencia'), top: 4),
            SettingsCard(
              children: [
                for (final mode in AppThemeMode.values)
                  SettingsChoice(
                    title: _label(mode),
                    subtitle: _detail(mode),
                    selected: current == mode,
                    onTap: () => _pick(mode),
                    leading: Icon(_icon(mode), size: 21, color: L.ink),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            SettingsInfoBox(
              text: tr(
                'A mudança de tema é aplicada na hora e fica salva neste dispositivo.',
                'Theme changes apply immediately and are saved on this device.',
                'El cambio de tema se aplica al instante y se guarda en este dispositivo.',
              ),
            ),
          ],
        );
      },
    );
  }
}
