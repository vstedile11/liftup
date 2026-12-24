import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../models.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'calendar_screen.dart';
import 'edit_profile_screen.dart';
import 'friends_screen.dart';
import 'history_screen.dart';
import 'public_profile_screen.dart';
import 'measurements_screen.dart';
import 'settings_screen.dart';

enum Metric { duration, volume, reps }

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.store, this.onGoWorkout});
  final AppStore store;
  final VoidCallback? onGoWorkout;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Metric metric = Metric.duration;
  int rangeDays = 90;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStore);
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStore);
    super.dispose();
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  Map<int, String> get _ranges => {
        30: tr('Últimos 30 dias', 'Last 30 days', 'Últimos 30 días'),
        90: tr('Últimos 3 meses', 'Last 3 months', 'Últimos 3 meses'),
        180: tr('Últimos 6 meses', 'Last 6 months', 'Últimos 6 meses'),
        365: tr('Último ano', 'Last year', 'Último año'),
      };

  String get _displayName {
    final name = widget.store.profile.name.trim();
    return name.isEmpty ? tr('Atleta', 'Athlete', 'Atleta') : name;
  }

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
          final kgVolume = workouts.fold(0.0, (a, w) => a + w.volume);
          v = store.settings.weightUnit == WeightUnit.lb
              ? kgVolume * 2.2046226218 / 2000.0
              : kgVolume / 1000.0;
        case Metric.reps:
          v = workouts.fold(
                  0.0,
                  (a, w) => a + w.exercises.fold(0.0, (b, e) => b + e.sets.fold(0, (c, s) => c + s.reps))) /
              100.0;
      }
      out.add(Bucket(shortDate(from), v));
    }
    return out;
  }

  String get _unit => switch (metric) {
        Metric.duration => 'hrs',
        Metric.volume => 't',
        Metric.reps => 'x100',
      };

  double _rangeHours() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: rangeDays - 1));
    final end = DateTime(today.year, today.month, today.day + 1);
    final minutes = widget.store.history
        .where((w) => !w.date.isBefore(start) && w.date.isBefore(end))
        .fold(0, (a, w) => a + w.minutes);
    return minutes / 60.0;
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final settings = store.settings;
    final buckets = _buckets();
    final ranges = _ranges;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 112),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: T.display,
              ),
            ),
            const SizedBox(width: 8),
            TopIconButton(
              icon: Icons.edit_outlined,
              label: tr('Editar perfil', 'Edit profile', 'Editar perfil'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => EditProfileScreen(store: store)),
              ),
            ),
            const SizedBox(width: 6),
            TopIconButton(
              icon: Icons.ios_share,
              label: tr('Compartilhar perfil', 'Share profile', 'Compartir perfil'),
              onTap: () => _shareProfile(context),
            ),
            const SizedBox(width: 6),
            TopIconButton(
              icon: Icons.settings_outlined,
              label: tr('Configurações', 'Settings', 'Configuración'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SettingsScreen(store: store)),
              ),
            ),
          ],
        ),
        if (settings.privateProfile)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: L.surfaceHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_rounded, size: 13, color: L.soft),
                      const SizedBox(width: 6),
                      Text(
                        tr('Perfil privado', 'Private profile', 'Perfil privado'),
                        style: const TextStyle(fontSize: 12, color: L.soft, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, c) {
            final narrow = c.maxWidth < 360;
            final stats = Row(
              children: [
                Expanded(child: _stat('${store.totalWorkouts}', tr('Treinos', 'Workouts', 'Entrenos'), align: narrow ? TextAlign.center : TextAlign.start)),
                Expanded(child: _stat('${store.friends.length}', tr('Amigos', 'Friends', 'Amigos'), align: narrow ? TextAlign.center : TextAlign.start)),
                Expanded(child: _stat('${store.prCount}', tr('Recordes', 'PRs', 'Récords'), align: narrow ? TextAlign.center : TextAlign.start)),
              ],
            );
            if (narrow) {
              return Column(
                children: [
                  AvatarCircle(size: 92, ring: true, preset: store.profile.avatarPreset, photoPath: store.profile.photoPath),
                  const SizedBox(height: 16),
                  stats,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AvatarCircle(size: 98, ring: true, preset: store.profile.avatarPreset, photoPath: store.profile.photoPath),
                const SizedBox(width: 22),
                Expanded(child: stats),
              ],
            );
          },
        ),
        if (store.profile.bio.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            store.profile.bio.trim(),
            style: const TextStyle(fontSize: 14.5, color: L.soft, height: 1.4),
          ),
        ],
        if (store.profile.link.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            store.profile.link.trim(),
            style: const TextStyle(fontSize: 13.5, color: L.blue, fontWeight: FontWeight.w600),
          ),
        ],
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) {
            final narrow = c.maxWidth < 390;
            Widget friendsBtn() => OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => FriendsScreen(store: store)),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: L.ink,
                    side: const BorderSide(color: L.line),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.people_outline_rounded, size: 18),
                  label: Text(tr('Amigos', 'Friends', 'Amigos'), maxLines: 1, overflow: TextOverflow.ellipsis),
                );
            Widget publicBtn() => OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PublicProfileScreen(
                        store: store,
                        selfPreview: true,
                      ),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: L.ink,
                    side: const BorderSide(color: L.line),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: Text(tr('Ver como público', 'View as public', 'Ver como público'), maxLines: 1, overflow: TextOverflow.ellipsis),
                );
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  friendsBtn(),
                  const SizedBox(height: 10),
                  publicBtn(),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: friendsBtn()),
                const SizedBox(width: 10),
                Expanded(child: publicBtn()),
              ],
            );
          },
        ),
        const SizedBox(height: 30),
        if (settings.showProfileStats) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('${formatHours(_rangeHours())} h', style: T.number),
              const Spacer(),
              PopupMenuButton<int>(
                initialValue: rangeDays,
                onSelected: (v) => setState(() => rangeDays = v),
                color: L.surfaceHigh,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                itemBuilder: (_) => ranges.entries
                    .map((e) => PopupMenuItem(value: e.key, child: Text(e.value, style: const TextStyle(fontSize: 14))))
                    .toList(),
                child: Row(
                  children: [
                    Text(ranges[rangeDays]!,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: -0.2)),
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                LChip(
                  label: tr('Duração', 'Duration', 'Duración'),
                  selected: metric == Metric.duration,
                  onTap: () => setState(() => metric = Metric.duration),
                ),
                const SizedBox(width: 8),
                LChip(
                  label: tr('Volume', 'Volume', 'Volumen'),
                  selected: metric == Metric.volume,
                  onTap: () => setState(() => metric = Metric.volume),
                ),
                const SizedBox(width: 8),
                LChip(
                  label: tr('Repetições', 'Reps', 'Repeticiones'),
                  selected: metric == Metric.reps,
                  onTap: () => setState(() => metric = Metric.reps),
                ),
              ],
            ),
          ),
        ] else
          _hiddenNotice(
            Icons.bar_chart_rounded,
            tr(
              'Estatísticas ocultas pelas configurações de privacidade.',
              'Statistics hidden by privacy settings.',
              'Estadísticas ocultas por la configuración de privacidad.',
            ),
          ),
        const SizedBox(height: 32),
        SectionTitle(tr('Painel', 'Dashboard', 'Panel')),
        const SizedBox(height: 14),
        Row(
          children: [
            if (settings.showProfileStats) ...[
              Expanded(
                child: PanelTile(
                  icon: Icons.show_chart_rounded,
                  label: tr('Estatísticas', 'Statistics', 'Estadísticas'),
                  onTap: _statsSheet,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: PanelTile(
                icon: Icons.fitness_center_rounded,
                label: tr('Exercícios', 'Exercises', 'Ejercicios'),
                onTap: _exercisesSheet,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: PanelTile(
                icon: Icons.accessibility_new_rounded,
                label: tr('Medidas', 'Measurements', 'Medidas'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => MeasurementsScreen(store: store)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PanelTile(
                icon: Icons.calendar_today_outlined,
                label: tr('Calendário', 'Calendar', 'Calendario'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CalendarScreen(store: store)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        SectionTitle(tr('Treinos', 'Workouts', 'Entrenamientos')),
        const SizedBox(height: 6),
        if (!settings.showProfileHistory)
          _hiddenNotice(
            Icons.history_rounded,
            tr(
              'Histórico oculto pelas configurações de privacidade.',
              'History hidden by privacy settings.',
              'Historial oculto por la configuración de privacidad.',
            ),
          )
        else if (store.history.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              tr('Nenhum treino registrado ainda.', 'No workouts recorded yet.', 'Aún no hay entrenamientos registrados.'),
              style: const TextStyle(fontSize: 14, color: L.soft),
            ),
          )
        else
          ...store.recent.take(4).map(_workoutTile),
        if (settings.showProfileHistory && store.history.length > 4)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => HistoryScreen(store: store)),
              ),
              child: Text(
                tr('Ver todos os treinos', 'See all workouts', 'Ver todos los entrenamientos'),
                style: const TextStyle(color: L.soft, fontWeight: FontWeight.w600),
              ),
            ),
          ),
      ],
    );
  }

  Widget _hiddenNotice(IconData icon, String text) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: L.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: L.line.withValues(alpha: 0.7)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: L.soft),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text, style: const TextStyle(fontSize: 13, color: L.soft, height: 1.35)),
            ),
          ],
        ),
      );

  Widget _stat(String value, String label, {TextAlign align = TextAlign.start}) => Column(
        crossAxisAlignment: align == TextAlign.center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: align,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: L.soft),
          ),
        ],
      );

  Widget _workoutTile(Workout w) {
    final store = widget.store;
    final exercises = w.exercises.take(4).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarCircle(size: 42, preset: store.profile.avatarPreset, photoPath: store.profile.photoPath),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                    ),
                    const SizedBox(height: 2),
                    Text(longDate(w.date), style: const TextStyle(fontSize: 13.5, color: L.soft)),
                  ],
                ),
              ),
              TopIconButton(
                icon: Icons.more_horiz,
                label: tr('Opções do treino', 'Workout options', 'Opciones del entrenamiento'),
                onTap: () => _workoutOptions(context, w),
              ),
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
            (e) {
              final bestKg = e.bestSet?.kg ?? 0.0;
              final reps = e.bestSet?.reps ?? (e.sets.isEmpty ? 0 : e.sets.first.reps);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, color: L.soft))),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${e.sets.length} × $reps  ·  ${store.weightText(bestKg)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 13.5, color: L.faint, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          const Divider(color: L.line, height: 1),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- compartilhar

  Future<void> _showCopySheet(BuildContext context, {required String title, required String subtitle, required String text}) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final bottom = MediaQuery.of(ctx).padding.bottom;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.82),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, color: L.soft),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: L.surfaceHigh, borderRadius: BorderRadius.circular(16)),
                  child: SelectableText(
                    text,
                    style: const TextStyle(fontSize: 13.5, height: 1.5, color: L.ink),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: text));
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                        content: Text(tr(
                          'Copiado para a área de transferência.',
                          'Copied to clipboard.',
                          'Copiado al portapapeles.',
                        )),
                      ));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(tr('Copiar texto', 'Copy text', 'Copiar texto')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _shareProfile(BuildContext context) async {
    final store = widget.store;
    final totalMinutes = store.history.fold(0, (a, w) => a + w.minutes);
    final lines = <String>[
      '${tr('Perfil Liftup', 'Liftup profile', 'Perfil Liftup')} — $_displayName',
      tr('Treinos concluídos: ${store.totalWorkouts}', 'Workouts completed: ${store.totalWorkouts}',
          'Entrenamientos completados: ${store.totalWorkouts}'),
      tr('Tempo treinado: ${formatHours(totalMinutes / 60)} h', 'Time trained: ${formatHours(totalMinutes / 60)} h',
          'Tiempo entrenado: ${formatHours(totalMinutes / 60)} h'),
      tr('Volume total: ${store.volumeText(store.totalVolume)}', 'Total volume: ${store.volumeText(store.totalVolume)}',
          'Volumen total: ${store.volumeText(store.totalVolume)}'),
    ];
    if (store.measurements.isNotEmpty) {
      lines.add(tr('Medidas registradas: ${store.measurements.length}', 'Measurements recorded: ${store.measurements.length}',
          'Medidas registradas: ${store.measurements.length}'));
    }
    final prs = store.bests.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (prs.isNotEmpty) {
      lines.add('');
      lines.add(tr('Recordes pessoais:', 'Personal records:', 'Récords personales:'));
      for (final e in prs.take(5)) {
        lines.add('• ${store.exerciseName(e.key)}: ${store.weightText(e.value)}');
      }
    }
    if (store.settings.privateProfile) {
      lines.add('');
      lines.add(tr('Perfil privado', 'Private profile', 'Perfil privado'));
    }
    await _showCopySheet(
      context,
      title: tr('Compartilhar perfil', 'Share profile', 'Compartir perfil'),
      subtitle: tr('Resumo pronto para enviar ou colar.', 'Summary ready to send or paste.', 'Resumen listo para enviar o pegar.'),
      text: lines.join('\n'),
    );
  }

  String _workoutShareText(Workout w) {
    final store = widget.store;
    final lines = <String>[
      '${w.name} — ${longDate(w.date)}',
      tr(
        '${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'série' : 'séries'} · ${store.volumeText(w.volume)}',
        '${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'set' : 'sets'} · ${store.volumeText(w.volume)}',
        '${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'serie' : 'series'} · ${store.volumeText(w.volume)}',
      ),
      '',
    ];
    for (final e in w.exercises) {
      final best = e.bestSet;
      lines.add(best == null
          ? '• ${e.name}'
          : '• ${e.name}: ${e.sets.length} × ${best.reps} · ${store.weightText(best.kg)}');
    }
    return lines.join('\n');
  }

  // --------------------------------------------------------------- opções

  void _workoutOptions(BuildContext context, Workout w) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final bottom = MediaQuery.of(ctx).padding.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(0, 0, 0, bottom + 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    w.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.headline,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.replay_rounded),
                title: Text(tr('Repetir treino', 'Repeat workout', 'Repetir entrenamiento')),
                subtitle: Text(
                  tr('Inicia um novo treino com estes exercícios', 'Starts a new workout with these exercises',
                      'Inicia un nuevo entrenamiento con estos ejercicios'),
                  style: const TextStyle(fontSize: 12.5, color: L.soft),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _repeatWorkout(context, w);
                },
              ),
              ListTile(
                leading: const Icon(Icons.ios_share),
                title: Text(tr('Compartilhar treino', 'Share workout', 'Compartir entrenamiento')),
                subtitle: Text(
                  tr('Copia um resumo em texto', 'Copies a text summary', 'Copia un resumen en texto'),
                  style: const TextStyle(fontSize: 12.5, color: L.soft),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _shareWorkout(context, w);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: L.danger),
                title: Text(
                  tr('Excluir treino', 'Delete workout', 'Eliminar entrenamiento'),
                  style: const TextStyle(color: L.danger, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  tr('Remove do histórico e recalcula recordes', 'Removes from history and recalculates PRs',
                      'Elimina del historial y recalcula récords'),
                  style: const TextStyle(fontSize: 12.5, color: L.soft),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteWorkout(context, w);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _repeatWorkout(BuildContext context, Workout w) {
    if (w.exercises.every((e) => e.sets.isEmpty)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(tr(
            'Este treino não tem séries para repetir.',
            'This workout has no sets to repeat.',
            'Este entrenamiento no tiene series para repetir.',
          )),
        ));
      return;
    }
    widget.store.repeatWorkout(w);
    final messenger = ScaffoldMessenger.of(context);
    widget.onGoWorkout?.call();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(tr('Treino iniciado: ${w.name}', 'Workout started: ${w.name}', 'Entrenamiento iniciado: ${w.name}')),
      ));
  }

  Future<void> _shareWorkout(BuildContext context, Workout w) async {
    await _showCopySheet(
      context,
      title: tr('Compartilhar treino', 'Share workout', 'Compartir entrenamiento'),
      subtitle: tr('Resumo pronto para enviar ou colar.', 'Summary ready to send or paste.', 'Resumen listo para enviar o pegar.'),
      text: _workoutShareText(w),
    );
  }

  Future<void> _deleteWorkout(BuildContext context, Workout w) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr('Excluir treino?', 'Delete workout?', '¿Eliminar entrenamiento?'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          tr(
            '"${w.name}" será removido do histórico e os recordes serão recalculados.',
            '"${w.name}" will be removed from history and PRs will be recalculated.',
            '"${w.name}" se eliminará del historial y los récords se recalcularán.',
          ),
          style: const TextStyle(fontSize: 14, color: L.soft, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancelar', 'Cancel', 'Cancelar'), style: const TextStyle(color: L.soft)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr('Excluir', 'Delete', 'Eliminar'),
              style: const TextStyle(color: L.danger, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    widget.store.deleteWorkout(w.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(tr('Treino excluído.', 'Workout deleted.', 'Entrenamiento eliminado.')),
      ));
  }

  // ---------------------------------------------------------------- sheets

  void _statsSheet() {
    final store = widget.store;
    final totalMinutes = store.history.fold(0, (a, w) => a + w.minutes);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).padding.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Estatísticas', 'Statistics', 'Estadísticas'), style: T.title),
              const SizedBox(height: 18),
              _sheetRow(tr('Treinos concluídos', 'Workouts completed', 'Entrenamientos completados'), '${store.totalWorkouts}'),
              _sheetRow(tr('Séries registradas', 'Sets recorded', 'Series registradas'), '${store.totalSets}'),
              _sheetRow(tr('Volume total', 'Total volume', 'Volumen total'), store.volumeText(store.totalVolume)),
              _sheetRow(tr('Recordes pessoais', 'Personal records', 'Récords personales'), '${store.prCount}'),
              _sheetRow(tr('Medidas registradas', 'Measurements recorded', 'Medidas registradas'), '${store.measurements.length}'),
              _sheetRow(
                tr('Tempo total', 'Total time', 'Tiempo total'),
                '${formatHours(totalMinutes / 60)} h',
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _exercisesSheet() {
    final store = widget.store;
    final entries = store.bests.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).padding.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Exercícios', 'Exercises', 'Ejercicios'), style: T.title),
              const SizedBox(height: 14),
              if (entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    tr('Nenhum recorde registrado ainda.', 'No records recorded yet.', 'Aún no hay récords registrados.'),
                    style: const TextStyle(fontSize: 14, color: L.soft),
                  ),
                )
              else
                ...entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            store.exerciseName(e.key),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          store.weightText(e.value),
                          style: const TextStyle(fontSize: 15, color: L.soft, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.emoji_events_rounded, size: 15, color: L.faint),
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

  Widget _sheetRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15, color: L.soft))),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}











