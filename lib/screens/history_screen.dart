import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';

/// Histórico completo de treinos, agrupado por mês.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final sorted = [...store.history]..sort((a, b) => b.date.compareTo(a.date));
    final months = <String, List<Workout>>{};
    for (final w in sorted) {
      final key = '${monthName(w.date.month)} ${w.date.year}';
      months.putIfAbsent(key, () => []).add(w);
    }

    return Scaffold(
      backgroundColor: L.bg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 8, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(
                        tr('Histórico', 'History', 'Historial'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.display,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tr(
                        '${store.history.length} ${store.history.length == 1 ? 'treino' : 'treinos'}',
                        '${store.history.length} ${store.history.length == 1 ? 'workout' : 'workouts'}',
                        '${store.history.length} ${store.history.length == 1 ? 'entrenamiento' : 'entrenamientos'}',
                      ),
                      style: const TextStyle(fontSize: 13, color: L.soft, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            if (months.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 30),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    tr(
                      'Nenhum treino registrado ainda.',
                      'No workouts recorded yet.',
                      'Aún no hay entrenamientos registrados.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, color: L.soft),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                sliver: SliverList.builder(
                  itemCount: months.length,
                  itemBuilder: (context, i) {
                    final key = months.keys.elementAt(i);
                    final list = months[key]!;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : 18, bottom: 6),
                          child: Text(key.toUpperCase(),
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: L.faint)),
                        ),
                        ...list.map((w) => _tile(context, w)),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, Workout w) {
    return InkWell(
      onTap: () => _detail(context, w),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: L.surface, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.fitness_center_rounded, size: 18, color: L.soft),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(w.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                  const SizedBox(height: 2),
                  Text(
                    tr(
                      '${shortDate(w.date)} · ${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'série' : 'séries'}',
                      '${shortDate(w.date)} · ${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'set' : 'sets'}',
                      '${shortDate(w.date)} · ${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'serie' : 'series'}',
                    ),
                    style: const TextStyle(fontSize: 12.5, color: L.soft),
                  ),
                ],
              ),
            ),
            Text(store.volumeText(w.volume), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: L.soft)),
          ],
        ),
      ),
    );
  }

  void _detail(BuildContext context, Workout w) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(w.name, style: T.title),
              const SizedBox(height: 4),
              Text(longDate(w.date), style: const TextStyle(fontSize: 13, color: L.soft)),
              const SizedBox(height: 6),
              Text(
                tr(
                  '${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'série' : 'séries'} · ${store.volumeText(w.volume)}',
                  '${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'set' : 'sets'} · ${store.volumeText(w.volume)}',
                  '${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'serie' : 'series'} · ${store.volumeText(w.volume)}',
                ),
                style: const TextStyle(fontSize: 13, color: L.faint),
              ),
              const SizedBox(height: 18),
              ...w.exercises.map(
                (e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(child: Text(e.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                      Text(
                        e.sets.isEmpty
                            ? '—'
                            : '${e.sets.length} × ${e.sets.first.reps} · ${store.weightText(e.bestSet?.kg ?? e.sets.first.kg)}',
                        style: const TextStyle(fontSize: 14, color: L.soft),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
