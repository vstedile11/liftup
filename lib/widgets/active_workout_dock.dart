import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';

/// Pílula flutuante acima da tab bar mostrando o treino em andamento.
/// Toque abre o treino; a lixeira pede confirmação e descarta.
/// Com descanso ativo vira o modo "Descanso" (ponto azul + contador).
class ActiveWorkoutDock extends StatefulWidget {
  const ActiveWorkoutDock({super.key, required this.store, required this.onOpen, this.visible = true});
  final AppStore store;
  final VoidCallback onOpen;

  /// Falso na aba de treino (a pílula some e o conteúdo aparece atrás).
  final bool visible;

  @override
  State<ActiveWorkoutDock> createState() => _ActiveWorkoutDockState();
}

class _ActiveWorkoutDockState extends State<ActiveWorkoutDock> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final store = widget.store;
      if (store.active != null && (widget.visible || store.restEndsAt != null)) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final workout = store.active;
    final visible = workout != null && widget.visible;
    final start = store.activeStart;
    final rest = store.restRemaining;
    final resting = rest > 0;

    // Nome do exercício que está em foco (primeiro sem séries concluídas,
    // ou o último se todos já foram feitos).
    String exercise = '';
    if (workout != null && workout.exercises.isNotEmpty) {
      final pending = workout.exercises.where((e) => e.doneSets < e.sets.length);
      final pick = pending.isNotEmpty ? pending.first : workout.exercises.last;
      exercise = pick.name;
      if (pick.muscle.isNotEmpty) exercise = '${pick.name} · ${muscleName(pick.muscle)}';
    }

    final seconds = start == null ? 0 : DateTime.now().difference(start).inSeconds;

    return AnimatedSlide(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      offset: visible ? Offset.zero : const Offset(0, 1.4),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: visible ? 1 : 0,
        child: IgnorePointer(
          ignoring: !visible,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Material(
              color: L.surfaceHigh,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onOpen();
                },
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                  ),
                  child: Row(
                    children: [
                      // expandir
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(23),
                        ),
                        child: const Icon(Icons.keyboard_arrow_up_rounded, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: resting ? L.blue : L.positive,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    resting
                                        ? tr('Descanso ${mmss(rest)}', 'Rest ${mmss(rest)}', 'Descanso ${mmss(rest)}')
                                        : tr('Treino ${mmss(seconds)}', 'Workout ${mmss(seconds)}', 'Entreno ${mmss(seconds)}'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              exercise.isEmpty ? workout?.name ?? '' : exercise,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14.5, color: L.soft, letterSpacing: -0.2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _TrashButton(onConfirm: store.discardWorkout, confirm: store.settings.confirmDiscard),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrashButton extends StatelessWidget {
  const _TrashButton({required this.onConfirm, required this.confirm});
  final VoidCallback onConfirm;
  final bool confirm;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _confirm(context),
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(23),
        ),
        child: const Icon(Icons.delete_outline_rounded, size: 22, color: Color(0xFFFF6B5E)),
      ),
    );
  }

  void _confirm(BuildContext context) {
    HapticFeedback.mediumImpact();
    if (!confirm) {
      onConfirm();
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr('Descartar treino?', 'Discard workout?', '¿Descartar entrenamiento?'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          tr('As séries registradas serão perdidas.', 'Recorded sets will be lost.', 'Las series registradas se perderán.'),
          style: const TextStyle(color: L.soft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Voltar', 'Back', 'Volver'), style: const TextStyle(color: L.soft)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: Text(
              tr('Descartar', 'Discard', 'Descartar'),
              style: const TextStyle(color: L.danger, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
