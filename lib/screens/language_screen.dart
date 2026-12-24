import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../store.dart';
import '../theme.dart';
import 'settings_common.dart';

/// Idiomas da interface (português, inglês e espanhol).
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key, required this.store});
  final AppStore store;

  Future<void> _pick(AppLanguage lang) async {
    if (lang == store.settings.language) return;
    final next = store.settings.copy()..language = lang;
    await store.saveSettings(next);
  }

  String _nativeTitle(AppLanguage lang) => switch (lang) {
        AppLanguage.pt => 'Português (Brasil)',
        AppLanguage.en => 'English (US)',
        AppLanguage.es => 'Español',
      };

  String _nativeSubtitle(AppLanguage lang) => switch (lang) {
        AppLanguage.pt => 'Idioma padrão do Liftup',
        AppLanguage.en => 'Interface and labels in English',
        AppLanguage.es => 'Interfaz y etiquetas en español',
      };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final current = store.settings.language;
        return SettingsScaffold(
          title: tr('Idioma', 'Language', 'Idioma'),
          subtitle: tr(
            'A alteração é aplicada imediatamente em todo o app.',
            'The change is applied immediately across the app.',
            'El cambio se aplica inmediatamente en toda la app.',
          ),
          children: [
            SettingsSection(tr('Idioma da interface', 'Interface language', 'Idioma de la interfaz'), top: 4),
            SettingsCard(
              children: [
                for (final lang in AppLanguage.values)
                  SettingsChoice(
                    title: _nativeTitle(lang),
                    subtitle: _nativeSubtitle(lang),
                    selected: current == lang,
                    onTap: () => _pick(lang),
                    leading: Icon(
                      lang == AppLanguage.pt
                          ? Icons.language_rounded
                          : (lang == AppLanguage.en ? Icons.translate_rounded : Icons.public_rounded),
                      size: 21,
                      color: L.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            SettingsInfoBox(
              text: tr(
                'Textos, datas, unidades e mensagens do app usam o idioma selecionado.',
                'App labels, dates, units and messages use the selected language.',
                'Los textos, fechas, unidades y mensajes de la app usan el idioma seleccionado.',
              ),
            ),
          ],
        );
      },
    );
  }
}
