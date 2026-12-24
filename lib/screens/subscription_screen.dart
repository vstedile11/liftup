import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import 'settings_common.dart';

/// Assinatura PRO local: ativa/renova/cancela sem cobrança real.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _busy = false;

  Future<void> _activate(SubscriptionPlan plan, int days) async {
    if (_busy) return;
    setState(() => _busy = true);
    final s = widget.store.settings;
    final base = s.isPro && s.proUntil != null ? s.proUntil! : DateTime.now();
    final until = base.add(Duration(days: days));
    final next = s.copy()
      ..plan = plan
      ..proUntil = until;
    await widget.store.saveSettings(next);
    if (!mounted) return;
    setState(() => _busy = false);
    _toast(tr('PRO ativado até ${formatDateBr(until)}.', 'PRO activated until ${formatDateBr(until)}.', 'PRO activado hasta ${formatDateBr(until)}.'));
  }

  Future<void> _cancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(tr('Cancelar PRO?', 'Cancel PRO?', '¿Cancelar PRO?'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(
          tr('O plano volta para o gratuito imediatamente neste dispositivo.',
              'The plan returns to free immediately on this device.',
              'El plan vuelve a gratuito inmediatamente en este dispositivo.'),
          style: const TextStyle(color: L.soft, height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Manter PRO', 'Keep PRO', 'Mantener PRO'), style: const TextStyle(color: L.soft))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Cancelar assinatura', 'Cancel subscription', 'Cancelar suscripción'),
                style: const TextStyle(color: L.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final next = widget.store.settings.copy()
      ..plan = SubscriptionPlan.free
      ..proUntil = null;
    await widget.store.saveSettings(next);
    if (!mounted) return;
    _toast(tr('Assinatura PRO cancelada.', 'PRO subscription cancelled.', 'Suscripción PRO cancelada.'));
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _planLabel(SubscriptionPlan plan) => switch (plan) {
        SubscriptionPlan.free => tr('Gratuito', 'Free', 'Gratis'),
        SubscriptionPlan.monthly => tr('PRO mensal', 'PRO monthly', 'PRO mensual'),
        SubscriptionPlan.annual => tr('PRO anual', 'PRO annual', 'PRO anual'),
      };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final s = widget.store.settings;
        final active = s.isPro;
        final expired = s.isProExpired;
        return SettingsScaffold(
          title: tr('Gerenciar assinatura', 'Manage subscription', 'Gestionar suscripción'),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: active
                      ? [const Color(0xFF1D4E89), const Color(0xFF12233D)]
                      : [L.surfaceHigh, L.surface],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: active ? L.blue : Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          active ? 'PRO' : tr('GRÁTIS', 'FREE', 'GRATIS'),
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.8),
                        ),
                      ),
                      const Spacer(),
                      Icon(active ? Icons.workspace_premium_rounded : Icons.lock_outline_rounded,
                          color: active ? Colors.white : L.soft, size: 22),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _planLabel(s.plan),
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    active && s.proUntil != null
                        ? tr('Ativo até ${formatDateBr(s.proUntil!)}', 'Active until ${formatDateBr(s.proUntil!)}', 'Activo hasta ${formatDateBr(s.proUntil!)}')
                        : expired && s.proUntil != null
                            ? tr('Expirou em ${formatDateBr(s.proUntil!)}', 'Expired on ${formatDateBr(s.proUntil!)}', 'Expiró el ${formatDateBr(s.proUntil!)}')
                            : tr('Você está usando os recursos gratuitos.', 'You are using the free features.', 'Estás usando las funciones gratuitas.'),
                    style: const TextStyle(fontSize: 14, color: L.soft),
                  ),
                ],
              ),
            ),
            SettingsSection(tr('Benefícios PRO', 'PRO benefits', 'Beneficios PRO'), top: 24),
            SettingsCard(
              children: [
                _benefit(tr('Histórico completo de treinos', 'Full workout history', 'Historial completo de entrenamientos')),
                _benefit(tr('Gráficos e estatísticas avançadas', 'Advanced charts and stats', 'Gráficos y estadísticas avanzadas')),
                _benefit(tr('Recordes por exercício', 'Personal records per exercise', 'Récords por ejercicio')),
                _benefit(tr('Backup local ilimitado', 'Unlimited local backup', 'Copia local ilimitada')),
              ],
            ),
            const SizedBox(height: 22),
            SettingsActionButton(
              label: active
                  ? tr('Renovar plano mensal (+30 dias)', 'Renew monthly plan (+30 days)', 'Renovar plan mensual (+30 días)')
                  : tr('Ativar PRO mensal (+30 dias)', 'Activate monthly PRO (+30 days)', 'Activar PRO mensual (+30 días)'),
              icon: Icons.calendar_month_rounded,
              onPressed: _busy ? null : () => _activate(SubscriptionPlan.monthly, 30),
            ),
            const SizedBox(height: 10),
            SettingsActionButton(
              label: active
                  ? tr('Renovar plano anual (+365 dias)', 'Renew annual plan (+365 days)', 'Renovar plan anual (+365 días)')
                  : tr('Ativar PRO anual (+365 dias)', 'Activate annual PRO (+365 days)', 'Activar PRO anual (+365 días)'),
              icon: Icons.workspace_premium_rounded,
              filled: false,
              onPressed: _busy ? null : () => _activate(SubscriptionPlan.annual, 365),
            ),
            if (s.plan != SubscriptionPlan.free) ...[
              const SizedBox(height: 10),
              SettingsActionButton(
                label: tr('Cancelar assinatura', 'Cancel subscription', 'Cancelar suscripción'),
                icon: Icons.cancel_outlined,
                filled: false,
                danger: true,
                onPressed: _busy ? null : _cancel,
              ),
            ],
            const SizedBox(height: 18),
            SettingsInfoBox(
              text: tr(
                'Neste protótipo a assinatura é simulada e salva apenas neste dispositivo — nenhuma cobrança é realizada.',
                'In this prototype the subscription is simulated and saved only on this device — no charge is made.',
                'En este prototipo la suscripción es simulada y se guarda solo en este dispositivo — no se realiza ningún cargo.',
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _benefit(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded, size: 19, color: L.positive),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500))),
          ],
        ),
      );
}
