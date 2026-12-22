import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../theme.dart';
import 'edit_profile_screen.dart';

/// Configurações — Conta / Preferências (estilo das capturas de referência).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: L.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded, size: 24),
                  ),
                  const Expanded(
                    child: Text('Configurações',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 30),
                children: [
                  _sectionHeader('Conta'),
                  _row(context, Icons.person_outline_rounded, 'Perfil', () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfileScreen(store: store)));
                  }),
                  _row(context, Icons.lock_outline_rounded, 'Conta', null),
                  _row(context, Icons.card_membership_outlined, 'Gerenciar assinatura', null, badge: 'PRO'),
                  _row(context, Icons.notifications_none_rounded, 'Notificações', null),
                  const SizedBox(height: 18),
                  _sectionHeader('Preferências'),
                  _row(context, Icons.fitness_center_outlined, 'Treinos', null),
                  _row(context, Icons.shield_outlined, 'Privacidade e social', null),
                  _row(context, Icons.square_foot_outlined, 'Unidades', null),
                  _row(context, Icons.flag_outlined, 'Idioma', null),
                  _row(context, Icons.dark_mode_outlined, 'Tema', null),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
        child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
      );

  Widget _row(BuildContext context, IconData icon, String label, VoidCallback? onTap, {String? badge}) {
    return InkWell(
      onTap: () {
        if (onTap != null) {
          onTap();
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('$label — em breve neste protótipo')));
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: L.line, width: 0.6))),
        child: Row(
          children: [
            Icon(icon, size: 21, color: L.ink),
            const SizedBox(width: 16),
            Expanded(
              child: Row(
                children: [
                  Text(label, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500)),
                  if (badge != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: L.surfaceHigh,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(badge, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: L.soft, letterSpacing: 0.5)),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 22, color: L.faint),
          ],
        ),
      ),
    );
  }
}