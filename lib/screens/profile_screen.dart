import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'edit_profile_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

enum Metric { duration, volume, reps }

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Metric metric = Metric.duration;
  int rangeDays = 90;

  static const _ranges = {30: 'Últimos 30 dias', 90: 'Últimos 3 meses', 180: 'Últimos 6 meses', 365: 'Último ano'};

  List<Bucket> _buckets() {
    final store = widget.store;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(Duration(days: rangeDays - 1));
    const count = 6;
    final step = rangeDays / count;
    final out = <Bucket>[];
    for (var i = 0; i < count; i++) {
      final from = start.add(Duration(days: (i * step).floor()));
      final to = start.add(Duration(days: ((i + 1) * step).floor()));
      final workouts = store.history.where((w) => !w.date.isBefore(from) && w.date.isBefore(to));
      double v;
      switch (metric) {
        case Metric.duration:
          v = workouts.fold(0, (a, w) => a + w.minutes) / 60.0;
        case Metric.volume:
          v = workouts.fold(0.0, (a, w) => a + w.volume) / 1000.0;
        case Metric.reps:
          v = workouts.fold(0.0, (a, w) => a + w.exercises.fold(0, (b, e) => b + e.sets.fold(0, (c, s) => c + s.reps))) / 100.0;
      }
      out.add(Bucket(shortDate(from), v));
    }
    return out;
  }

  String get _unit => switch (metric) { Metric.duration => 'hrs', Metric.volume => 't', Metric.reps => 'x100' };

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final buckets = _buckets();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Row(
          children: [
            Text(store.profile.name, style: T.display),
            const Spacer(),
            TopIconButton(icon: Icons.edit_outlined, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfileScreen(store: store)))),
            const SizedBox(width: 12),
            TopIconButton(icon: Icons.ios_share, onTap: () => _soon('Compartilhar perfil')),
            const SizedBox(width: 12),
            TopIconButton(icon: Icons.settings_outlined, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(store: store)))),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const AvatarCircle(size: 98, ring: true),
            const SizedBox(width: 22),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _stat('${store.totalWorkouts}', 'Treinos'),
                  _stat('0', 'Seguidores'),
                  _stat('0', 'Seguindo'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('${store.weekHours.toStringAsFixed(0)} horas', style: T.number),
            const SizedBox(width: 6),
            const Text('esta semana', style: TextStyle(fontSize: 14, color: L.soft)),
            const Spacer(),
            PopupMenuButton<int>(
              initialValue: rangeDays,
              onSelected: (v) => setState(() => rangeDays = v),
              color: L.surfaceHigh,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              itemBuilder: (_) => _ranges.entries
                  .map((e) => PopupMenuItem(value: e.key, child: Text(e.value, style: const TextStyle(fontSize: 14))))
                  .toList(),
              child: Row(
                children: [
                  Text(_ranges[rangeDays]!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: -0.2)),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        LiftBarChart(buckets: buckets, unit: _unit),
        const SizedBox(height: 20),
        Row(
          children: [
            LChip(label: 'Duração', selected: metric == Metric.duration, onTap: () => setState(() => metric = Metric.duration)),
            const SizedBox(width: 8),
            LChip(label: 'Volume', selected: metric == Metric.volume, onTap: () => setState(() => metric = Metric.volume)),
            const SizedBox(width: 8),
            LChip(label: 'Repetições', selected: metric == Metric.reps, onTap: () => setState(() => metric = Metric.reps)),
          ],
        ),
        const SizedBox(height: 32),
        const SectionTitle('Painel'),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: PanelTile(icon: Icons.show_chart_rounded, label: 'Estatísticas', onTap: () => _statsSheet())),
            const SizedBox(width: 10),
            Expanded(child: PanelTile(icon: Icons.fitness_center_rounded, label: 'Exercícios', onTap: () => _exercisesSheet())),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: PanelTile(icon: Icons.accessibility_new_rounded, label: 'Medidas', onTap: () => _soon('Medidas'))),
            const SizedBox(width: 10),
            Expanded(child: PanelTile(icon: Icons.calendar_today_outlined, label: 'Calendário', onTap: () => _soon('Calendário'))),
          ],
        ),
        const SizedBox(height: 32),
        const SectionTitle('Treinos'),
        const SizedBox(height: 6),
        ...store.history.take(4).map(_workoutTile),
        if (store.history.length > 4)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => HistoryScreen(store: store))),
              child: const Text('Ver todos os treinos', style: TextStyle(color: L.soft, fontWeight: FontWeight.w600)),
            ),
          ),
      ],
    );
  }

  Widget _stat(String value, String label) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 13, color: L.soft)),
        ],
      );

  Widget _workoutTile(Workout w) {
    final exercises = w.exercises.take(4).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AvatarCircle(size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.store.profile.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                    const SizedBox(height: 2),
                    Text(longDate(w.date), style: const TextStyle(fontSize: 13.5, color: L.soft)),
                  ],
                ),
              ),
              TopIconButton(icon: Icons.more_horiz, onTap: () => _soon('Opções do treino')),
            ],
          ),
          if (w.location != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.place_outlined, size: 15, color: L.soft),
                const SizedBox(width: 4),
                Text(w.location!, style: const TextStyle(fontSize: 13.5, color: L.soft)),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text(w.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
          const SizedBox(height: 6),
          ...exercises.map(
            (e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(e.name, style: const TextStyle(fontSize: 14.5, color: L.soft))),
                  Text(
                    '${e.sets.length} × ${e.sets.first.reps}  ·  ${kg(e.sets.fold<double>(0, (a, s) => math.max(a, s.kg)))} kg',
                    style: const TextStyle(fontSize: 13.5, color: L.faint, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: L.line, height: 1),
        ],
      ),
    );
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$what — em breve neste protótipo')));
  }

  void _statsSheet() {
    final store = widget.store;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Estatísticas', style: T.title),
            const SizedBox(height: 18),
            _sheetRow('Treinos concluídos', '${store.totalWorkouts}'),
            _sheetRow('Séries registradas', '${store.totalSets}'),
            _sheetRow('Volume total', volume(store.totalVolume)),
            _sheetRow('Recordes pessoais', '${store.prCount}'),
            _sheetRow('Tempo total', '${(store.history.fold(0, (a, w) => a + w.minutes) / 60).toStringAsFixed(1)} h'),
          ],
        ),
      ),
    );
  }

  void _exercisesSheet() {
    final store = widget.store;
    final entries = store.bests.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Exercícios', style: T.title),
            const SizedBox(height: 14),
            ...entries.map(
              (e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    Expanded(child: Text(_prettyId(e.key), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                    Text('${kg(e.value)} kg', style: const TextStyle(fontSize: 15, color: L.soft, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 10),
                    const Icon(Icons.emoji_events_rounded, size: 15, color: L.faint),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15, color: L.soft))),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ],
        ),
      );

  String _prettyId(String id) => id[0].toUpperCase() + id.substring(1);
}
