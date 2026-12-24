import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// Tela de resumo exibida ao finalizar um treino.
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key, required this.workout, required this.store, this.prs = const []});
  final Workout workout;
  final AppStore store;
  final List<String> prs;

  @override
  Widget build(BuildContext context) {
    final longest = workout.exercises.isEmpty
        ? 0.0
        : workout.exercises.map((e) => e.bestSet?.kg ?? 0).reduce(math.max);

    return Scaffold(
      backgroundColor: L.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TopIconButton(
                icon: Icons.close_rounded,
                onTap: () => Navigator.popUntil(context, (r) => r.isFirst),
              ),
            ),
            const SizedBox(height: 18),
            const Center(child: LiftMark(size: 52)),
            const SizedBox(height: 22),
            Center(
              child: Text(
                tr('TREINO CONCLUÍDO', 'WORKOUT COMPLETED', 'ENTRENAMIENTO COMPLETADO'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2.2, color: L.soft),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  workout.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, letterSpacing: -1.4),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(child: Text(longDate(workout.date), style: const TextStyle(fontSize: 13.5, color: L.faint))),
            if (workout.minutes <= 1) ...[
              const SizedBox(height: 14),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: L.surfaceHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tr(
                      'Treino curto — registrado no histórico',
                      'Short workout — recorded in history',
                      'Entrenamiento corto — registrado en el historial',
                    ),
                    style: const TextStyle(fontSize: 12, color: L.soft, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: L.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: Row(
                children: [
                  _stat('${workout.minutes}', 'min'),
                  _divider(),
                  _stat(store.volumeText(workout.volume), tr('volume', 'volume', 'volumen')),
                  _divider(),
                  _stat('${workout.totalSets}', tr('séries', 'sets', 'series')),
                ],
              ),
            ),
            if (prs.isNotEmpty) ...[
              const SizedBox(height: 26),
              Row(
                children: [
                  const Icon(Icons.emoji_events_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text(tr('Recordes pessoais', 'Personal records', 'Récords personales'), style: T.headline),
                  const Spacer(),
                  Text('${prs.length}', style: const TextStyle(fontSize: 14, color: L.soft, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(color: L.surface, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: prs
                      .map((p) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Row(
                              children: [
                                Expanded(child: Text(p, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                                Text(
                                  tr('novo PR', 'new PR', 'nuevo PR'),
                                  style: const TextStyle(fontSize: 12.5, color: L.soft, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
            ],
            const SizedBox(height: 28),
            SectionTitle(tr('Exercícios', 'Exercises', 'Ejercicios')),
            const SizedBox(height: 10),
            ...workout.exercises.map(
              (e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(
                            tr(
                              '${e.sets.length} ${e.sets.length == 1 ? 'série' : 'séries'} · ${muscleName(e.muscle)}',
                              '${e.sets.length} ${e.sets.length == 1 ? 'set' : 'sets'} · ${muscleName(e.muscle)}',
                              '${e.sets.length} ${e.sets.length == 1 ? 'serie' : 'series'} · ${muscleName(e.muscle)}',
                            ),
                            style: const TextStyle(fontSize: 12.5, color: L.faint),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      store.weightText(e.bestSet?.kg ?? 0),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: L.soft),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr(
                'Melhor carga do treino: ${store.weightText(longest)}',
                'Best load of the workout: ${store.weightText(longest)}',
                'Mejor carga del entrenamiento: ${store.weightText(longest)}',
              ),
              style: const TextStyle(fontSize: 12.5, color: L.faint),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 26),
            FilledButton(
              onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
              child: Text(tr('Voltar ao início', 'Back to home', 'Volver al inicio')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.6),
              ),
            ),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(fontSize: 11.5, color: L.faint)),
          ],
        ),
      );

  Widget _divider() => Container(width: 1, height: 30, color: L.line);
}
