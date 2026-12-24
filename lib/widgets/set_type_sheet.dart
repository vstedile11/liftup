import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../models.dart';
import '../theme.dart';

enum _SetAction { warmup, normal, failure, drop, remove }

/// Menu "Selecionar tipo de série" — aparece ao tocar na série.
class SetTypeSheet extends StatelessWidget {
  const SetTypeSheet({super.key, required this.current, required this.canRemove});
  final SetType current;
  final bool canRemove;

  @override
  Widget build(BuildContext context) {
    final items = <(_SetAction, String, String, String, Color)>[
      (_SetAction.warmup, 'W', SetType.warmup.label, SetType.warmup.hint, Color(SetType.warmup.hex)),
      (_SetAction.normal, '1', SetType.normal.label, SetType.normal.hint, L.ink),
      (_SetAction.failure, 'F', SetType.failure.label, SetType.failure.hint, const Color(0xFFFF6B5E)),
      (_SetAction.drop, 'D', SetType.drop.label, SetType.drop.hint, const Color(0xFF4D9BFF)),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).padding.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              tr('Selecionar tipo de série', 'Select set type', 'Seleccionar tipo de serie'),
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -0.2),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(color: L.surface, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                ...items.map((it) {
                  final (action, tag, label, hint, color) = it;
                  final active = _toType(action) == current;
                  return _row(
                    context: context,
                    leading: Text(tag,
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: color)),
                    label: label,
                    trailing: active ? const Icon(Icons.check_circle_rounded, size: 20) : null,
                    onTap: () => Navigator.pop(context, _toType(action)),
                    onHelp: active ? null : () => _help(context, label, hint),
                  );
                }),
                Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 12), color: L.line),
                _row(
                  context: context,
                  leading: const Text('✕', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFFFF6B5E))),
                  label: tr('Remover série', 'Remove set', 'Eliminar serie'),
                  enabled: canRemove,
                  onTap: canRemove ? () => Navigator.pop(context, 'remove') : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  SetType _toType(_SetAction a) => switch (a) {
        _SetAction.warmup => SetType.warmup,
        _SetAction.normal => SetType.normal,
        _SetAction.failure => SetType.failure,
        _SetAction.drop => SetType.drop,
        _SetAction.remove => SetType.normal,
      };

  Widget _row({
    required BuildContext context,
    required Widget leading,
    required String label,
    required VoidCallback? onTap,
    Widget? trailing,
    VoidCallback? onHelp,
    bool enabled = true,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            SizedBox(width: 30, child: leading),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: enabled ? L.ink : L.faint,
                ),
              ),
            ),
            if (trailing != null)
              onHelp != null ? GestureDetector(onTap: onHelp, child: trailing) : trailing
            else if (onHelp != null)
              IconButton(
                onPressed: onHelp,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.help_outline_rounded, size: 19, color: Colors.white.withValues(alpha: 0.30)),
              ),
          ],
        ),
      ),
    );
  }

  void _help(BuildContext context, String title, String body) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: L.surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(body, style: const TextStyle(fontSize: 14, color: L.soft, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Entendi', 'Got it', 'Entendido')),
          ),
        ],
      ),
    );
  }
}
