import 'dart:convert';

import 'i18n.dart';

enum WeightUnit { kg, lb }

enum AppThemeMode { system, light, dark }

enum SubscriptionPlan { free, monthly, annual }

/// Preferências locais do app (conta, assinatura, notificações, treino,
/// privacidade, unidades, idioma e tema). Serializadas junto ao estado.
class AppSettings {
  // Conta: e-mail em cache local (a autenticação real fica no Supabase Auth).
  // `accountPasswordHash` é legado das versões com conta local e não é mais
  // usado para login.
  String accountEmail = '';
  String accountPasswordHash = '';

  // Assinatura simulada localmente (sem cobrança real).
  SubscriptionPlan plan = SubscriptionPlan.free;
  DateTime? proUntil;

  // Notificações / lembretes.
  bool notifyWorkoutReminder = false;
  bool notifyRestTimer = true;
  bool notifyWeeklySummary = false;
  int reminderHour = 18;
  int reminderMinute = 0;

  // Preferências de treino.
  int defaultRestSeconds = 90;
  int defaultSets = 3;
  bool autoStartRest = true;
  bool confirmDiscard = true;

  // Privacidade e social.
  bool privateProfile = false;
  bool showProfileHistory = true;
  bool showProfileStats = true;
  bool allowMentions = true;

  // Unidades.
  WeightUnit weightUnit = WeightUnit.kg;

  // Aparência.
  AppLanguage language = AppLanguage.pt;
  AppThemeMode themeMode = AppThemeMode.dark;

  bool get hasAccount => accountEmail.trim().isNotEmpty;

  bool get isPro =>
      plan != SubscriptionPlan.free && proUntil != null && proUntil!.isAfter(DateTime.now());

  bool get isProExpired => plan != SubscriptionPlan.free && !isPro;

  double displayWeight(num kg) =>
      weightUnit == WeightUnit.lb ? kg.toDouble() * 2.2046226218 : kg.toDouble();

  double kgFromDisplay(num value) =>
      weightUnit == WeightUnit.lb ? value.toDouble() / 2.2046226218 : value.toDouble();

  String get weightUnitLabel => weightUnit == WeightUnit.lb ? 'lb' : 'kg';

  AppSettings copy() => AppSettings.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'accountEmail': accountEmail,
        'accountPasswordHash': accountPasswordHash,
        'plan': plan.name,
        'proUntil': proUntil?.toIso8601String(),
        'notifyWorkoutReminder': notifyWorkoutReminder,
        'notifyRestTimer': notifyRestTimer,
        'notifyWeeklySummary': notifyWeeklySummary,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'defaultRestSeconds': defaultRestSeconds,
        'defaultSets': defaultSets,
        'autoStartRest': autoStartRest,
        'confirmDiscard': confirmDiscard,
        'privateProfile': privateProfile,
        'showProfileHistory': showProfileHistory,
        'showProfileStats': showProfileStats,
        'allowMentions': allowMentions,
        'weightUnit': weightUnit.name,
        'language': language.name,
        'themeMode': themeMode.name,
      };

  static AppSettings fromJson(Map<String, dynamic>? j) {
    final s = AppSettings();
    if (j == null) return s;
    s.accountEmail = j['accountEmail'] as String? ?? '';
    s.accountPasswordHash = j['accountPasswordHash'] as String? ?? '';
    s.plan = _parseEnum(SubscriptionPlan.values, j['plan'] as String?, SubscriptionPlan.free);
    s.proUntil = DateTime.tryParse(j['proUntil'] as String? ?? '');
    s.notifyWorkoutReminder = j['notifyWorkoutReminder'] as bool? ?? s.notifyWorkoutReminder;
    s.notifyRestTimer = j['notifyRestTimer'] as bool? ?? s.notifyRestTimer;
    s.notifyWeeklySummary = j['notifyWeeklySummary'] as bool? ?? s.notifyWeeklySummary;
    s.reminderHour = ((j['reminderHour'] as num?)?.toInt() ?? s.reminderHour).clamp(0, 23);
    s.reminderMinute = ((j['reminderMinute'] as num?)?.toInt() ?? s.reminderMinute).clamp(0, 59);
    s.defaultRestSeconds =
        ((j['defaultRestSeconds'] as num?)?.toInt() ?? s.defaultRestSeconds).clamp(0, 3600);
    s.defaultSets = ((j['defaultSets'] as num?)?.toInt() ?? s.defaultSets).clamp(1, 10);
    s.autoStartRest = j['autoStartRest'] as bool? ?? s.autoStartRest;
    s.confirmDiscard = j['confirmDiscard'] as bool? ?? s.confirmDiscard;
    s.privateProfile = j['privateProfile'] as bool? ?? s.privateProfile;
    s.showProfileHistory = j['showProfileHistory'] as bool? ?? s.showProfileHistory;
    s.showProfileStats = j['showProfileStats'] as bool? ?? s.showProfileStats;
    s.allowMentions = j['allowMentions'] as bool? ?? s.allowMentions;
    s.weightUnit = _parseEnum(WeightUnit.values, j['weightUnit'] as String?, WeightUnit.kg);
    s.language = _parseEnum(AppLanguage.values, j['language'] as String?, AppLanguage.pt);
    s.themeMode = _parseEnum(AppThemeMode.values, j['themeMode'] as String?, AppThemeMode.dark);
    return s;
  }
}

T _parseEnum<T extends Enum>(List<T> values, String? name, T fallback) {
  if (name == null) return fallback;
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

/// Hash local simples (FNV-1a) para não guardar a senha em texto puro no
/// armazenamento do dispositivo. Não substitui autenticação de servidor.
String hashLocalPassword(String value) {
  var hash = 2166136261;
  for (final byte in utf8.encode(value)) {
    hash ^= byte;
    hash = (hash * 16777619) & 0xFFFFFFFF;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

String formatDateBr(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String formatTimeHm(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
