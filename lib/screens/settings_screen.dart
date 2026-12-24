import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import 'account_screen.dart';
import 'edit_profile_screen.dart';
import 'language_screen.dart';
import 'notifications_screen.dart';
import 'privacy_screen.dart';
import 'settings_common.dart';
import 'subscription_screen.dart';
import 'theme_screen.dart';
import 'units_screen.dart';
import 'workout_prefs_screen.dart';

/// Configurações — Conta e Preferências.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store});
  final AppStore store;

  void _open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Widget _badge(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: L.surfaceHigh,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: L.soft, letterSpacing: 0.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final settings = store.settings;
        return SettingsScaffold(
          title: tr('Configurações', 'Settings', 'Configuración'),
          children: [
            SettingsSection(tr('Conta', 'Account', 'Cuenta'), top: 4),
            SettingsCard(
              children: [
                SettingsNavRow(
                  icon: Icons.person_outline_rounded,
                  title: tr('Perfil', 'Profile', 'Perfil'),
                  onTap: () => _open(context, EditProfileScreen(store: store)),
                ),
                SettingsNavRow(
                  icon: Icons.lock_outline_rounded,
                  title: tr('Conta', 'Account', 'Cuenta'),
                  subtitle: store.signedIn
                      ? store.accountEmail
                      : tr('Entrar ou criar conta', 'Sign in or create account', 'Iniciar sesión o crear cuenta'),
                  onTap: () => _open(context, AccountScreen(store: store)),
                ),
                SettingsNavRow(
                  icon: Icons.card_membership_outlined,
                  title: tr('Gerenciar assinatura', 'Manage subscription', 'Gestionar suscripción'),
                  subtitle: settings.isPro
                      ? tr('PRO ativo', 'PRO active', 'PRO activo')
                      : (settings.isProExpired
                          ? tr('PRO expirado', 'PRO expired', 'PRO expirado')
                          : tr('Plano gratuito', 'Free plan', 'Plan gratuito')),
                  trailing: _badge('PRO'),
                  onTap: () => _open(context, SubscriptionScreen(store: store)),
                ),
                SettingsNavRow(
                  icon: Icons.notifications_none_rounded,
                  title: tr('Notificações', 'Notifications', 'Notificaciones'),
                  subtitle: settings.notifyWorkoutReminder || settings.notifyWeeklySummary || settings.notifyRestTimer
                      ? tr('Lembretes ativos', 'Reminders on', 'Recordatorios activos')
                      : tr('Todos desativados', 'All off', 'Todos desactivados'),
                  onTap: () => _open(context, NotificationsScreen(store: store)),
                ),
              ],
            ),
            SettingsSection(tr('Preferências', 'Preferences', 'Preferencias')),
            SettingsCard(
              children: [
                SettingsNavRow(
                  icon: Icons.fitness_center_outlined,
                  title: tr('Treinos', 'Workouts', 'Entrenamientos'),
                  subtitle: tr(
                    '${settings.defaultSets} ${settings.defaultSets == 1 ? 'série' : 'séries'} · descanso ${settings.defaultRestSeconds == 0 ? 'desativado' : '${settings.defaultRestSeconds}s'}',
                    '${settings.defaultSets} ${settings.defaultSets == 1 ? 'set' : 'sets'} · rest ${settings.defaultRestSeconds == 0 ? 'off' : '${settings.defaultRestSeconds}s'}',
                    '${settings.defaultSets} ${settings.defaultSets == 1 ? 'serie' : 'series'} · descanso ${settings.defaultRestSeconds == 0 ? 'desactivado' : '${settings.defaultRestSeconds}s'}',
                  ),
                  onTap: () => _open(context, WorkoutPrefsScreen(store: store)),
                ),
                SettingsNavRow(
                  icon: Icons.shield_outlined,
                  title: tr('Privacidade e social', 'Privacy & social', 'Privacidad y social'),
                  subtitle: settings.privateProfile
                      ? tr('Perfil privado', 'Private profile', 'Perfil privado')
                      : tr('Perfil visível', 'Visible profile', 'Perfil visible'),
                  onTap: () => _open(context, PrivacyScreen(store: store)),
                ),
                SettingsNavRow(
                  icon: Icons.square_foot_outlined,
                  title: tr('Unidades', 'Units', 'Unidades'),
                  subtitle: settings.weightUnitLabel.toUpperCase(),
                  onTap: () => _open(context, UnitsScreen(store: store)),
                ),
                SettingsNavRow(
                  icon: Icons.flag_outlined,
                  title: tr('Idioma', 'Language', 'Idioma'),
                  subtitle: languageName(settings.language),
                  onTap: () => _open(context, LanguageScreen(store: store)),
                ),
                SettingsNavRow(
                  icon: Icons.dark_mode_outlined,
                  title: tr('Tema', 'Theme', 'Tema'),
                  subtitle: switch (settings.themeMode) {
                    AppThemeMode.system => tr('Sistema', 'System', 'Sistema'),
                    AppThemeMode.light => tr('Claro', 'Light', 'Claro'),
                    AppThemeMode.dark => tr('Escuro', 'Dark', 'Oscuro'),
                  },
                  onTap: () => _open(context, ThemeScreen(store: store)),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
