import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'history_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store, required this.onGoWorkout});
  final AppStore store;
  final VoidCallback onGoWorkout;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final profileName = store.profile.name.trim();
        final fallbackName = tr('Atleta', 'Athlete', 'Atleta');
        final firstName = profileName.isEmpty ? fallbackName : profileName.split(RegExp(r'\s+')).first;
        final active = store.active;

        return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 112),
      children: [
        Row(
          children: [
            const LiftMark(size: 26),
            const SizedBox(width: 9),
            const Text(
              'liftup',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.9, height: 1),
            ),
            const Spacer(),
            AvatarCircle(size: 40, preset: store.profile.avatarPreset, photoPath: store.profile.photoPath),
          ],
        ),
        const SizedBox(height: 30),
        Text(_greeting(), style: const TextStyle(fontSize: 14, color: L.soft, letterSpacing: -0.1)),
        const SizedBox(height: 2),
        Text(firstName, style: T.display),
        const SizedBox(height: 26),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A1A1D), Color(0xFF0D0D0F)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    tr('Esta semana', 'This week', 'Esta semana'),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: L.soft, letterSpacing: -0.2),
                  ),
                  const Spacer(),
                  Text(
                    '${formatHours(store.weekHours)} h',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: -0.2),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              WeekBars(values: store.weekBars),
              const SizedBox(height: 20),
              Row(
                children: [
                  _metric('${store.totalWorkouts}', tr('treinos', 'workouts', 'entrenos')),
                  _divider(),
                  _metric(store.volumeText(store.totalVolume), tr('volume', 'volume', 'volumen')),
                  _divider(),
                  _metric('${store.totalSets}', tr('séries', 'sets', 'series')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onGoWorkout,
          icon: Icon(active == null ? Icons.play_arrow_rounded : Icons.keyboard_arrow_up_rounded, size: 22),
          label: Text(
            active == null
                ? tr('Começar treino', 'Start workout', 'Empezar entrenamiento')
                : tr(
                    'Continuar ${active.name} · ${clock(store.activeStart)}',
                    'Continue ${active.name} · ${clock(store.activeStart)}',
                    'Continuar ${active.name} · ${clock(store.activeStart)}',
                  ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 30),
        SectionTitle(
          tr('Últimos treinos', 'Recent workouts', 'Últimos entrenamientos'),
          trailing: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => HistoryScreen(store: store))),
            child: Text(
              tr('Ver todos', 'See all', 'Ver todos'),
              style: const TextStyle(fontSize: 13, color: L.soft, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (store.history.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              tr('Nenhum treino registrado ainda.', 'No workouts recorded yet.', 'Aún no hay entrenamientos registrados.'),
              style: const TextStyle(fontSize: 13.5, color: L.soft),
            ),
          )
        else
          ...store.recent.take(3).map((w) => _workoutRow(context, w)),
        const SizedBox(height: 26),
        SectionTitle(tr('Recordes', 'Personal records', 'Récords')),
        const SizedBox(height: 6),
        if (_prs().isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              tr('Nenhum recorde registrado ainda.', 'No records recorded yet.', 'Aún no hay récords registrados.'),
              style: const TextStyle(fontSize: 13.5, color: L.soft),
            ),
          )
        else
          ..._prs().take(4).map(
                (e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(color: L.surface, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.emoji_events_outlined, size: 17, color: L.soft),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          store.exerciseName(e.key),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        store.weightText(e.value),
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: L.soft),
                      ),
                    ],
                  ),
                ),
              ),
      ],
    );
      },
    );
  }

  List<MapEntry<String, double>> _prs() {
    final list = store.bests.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  Widget _metric(String value, String label) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.4),
              ),
            ),
            const SizedBox(height: 1),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: L.faint)),
          ],
        ),
      );

  Widget _divider() => Container(
        width: 1,
        height: 26,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        color: L.line,
      );

  Widget _workoutRow(BuildContext context, Workout w) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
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
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              store.volumeText(w.volume),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: L.soft),
            ),
          ),
        ],
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return tr('Bom dia,', 'Good morning,', 'Buenos días,');
    if (h < 18) return tr('Boa tarde,', 'Good afternoon,', 'Buenas tardes,');
    return tr('Boa noite,', 'Good evening,', 'Buenas noches,');
  }
}
