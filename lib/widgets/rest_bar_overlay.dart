import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../store.dart';
import '../theme.dart';

/// Barra de descanso flutuante (estilo Hevy): linha de progresso azul no topo,
/// −15 · 00:44 · +15 · botão azul "Pular". Aparece durante o descanso na
/// tela de treino, ancorada acima da tab bar.
class RestBarOverlay extends StatelessWidget {
  const RestBarOverlay({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final rest = store.restRemaining;
    if (rest <= 0) return const SizedBox.shrink();
    final progress = store.restTotal == 0 ? 0.0 : (rest / store.restTotal).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF131316),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: L.line.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Linha de progresso azul no topo.
          LinearProgressIndicator(
            value: progress,
            minHeight: 3,
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            valueColor: const AlwaysStoppedAnimation(L.blue),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            child: Row(
              children: [
                _barBtn('−15', () => store.adjustRest(-15)),
                const SizedBox(width: 6),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _label(rest),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          fontFeatures: [FontFeature.tabularFigures()]),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _barBtn('+15', () => store.adjustRest(15)),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: store.skipRest,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(color: L.blue, borderRadius: BorderRadius.circular(13)),
                    child: Text(
                      tr('Pular', 'Skip', 'Saltar'),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _label(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  Widget _barBtn(String label, VoidCallback onTap) {
    return Material(
      color: L.surfaceHigh,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Text(label, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: L.ink)),
        ),
      ),
    );
  }
}