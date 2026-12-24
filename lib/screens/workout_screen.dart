import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../exercise_catalog.dart';
import '../models.dart';
import '../numpad_state.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import '../widgets/num_pad.dart';
import '../widgets/rest_timer_sheet.dart';
import '../widgets/set_type_sheet.dart';
import '../widgets/workout_clock_sheet.dart';
import 'exercise_picker_screen.dart';
import 'routine_editor_screen.dart';
import 'summary_screen.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, required this.store, this.onCollapse, this.onGoHome});
  final AppStore store;

  /// Volta para a aba Início (setinha do header).
  final VoidCallback? onCollapse;

  /// Vai para a Home após finalizar (o resumo ainda é empilhado por cima).
  final VoidCallback? onGoHome;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  Timer? _ticker;

  /// Campo em edição (exercício, série e se é carga ou reps) + o que está digitado.
  _Field? _field;
  String _buffer = '';
  bool _padCleanupScheduled = false;

  bool get _editing => _field != null;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && (widget.store.active != null || widget.store.restEndsAt != null)) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    numPadOpen.value = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final store = widget.store;
        if (store.active == null) {
          if (_field != null || _buffer.isNotEmpty || numPadOpen.value) {
            _schedulePadCleanup();
          }
          return _startView(store);
        }
        return _activeView(store);
      },
    );
  }

  // ------------------------------------------------------------------ início

  Widget _startView(AppStore store) {
    final routines = store.routines;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 112),
      children: [
        Text(tr('Treino', 'Workout', 'Entreno'), style: T.display),
        const SizedBox(height: 6),
        Text(
          tr('Escolha ou personalize seu treino', 'Choose or customize your workout', 'Elige o personaliza tu entrenamiento'),
          style: const TextStyle(fontSize: 14.5, color: L.soft),
        ),
        const SizedBox(height: 24),
        ...routines.map((t) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SurfaceCard(
                padding: const EdgeInsets.all(16),
                onTap: () {
                  HapticFeedback.mediumImpact();
                  store.startWorkout(t);
                },
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: L.ink, borderRadius: BorderRadius.circular(12)),
                      child: Icon(
                        t.id == 'legs' ? Icons.directions_run_rounded : Icons.fitness_center_rounded,
                        color: L.bg,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.displayName, style: T.headline),
                          const SizedBox(height: 3),
                          Text(
                            '${t.displaySubtitle} · ${t.exercises.length} ${tr('exercícios', 'exercises', 'ejercicios')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: L.soft),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _routineMenu(store, t),
                      icon: const Icon(Icons.more_vert_rounded, color: L.faint),
                      tooltip: tr('Opções', 'Options', 'Opciones'),
                    ),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 6),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => RoutineEditorScreen(store: store)),
          ),
          icon: const Icon(Icons.add_rounded),
          label: Text(tr('Criar treino', 'Create workout', 'Crear entrenamiento'), style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => _startQuickWorkout(store),
          child: Text(tr('Iniciar treino rápido (sem salvar)', 'Start quick workout (no save)', 'Iniciar rápido (sin guardar)'),
              style: const TextStyle(color: L.soft, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 24),
        SectionTitle(tr('Últimos treinos', 'Recent workouts', 'Últimos entrenamientos')),
        const SizedBox(height: 10),
        if (store.history.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              tr('Nenhum treino registrado ainda.', 'No workouts recorded yet.', 'Aún no hay entrenamientos registrados.'),
              style: const TextStyle(fontSize: 13.5, color: L.soft),
            ),
          )
        else
          ...store.recent.take(3).map(
                (w) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: L.surface, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.check_rounded, size: 18, color: L.soft),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(w.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                            Text(
                              '${shortDate(w.date)} · ${w.minutes} min · ${store.volumeText(w.volume)}',
                              style: const TextStyle(fontSize: 12.5, color: L.soft),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ],
    );
  }

  void _routineMenu(AppStore store, Routine r) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(alignment: Alignment.centerLeft, child: Text(r.displayName, style: T.headline)),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(tr('Editar treino', 'Edit workout', 'Editar entrenamiento')),
              subtitle: Text(tr('Nome e exercícios', 'Name and exercises', 'Nombre y ejercicios')),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => RoutineEditorScreen(store: store, routine: r),
                ));
              },
            ),
            ListTile(
              leading: const Icon(Icons.content_copy_rounded),
              title: Text(tr('Duplicar', 'Duplicate', 'Duplicar')),
              onTap: () {
                Navigator.pop(ctx);
                final copy = r.copy();
                store.saveRoutine(Routine(
                  id: 'r${DateTime.now().millisecondsSinceEpoch}',
                  name: '${r.name} (${tr('cópia', 'copy', 'copia')})',
                  exercises: copy.exercises,
                ));
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: L.danger),
              title: Text(tr('Apagar treino', 'Delete workout', 'Eliminar entrenamiento'), style: const TextStyle(color: L.danger)),
              onTap: () {
                Navigator.pop(ctx);
                _confirmDeleteRoutine(store, r);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteRoutine(AppStore store, Routine r) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(tr('Apagar treino?', 'Delete workout?', '¿Eliminar entrenamiento?'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(tr('“${r.displayName}” será removido da sua lista.', '"${r.displayName}" will be removed from your list.', '"${r.displayName}" se eliminará de tu lista.'),
            style: const TextStyle(color: L.soft)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Cancelar', 'Cancel', 'Cancelar'), style: const TextStyle(color: L.soft))),
          TextButton(
            onPressed: () { Navigator.pop(ctx); store.deleteRoutine(r.id); },
            child: Text(tr('Apagar', 'Delete', 'Eliminar'), style: const TextStyle(color: L.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _startQuickWorkout(AppStore store) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _QuickWorkoutNameDialog(),
    );
    if (name == null) return;
    final clean = name.trim();
    store.startFreeWorkout(name: clean.isEmpty ? tr('Meu treino', 'My workout', 'Mi entrenamiento') : clean);
  }

  // --------------------------------------------------------------- em treino

  Widget _activeView(AppStore store) {
    final w = store.active!;
    final done = w.exercises.fold(0, (a, e) => a + e.doneSets);
    final total = w.exercises.fold(0, (a, e) => a + e.sets.length);

    // Com o teclado numérico aberto, o botão voltar só fecha o teclado.
    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _dismissPad();
      },
      child: Column(
        children: [
          // Top bar estilo Hevy: ⌄ Treino · relógio · Concluir.
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 14, 6),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    _dismissPad();
                    widget.onCollapse?.call();
                  },
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
                  color: L.ink,
                ),
                Expanded(
                  child: Text(
                    store.active!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                  ),
                ),
                IconButton(
                  onPressed: () => _showWorkoutTimer(store),
                  icon: const Icon(Icons.timer_outlined, size: 22, color: L.ink),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => _finish(store),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(color: L.blue, borderRadius: BorderRadius.circular(16)),
                    child: Text(
                      tr('Concluir', 'Finish', 'Terminar'),
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Barra de progresso do treino.
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 3,
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : done / total,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: const AlwaysStoppedAnimation(L.blue),
                minHeight: 3,
              ),
            ),
          ),
          // Strip de métricas: Duração · Volume · Séries.
          Container(
            margin: const EdgeInsets.fromLTRB(0, 0, 0, 2),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: L.line, width: 0.6))),
            child: Row(
              children: [
                _summary(tr('Duração', 'Duration', 'Duración'), _durationLabel(startSeconds), blue: true),
                _summary(tr('Volume', 'Volume', 'Volumen'), store.volumeText(w.volume)),
                _summary(tr('Séries', 'Sets', 'Series'), '$done/$total'),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(0, 10, 0, _editing ? 8 : 120),
              children: [
                ...List.generate(w.exercises.length, (i) => _exerciseCard(store, i)),
                if (w.exercises.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                    child: Text(
                      tr(
                        'Nenhum exercício ainda.\nToque em “Adicionar exercício” para montar seu treino.',
                        'No exercises yet.\nTap “Add exercise” to build your workout.',
                        'Aún no hay ejercicios.\nToca “Añadir ejercicio” para armar tu entrenamiento.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: L.soft, height: 1.4),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: OutlinedButton.icon(
                    onPressed: () => _addExercise(store),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: L.ink,
                      side: const BorderSide(color: L.line),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: Text(
                      tr('Adicionar exercício', 'Add exercise', 'Añadir ejercicio'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _confirmDiscard(store),
                  child: Text(
                    tr('Descartar treino', 'Discard workout', 'Descartar entrenamiento'),
                    style: const TextStyle(color: L.soft, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          if (_editing) _pad(),
        ],
      ),
    );
  }

  int get startSeconds {
    final s = widget.store.activeStart;
    if (s == null) return 0;
    return DateTime.now().difference(s).inSeconds;
  }

  String _durationLabel(int s) {
    final m = s ~/ 60;
    final r = s % 60;
    if (m == 0) return '${r}s';
    return '${m}min ${r}s';
  }

  Widget _summary(String label, String value, {bool blue = false}) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: L.soft, fontWeight: FontWeight.w500)),
            const SizedBox(height: 3),
            Text(value,
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: blue ? L.blue : L.ink,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ],
        ),
      );

  Widget _headerChip(String label, IconData icon) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 13, color: L.faint),
          const SizedBox(width: 3),
          Text(label, style: T.tiny, maxLines: 1),
        ],
      ),
    );
  }

  Widget _exerciseThumb(String id) {
    final hit = catalogById(id);
    final url = hit?.image ?? '';
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(shape: BoxShape.circle, color: L.surfaceHigh, border: Border.all(color: L.line, width: 1)),
      clipBehavior: Clip.antiAlias,
      child: url.isEmpty
          ? const Icon(Icons.fitness_center_rounded, color: L.soft, size: 20)
          : Image.network(
              url,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              cacheWidth: 120,
              cacheHeight: 120,
              filterQuality: FilterQuality.low,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const Icon(Icons.fitness_center_rounded, color: L.soft, size: 20),
            ),
    );
  }

  Widget _exerciseCard(AppStore store, int i) {
    final ex = store.active!.exercises[i];
    final done = ex.doneSets;
    final unit = store.settings.weightUnitLabel;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: L.line.withValues(alpha: 0.55))),
        ),
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ex.name,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: L.blue),
                        ),
                        const SizedBox(height: 2),
                        Text(muscleName(ex.muscle), style: const TextStyle(fontSize: 12, color: L.faint)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _exerciseThumb(ex.id),
                  const SizedBox(width: 4),
                  TopIconButton(icon: Icons.more_vert_rounded, size: 20, onTap: () => _exerciseMenu(store, i)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _actionChip(
                    icon: Icons.timer_outlined,
                    label: ex.restSeconds == 0
                        ? tr('Descanso: --', 'Rest: --', 'Descanso: --')
                        : tr('Descanso: ${ex.restSeconds}s', 'Rest: ${ex.restSeconds}s', 'Descanso: ${ex.restSeconds}s'),
                    onTap: () => _openRestSheet(store, i),
                  ),
                  _actionChip(
                    icon: Icons.note_add_outlined,
                    label: tr('Nota', 'Note', 'Nota'),
                    onTap: () => _openNote(store, i),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('$done/${ex.sets.length}', style: const TextStyle(fontSize: 12, color: L.faint)),
                  ),
                ],
              ),
            ),
            if (ex.note != null && ex.note!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.sticky_note_2_outlined, size: 14, color: L.faint),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        ex.note!.trim(),
                        style: const TextStyle(fontSize: 12.5, color: L.soft, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 34,
                    child: Text(tr('SÉRIE', 'SET', 'SERIE'), style: T.tiny, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                  ),
                  Expanded(
                    flex: 5,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(tr('ANTERIOR', 'PREV.', 'ANTERIOR'), style: T.tiny, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  Expanded(flex: 4, child: _headerChip(unit.toUpperCase(), Icons.fitness_center_rounded)),
                  const SizedBox(width: 4),
                  Expanded(flex: 4, child: _headerChip(tr('REPS', 'REPS', 'REPS'), Icons.repeat_rounded)),
                  const SizedBox(width: 36, child: Icon(Icons.check_rounded, size: 15, color: L.faint)),
                ],
              ),
            ),
            ...List.generate(ex.sets.length, (j) => _setRow(store, i, j)),
            const SizedBox(height: 8),
            // "+ Adicionar série" — barra em largura total.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Material(
                color: L.surfaceHigh,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    store.addSet(i);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add_rounded, size: 18, color: L.soft),
                        const SizedBox(width: 6),
                        Text(
                          tr('Adicionar série', 'Add set', 'Añadir serie'),
                          style: const TextStyle(fontSize: 13.5, color: L.ink, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionChip({required IconData icon, required String label, required VoidCallback onTap}) {
    return Material(
      color: L.surfaceHigh,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: L.soft),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: L.ink, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------- tabela + teclado numérico

  Widget _setRow(AppStore store, int i, int j) {
    final ex = store.active!.exercises[i];
    final s = ex.sets[j];
    final prev = j < ex.previous.length ? ex.previous[j] : null;
    final unit = store.settings.weightUnitLabel;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 0),
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: s.done ? const Color(0xFF1B4B22) : Colors.transparent,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            // Selo do tipo: toque abre "Selecionar tipo de série".
            GestureDetector(
              onTap: () => _openTypeMenu(store, i, j),
              child: Container(
                width: 34,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: s.done ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  s.type == SetType.normal ? '${j + 1}' : s.type.tag,
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(s.type.hex)),
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.only(left: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    prev == null ? '—' : '${store.weightNumber(prev.$1)} $unit × ${prev.$2}',
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: 13,
                        color: s.done ? Colors.white.withValues(alpha: 0.55) : L.faint,
                        fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: _valueBox(i, j, _FieldKind.weight, store.weightNumber(s.kg),
                  _field == _Field(i, j, _FieldKind.weight), s.done, s.type == SetType.warmup),
            ),
            const SizedBox(width: 4),
            Expanded(
              flex: 4,
              child: _valueBox(i, j, _FieldKind.reps, '${s.reps}', _field == _Field(i, j, _FieldKind.reps),
                  s.done, s.type == SetType.warmup),
            ),
            SizedBox(
              width: 36,
              child: Center(
                child: GestureDetector(
                  onTap: () => _toggleSet(store, i, j),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      color: s.done ? L.positive : Colors.transparent,
                      border: Border.all(color: s.done ? L.positive : L.line, width: 1.5),
                    ),
                    child: s.done ? const Icon(Icons.check_rounded, size: 18, color: Color(0xFF06240B)) : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _valueBox(int i, int j, _FieldKind kind, String text, bool focused, bool done, bool warmup) {
    return GestureDetector(
      onTap: () => _openField(i, j, kind),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 44,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          // Concluída: sem caixa, texto branco direto sobre a faixa verde.
          color: focused ? Colors.white.withValues(alpha: 0.10) : done ? Colors.transparent : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: focused ? L.blue : done ? Colors.transparent : Colors.white.withValues(alpha: 0.10),
            width: focused ? 1.6 : 1,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              focused ? (_buffer.isEmpty ? '0' : _buffer) : text,
              maxLines: 1,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: warmup && !focused ? L.soft : L.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openField(int exIndex, int setIndex, _FieldKind kind) {
    final active = widget.store.active;
    if (active == null || exIndex < 0 || exIndex >= active.exercises.length) {
      _dismissPad();
      return;
    }
    final sets = active.exercises[exIndex].sets;
    if (setIndex < 0 || setIndex >= sets.length) {
      _dismissPad();
      return;
    }
    final s = sets[setIndex];
    HapticFeedback.selectionClick();
    numPadOpen.value = true;
    setState(() {
      _field = _Field(exIndex, setIndex, kind);
      _buffer = kind == _FieldKind.weight ? widget.store.weightNumber(s.kg) : '${s.reps}';
    });
  }

  /// carga → reps → próxima série (carga) → … → conclui a série.
  void _nextField() {
    final f = _field;
    if (f == null) return;
    if (f.kind == _FieldKind.weight) {
      _openField(f.exIndex, f.setIndex, _FieldKind.reps);
      return;
    }
    final active = widget.store.active;
    if (active == null || f.exIndex < 0 || f.exIndex >= active.exercises.length) {
      _dismissPad();
      return;
    }
    final ex = active.exercises[f.exIndex];
    if (f.setIndex < 0 || f.setIndex >= ex.sets.length) {
      _dismissPad();
      return;
    }
    if (f.setIndex + 1 < ex.sets.length) {
      _openField(f.exIndex, f.setIndex + 1, _FieldKind.weight);
    } else if (ex.sets[f.setIndex].done) {
      _dismissPad();
    } else {
      _toggleSet(widget.store, f.exIndex, f.setIndex);
    }
  }

  void _schedulePadCleanup() {
    if (_padCleanupScheduled) return;
    _padCleanupScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _padCleanupScheduled = false;
      if (!mounted) return;
      numPadOpen.value = false;
      if (_field != null || _buffer.isNotEmpty) {
        setState(() {
          _field = null;
          _buffer = '';
        });
      }
    });
  }

  /// Fecha o teclado sem alterar o estado da série.
  void _dismissPad() {
    if (numPadOpen.value) numPadOpen.value = false;
    if (_field == null && _buffer.isEmpty) return;
    if (!mounted) {
      _field = null;
      _buffer = '';
      return;
    }
    setState(() {
      _field = null;
      _buffer = '';
    });
  }

  /// Botão "Concluído" do teclado: confirma e marca a série atual como feita.
  void _completeCurrentAndClose() {
    final f = _field;
    final active = widget.store.active;
    if (f == null || active == null || f.exIndex >= active.exercises.length) {
      _dismissPad();
      return;
    }
    final sets = active.exercises[f.exIndex].sets;
    if (f.setIndex >= sets.length) {
      _dismissPad();
      return;
    }
    if (!sets[f.setIndex].done) {
      _toggleSet(widget.store, f.exIndex, f.setIndex);
    } else {
      _dismissPad();
    }
  }

  void _pressDigit(String d) {
    final kind = _field?.kind;
    if (kind == null) return;
    final decimal = decimalSeparator();
    if (d == ',' || d == '.') {
      if (kind != _FieldKind.weight || _buffer.contains(decimal)) return;
      d = decimal;
    } else if (!RegExp(r'^\d$').hasMatch(d)) {
      return;
    }
    var next = _buffer.isEmpty && d == decimal ? '0$decimal' : '$_buffer$d';
    if (next.startsWith('0') && next.length > 1 && next[1] != decimal) next = next.substring(1);
    if (next.length > 6) return;
    HapticFeedback.selectionClick();
    setState(() => _buffer = next);
    _commit();
  }

  void _backspace() {
    if (_buffer.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _buffer = _buffer.substring(0, _buffer.length - 1));
    _commit();
  }

  void _bump(int sign) {
    final f = _field;
    if (f == null) return;
    HapticFeedback.selectionClick();
    final lbMode = widget.store.settings.weightUnit == WeightUnit.lb;
    final step = f.kind == _FieldKind.weight ? (lbMode ? 5.0 : 2.5) : 1.0;
    final value = double.tryParse(_buffer.replaceAll(',', '.')) ?? 0;
    final next = value + step * sign;
    if (next < 0) return;
    setState(() => _buffer = f.kind == _FieldKind.weight ? kg(next) : '${next.toInt()}');
    _commit();
  }

  /// Grava o buffer direto no modelo (o campo fica aberto para editar).
  void _commit() {
    final f = _field;
    if (f == null) return;
    final active = widget.store.active;
    if (active == null) return;
    if (f.exIndex < 0 || f.exIndex >= active.exercises.length) return;
    if (f.setIndex < 0 || f.setIndex >= active.exercises[f.exIndex].sets.length) return;
    final value = _buffer.replaceAll(',', '.');
    if (value.isEmpty) {
      if (f.kind == _FieldKind.weight) {
        widget.store.editSet(f.exIndex, f.setIndex, kg: 0);
      } else {
        widget.store.editSet(f.exIndex, f.setIndex, reps: 0);
      }
      return;
    }
    if (f.kind == _FieldKind.weight) {
      final v = double.tryParse(value);
      // O campo digita na unidade exibida (kg ou lb); o modelo guarda em kg.
      if (v != null) {
        widget.store.editSet(f.exIndex, f.setIndex, kg: widget.store.settings.kgFromDisplay(v));
      }
    } else {
      final v = value.replaceAll(RegExp(r'\D'), '');
      if (v.isNotEmpty) widget.store.editSet(f.exIndex, f.setIndex, reps: int.parse(v));
    }
  }

  Widget _pad() {
    final f = _field;
    final active = widget.store.active;
    if (f == null ||
        active == null ||
        f.exIndex < 0 ||
        f.exIndex >= active.exercises.length ||
        f.setIndex < 0 ||
        f.setIndex >= active.exercises[f.exIndex].sets.length) {
      return const SizedBox.shrink();
    }
    final ex = active.exercises[f.exIndex];
    final isWeight = f.kind == _FieldKind.weight;
    final unit = widget.store.settings.weightUnitLabel;
    return NumPad(
      title: isWeight
          ? tr('Carga ($unit)', 'Load ($unit)', 'Carga ($unit)')
          : tr('Repetições', 'Reps', 'Repeticiones'),
      subtitle: tr(
        '${ex.name} · série ${f.setIndex + 1} de ${ex.sets.length}',
        '${ex.name} · set ${f.setIndex + 1} of ${ex.sets.length}',
        '${ex.name} · serie ${f.setIndex + 1} de ${ex.sets.length}',
      ),
      allowDecimal: isWeight,
      onDigit: _pressDigit,
      onBackspace: _backspace,
      onSign: _bump,
      onNext: _nextField,
      onDone: _completeCurrentAndClose,
    );
  }

  Future<void> _openRestSheet(AppStore store, int exIndex) async {
    HapticFeedback.selectionClick();
    final active = store.active;
    if (active == null || exIndex >= active.exercises.length) return;
    final ex = active.exercises[exIndex];
    final result = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (_) => RestTimerSheet(exerciseName: ex.name, current: ex.restSeconds),
    );
    if (result == null || !mounted) return;
    final current = store.active;
    if (current == null || exIndex >= current.exercises.length) return;
    store.setRestSeconds(exIndex, result);
  }

  Future<void> _openNote(AppStore store, int exIndex) async {
    final active = store.active;
    if (active == null || exIndex >= active.exercises.length) return;
    final ex = active.exercises[exIndex];
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(title: ex.name, initial: ex.note ?? ''),
    );
    if (note == null || !mounted) return;
    final current = store.active;
    if (current == null || exIndex >= current.exercises.length) return;
    store.setNote(exIndex, note);
  }

  Future<void> _addExercise(AppStore store) async {
    final picked = await Navigator.of(context).push<List<CatalogExercise>>(
      MaterialPageRoute(builder: (_) => const ExercisePickerScreen()),
    );
    if (picked == null || picked.isEmpty) return;
    final defaultSets = store.settings.defaultSets.clamp(1, 10);
    for (final e in picked) {
      store.addExercise(id: e.id, name: e.name, muscle: e.muscle, sets: defaultSets);
    }
  }

  Future<void> _openTypeMenu(AppStore store, int exIndex, int setIndex) async {
    HapticFeedback.selectionClick();
    final active = store.active;
    if (active == null || exIndex >= active.exercises.length) return;
    final ex = active.exercises[exIndex];
    if (setIndex >= ex.sets.length) return;
    final result = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      builder: (_) => SetTypeSheet(current: ex.sets[setIndex].type, canRemove: ex.sets.length > 1),
    );
    if (result == null || !mounted) return;
    final current = store.active;
    if (current == null || exIndex >= current.exercises.length) return;
    if (result == 'remove') {
      _dismissPad();
      store.removeSet(exIndex, setIndex);
    } else if (result is SetType) {
      if (setIndex >= current.exercises[exIndex].sets.length) return;
      store.setSetType(exIndex, setIndex, result);
    }
  }

  void _exerciseMenu(AppStore store, int exIndex) {
    final active = store.active;
    if (active == null || exIndex >= active.exercises.length) return;
    final ex = active.exercises[exIndex];
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(alignment: Alignment.centerLeft, child: Text(ex.name, style: T.headline)),
            ),
            ListTile(
              leading: const Icon(Icons.add_rounded),
              title: Text(tr('Adicionar série', 'Add set', 'Añadir serie')),
              onTap: () {
                Navigator.pop(ctx);
                store.addSet(exIndex);
              },
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text(tr('Pular descanso', 'Skip rest', 'Saltar descanso')),
              onTap: () {
                Navigator.pop(ctx);
                store.skipRest();
              },
            ),
            ListTile(
              leading: const Icon(Icons.emoji_events_outlined),
              title: Text(
                tr(
                  'Melhor carga: ${store.weightText(store.bests[ex.id] ?? 0)}',
                  'Best load: ${store.weightText(store.bests[ex.id] ?? 0)}',
                  'Mejor carga: ${store.weightText(store.bests[ex.id] ?? 0)}',
                ),
              ),
              subtitle: Text(
                tr(
                  '${ex.previous.length} séries na última vez',
                  '${ex.previous.length} sets last time',
                  '${ex.previous.length} series la última vez',
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: L.danger),
              title: Text(tr('Remover exercício', 'Remove exercise', 'Quitar ejercicio'),
                  style: const TextStyle(color: L.danger)),
              onTap: () {
                Navigator.pop(ctx);
                _dismissPad();
                store.removeExercise(exIndex);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _toggleSet(AppStore store, int exIndex, int setIndex) {
    HapticFeedback.mediumImpact();
    final active = store.active;
    if (active == null || exIndex >= active.exercises.length) {
      _dismissPad();
      return;
    }
    if (setIndex >= active.exercises[exIndex].sets.length) {
      _dismissPad();
      return;
    }
    final isPr = store.toggleSet(exIndex, setIndex);
    _dismissPad();
    if (!isPr || !mounted) return;
    final updated = store.active;
    if (updated == null || exIndex >= updated.exercises.length) return;
    final sets = updated.exercises[exIndex].sets;
    if (setIndex >= sets.length) return;
    final s = sets[setIndex];
    final weight = store.weightText(s.kg);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(tr('Novo recorde: $weight 🏆', 'New personal record: $weight 🏆', '¡Nuevo récord personal: $weight! 🏆')),
        duration: const Duration(seconds: 2),
      ));
  }

  void _showWorkoutTimer(AppStore store) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => WorkoutClockSheet(store: store),
    );
  }

  void _finish(AppStore store) {
    final w = store.active!;
    final done = w.exercises.fold(0, (a, e) => a + e.doneSets);
    final logged = w.exercises.where((e) => e.doneSets > 0).length;
    final doneLabel = tr(
      '$done ${done == 1 ? 'série' : 'séries'}',
      '$done ${done == 1 ? 'set' : 'sets'}',
      '$done ${done == 1 ? 'serie' : 'series'}',
    );
    final loggedLabel = tr(
      '$logged ${logged == 1 ? 'exercício' : 'exercícios'}',
      '$logged ${logged == 1 ? 'exercise' : 'exercises'}',
      '$logged ${logged == 1 ? 'ejercicio' : 'ejercicios'}',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr('Finalizar treino?', 'Finish workout?', '¿Finalizar entrenamiento?'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          '$doneLabel · ${store.volumeText(w.volume)}\n$loggedLabel',
          style: const TextStyle(color: L.soft, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Continuar', 'Continue', 'Continuar'), style: const TextStyle(color: L.soft)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _dismissPad();
              final prs = List<String>.from(store.sessionPrs);
              final done = store.finishWorkout();
              HapticFeedback.mediumImpact();
              widget.onGoHome?.call();
              if (done != null) {
                if (!mounted) return;
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SummaryScreen(workout: done, prs: prs, store: store),
                ));
              } else if (mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                    content: Text(tr(
                      'Nenhuma série concluída — treino descartado.',
                      'No completed sets — workout discarded.',
                      'Ninguna serie completada — entrenamiento descartado.',
                    )),
                  ));
              }
            },
            child: Text(tr('Finalizar', 'Finish', 'Finalizar'), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _confirmDiscard(AppStore store) {
    if (!store.settings.confirmDiscard) {
      _dismissPad();
      store.discardWorkout();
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
              _dismissPad();
              store.discardWorkout();
            },
            child: Text(tr('Descartar', 'Discard', 'Descartar'),
                style: const TextStyle(color: L.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _QuickWorkoutNameDialog extends StatefulWidget {
  const _QuickWorkoutNameDialog();
  @override
  State<_QuickWorkoutNameDialog> createState() => _QuickWorkoutNameDialogState();
}

class _QuickWorkoutNameDialogState extends State<_QuickWorkoutNameDialog> {
  final _c = TextEditingController();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: L.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(tr('Nome do treino', 'Workout name', 'Nombre del entrenamiento'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      content: TextField(
        controller: _c,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: tr('Ex.: Treino de peito', 'E.g. Chest workout', 'Ej.: Entrenamiento de pecho'),
          hintStyle: const TextStyle(color: L.faint),
        ),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar', 'Cancel', 'Cancelar'), style: const TextStyle(color: L.soft))),
        TextButton(onPressed: () => Navigator.pop(context, _c.text.trim().isEmpty ? tr('Meu treino', 'My workout', 'Mi entrenamiento') : _c.text.trim()),
            child: Text(tr('Iniciar', 'Start', 'Iniciar'), style: const TextStyle(fontWeight: FontWeight.w700))),
      ],
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.title, required this.initial});
  final String title;
  final String initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: L.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        maxLength: 200,
        decoration: InputDecoration(
          hintText: tr('Anotações do exercício…', 'Exercise notes…', 'Notas del ejercicio…'),
          hintStyle: const TextStyle(color: L.faint),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Cancelar', 'Cancel', 'Cancelar'), style: const TextStyle(color: L.soft)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(tr('Salvar', 'Save', 'Guardar'), style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}


enum _FieldKind { weight, reps }

class _Field {
  const _Field(this.exIndex, this.setIndex, this.kind);
  final int exIndex;
  final int setIndex;
  final _FieldKind kind;

  @override
  bool operator ==(Object other) =>
      other is _Field && other.exIndex == exIndex && other.setIndex == setIndex && other.kind == kind;

  @override
  int get hashCode => Object.hash(exIndex, setIndex, kind);
}
