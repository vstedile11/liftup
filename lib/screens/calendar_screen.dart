import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';

/// Calendário mensal de treinos concluídos.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  List<Workout> _workoutsOn(DateTime day) =>
      widget.store.recent.where((w) => _sameDay(w.date, day)).toList();

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
    });
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _month = DateTime(now.year, now.month);
      _selected = DateTime(now.year, now.month, now.day);
    });
  }

  String _monthTitle(DateTime d) {
    final name = monthName(d.month);
    return '${name[0].toUpperCase()}${name.substring(1)} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
        final offset = DateTime(_month.year, _month.month, 1).weekday - 1;
        final cellCount = ((offset + daysInMonth + 6) ~/ 7) * 7;
        final selectedWorkouts = _workoutsOn(_selected);
        final today = DateTime.now();

        return Scaffold(
          backgroundColor: L.bg,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        icon: const Icon(Icons.arrow_back_rounded, size: 24),
                      ),
                      Expanded(
                        child: Text(
                          tr('Calendário', 'Calendar', 'Calendario'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                        ),
                      ),
                      TextButton(
                        onPressed: _goToday,
                        child: Text(
                          tr('Hoje', 'Today', 'Hoy'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => _shiftMonth(-1),
                        tooltip: tr('Mês anterior', 'Previous month', 'Mes anterior'),
                        icon: const Icon(Icons.chevron_left_rounded, size: 28),
                      ),
                      Expanded(
                        child: Text(
                          _monthTitle(_month),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _shiftMonth(1),
                        tooltip: tr('Próximo mês', 'Next month', 'Mes siguiente'),
                        icon: const Icon(Icons.chevron_right_rounded, size: 28),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Row(
                    children: [
                      for (var wd = 1; wd <= 7; wd++)
                        Expanded(
                          child: Text(
                            weekdayShort(wd),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: L.faint),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: cellCount,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      childAspectRatio: 0.95,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                    ),
                    itemBuilder: (context, index) {
                      final dayNumber = index - offset + 1;
                      if (dayNumber < 1 || dayNumber > daysInMonth) {
                        return const SizedBox.shrink();
                      }
                      final day = DateTime(_month.year, _month.month, dayNumber);
                      final workouts = _workoutsOn(day);
                      final selected = _sameDay(day, _selected);
                      final isToday = _sameDay(day, today);
                      final future = day.isAfter(DateTime(today.year, today.month, today.day));
                      return InkWell(
                        onTap: () => setState(() => _selected = day),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          decoration: BoxDecoration(
                            color: selected
                                ? L.blue.withValues(alpha: 0.18)
                                : (isToday ? L.surfaceHigh : Colors.transparent),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? L.blue
                                  : (isToday ? L.line : Colors.white.withValues(alpha: 0.04)),
                              width: selected ? 1.4 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$dayNumber',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: selected || isToday ? FontWeight.w800 : FontWeight.w500,
                                  color: future ? L.faint : (selected ? L.blue : L.ink),
                                ),
                              ),
                              const SizedBox(height: 3),
                              SizedBox(
                                height: 5,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    for (var i = 0; i < math.min(workouts.length, 3); i++)
                                      Container(
                                        width: 5,
                                        height: 5,
                                        margin: const EdgeInsets.symmetric(horizontal: 1),
                                        decoration: BoxDecoration(
                                          color: selected ? L.blue : L.positive,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(height: 18, color: L.line),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 30),
                    children: [
                      Text(
                        longDate(_selected),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.2),
                      ),
                      const SizedBox(height: 10),
                      if (selectedWorkouts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 26),
                          child: Column(
                            children: [
                              const Icon(Icons.event_busy_rounded, size: 30, color: L.faint),
                              const SizedBox(height: 8),
                              Text(
                                tr(
                                  'Nenhum treino neste dia.',
                                  'No workouts on this day.',
                                  'Ningún entrenamiento en este día.',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 14, color: L.soft),
                              ),
                            ],
                          ),
                        )
                      else
                        ...selectedWorkouts.map((w) => _workoutTile(context, w)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _workoutTile(BuildContext context, Workout w) {
    final store = widget.store;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: L.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _detail(context, w),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: L.surfaceHigh, borderRadius: BorderRadius.circular(11)),
                  child: const Icon(Icons.fitness_center_rounded, size: 18, color: L.soft),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr(
                          '${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'série' : 'séries'}',
                          '${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'set' : 'sets'}',
                          '${w.minutes} min · ${w.totalSets} ${w.totalSets == 1 ? 'serie' : 'series'}',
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
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: L.soft),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _detail(BuildContext context, Workout w) {
    final store = widget.store;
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
              const SizedBox(height: 16),
              ...w.exercises.map(
                (e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.name,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          e.sets.isEmpty
                              ? '—'
                              : '${e.sets.length} × ${e.sets.first.reps} · ${store.weightText(e.bestSet?.kg ?? 0)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 13.5, color: L.soft),
                        ),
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
