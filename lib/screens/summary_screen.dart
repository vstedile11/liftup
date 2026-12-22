import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Tela de resumo exibida ao finalizar um treino.
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key, required this.workout, this.prs = const []});
  final Workout workout;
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
            const Center(
              child: Text('TREINO CONCLUÍDO',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2.2, color: L.soft)),
            ),
            const SizedBox(height: 10),
            Center(child: Text(workout.name, style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, letterSpacing: -1.4))),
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
                  child: const Text('Treino curto — registrado no histórico',
                      style: TextStyle(fontSize: 12, color: L.soft, fontWeight: FontWeight.w600)),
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
                  _stat(volume(workout.volume), 'volume'),
                  _divider(),
                  _stat('${workout.totalSets}', 'séries'),
                ],
              ),
            ),
            if (prs.isNotEmpty) ...[
              const SizedBox(height: 26),
              Row(
                children: [
                  const Icon(Icons.emoji_events_rounded, size: 18),
                  const SizedBox(width: 8),
                  const Text('Recordes pessoais', style: T.headline),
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
                                const Text('novo PR', style: TextStyle(fontSize: 12.5, color: L.soft, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
            ],
            const SizedBox(height: 28),
            const SectionTitle('Exercícios'),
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
                          Text('${e.sets.length} ${e.sets.length == 1 ? 'série' : 'séries'} · ${e.muscle}',
                              style: const TextStyle(fontSize: 12.5, color: L.faint)),
                        ],
                      ),
                    ),
                    Text(
                      '${kg(e.bestSet?.kg ?? 0)} kg',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: L.soft),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Melhor carga do treino: ${kg(longest)} kg',
              style: const TextStyle(fontSize: 12.5, color: L.faint),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 26),
            FilledButton(
              onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
              child: const Text('Voltar ao início'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(fontSize: 11.5, color: L.faint)),
          ],
        ),
      );

  Widget _divider() => Container(width: 1, height: 30, color: L.line);
}
