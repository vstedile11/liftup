/// Idioma ativo da interface. Mantido em sincronia com [AppSettings.language].
enum AppLanguage { pt, en, es }

AppLanguage currentLanguage = AppLanguage.pt;

/// Tradução leve da interface: português é o idioma padrão; inglês e espanhol
/// usam os textos fornecidos (com fallback para inglês/pt quando ausentes).
String tr(String pt, String en, [String? es]) {
  switch (currentLanguage) {
    case AppLanguage.pt:
      return pt;
    case AppLanguage.en:
      return en;
    case AppLanguage.es:
      return es ?? en;
  }
}

String languageName(AppLanguage lang) => switch (lang) {
      AppLanguage.pt => 'Português (Brasil)',
      AppLanguage.en => 'English (US)',
      AppLanguage.es => 'Español',
    };

String languageShort(AppLanguage lang) => switch (lang) {
      AppLanguage.pt => 'pt-BR',
      AppLanguage.en => 'en-US',
      AppLanguage.es => 'es-ES',
    };
