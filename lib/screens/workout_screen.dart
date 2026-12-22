import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../models.dart';
import '../numpad_state.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import '../widgets/num_pad.dart';
import '../widgets/rest_timer_sheet.dart';
import '../widgets/set_type_sheet.dart';
import '../widgets/workout_clock_sheet.dart';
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
          _field = null;
          return _startView(store);
        }
        return _activeView(store);
      },
    );
  }

  // ------------------------------------------------------------------ início

  Widget _startView(AppStore store) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const Text('Treino', style: T.display),
        const SizedBox(height: 6),
        const Text('Escolha o treino de hoje', style: TextStyle(fontSize: 14.5, color: L.soft)),
        const SizedBox(height: 24),
        ...templates.map(
          (t) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SurfaceCard(
              padding: const EdgeInsets.all(18),
              onTap: () {
                HapticFeedback.mediumImpact();
                store.startWorkout(t);
              },
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: L.ink,
                      borderRadius: BorderRadius.circular(12),
                    ),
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
                        Text(t.name, style: T.headline),
                        const SizedBox(height: 3),
                        Text(t.subtitle, style: const TextStyle(fontSize: 13, color: L.soft)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: L.faint),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => store.startWorkout(templates.first),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            foregroundColor: L.ink,
            side: const BorderSide(color: L.line),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Treino livre', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 30),
        const SectionTitle('Últimos treinos'),
        const SizedBox(height: 10),
        ...store.history.take(3).map(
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
                          Text('${shortDate(w.date)} · ${w.minutes} min · ${volume(w.volume)}',
                              style: const TextStyle(fontSize: 12.5, color: L.soft)),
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

  // --------------------------------------------------------------- em treino

  Widget _activeView(AppStore store) {
    final w = store.active!;
    final done = w.exercises.fold(0, (a, e) => a + e.doneSets);
    final total = w.exercises.fold(0, (a, e) => a + e.sets.length);

    // Com o teclado numérico aberto, o botão voltar só fecha o teclado.
    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closePad();
      },
      child: Column(
      children: [
        // Top bar estilo Hevy: ⌄ Treino · relógio · Concluir.
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 14, 6),
          child: Row(
            children: [
              IconButton(
                onPressed: widget.onCollapse,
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
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                  decoration: BoxDecoration(color: L.blue, borderRadius: BorderRadius.circular(16)),
                  child: const Text('Concluir',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.2)),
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
              _summary('Duração', _durationLabel(startSeconds), blue: true),
              _summary('Volume', volume(w.volume)),
              _summary('Séries', '$done/$total'),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(0, 10, 0, _editing ? 8 : 20),
            children: [
              ...List.generate(w.exercises.length, (i) => _exerciseCard(store, i)),
              TextButton(
                onPressed: () => _confirmDiscard(store),
                child: const Text('Descartar treino', style: TextStyle(color: L.soft, fontWeight: FontWeight.w600)),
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

  static IconData _iconFor(String muscle) => switch (muscle) {
        'Peito' => Icons.accessibility_new_rounded,
        'Costas' => Icons.rowing_rounded,
        'Ombro' => Icons.sports_gymnastics_rounded,
        'Bíceps' => Icons.front_hand_rounded,
        'Tríceps' => Icons.back_hand_rounded,
        'Quadríceps' => Icons.directions_run_rounded,
        'Posterior' => Icons.airline_seat_legroom_extra_rounded,
        'Panturrilha' => Icons.directions_walk_rounded,
        _ => Icons.fitness_center_rounded,
      };

  Widget _headerChip(String label, IconData icon) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 13, color: L.faint),
        const SizedBox(width: 3),
        Text(label, style: T.tiny),
      ],
    );
  }

  Widget _exerciseCard(AppStore store, int i) {
    final ex = store.active!.exercises[i];
    final done = ex.doneSets;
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
                        Text(ex.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: L.blue)),
                        const SizedBox(height: 2),
                        Text(ex.muscle, style: const TextStyle(fontSize: 12, color: L.faint)),
                      ],
                    ),
                  ),
                  TopIconButton(icon: Icons.more_vert_rounded, size: 20, onTap: () => _exerciseMenu(store, i)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _actionChip(
                    icon: Icons.timer_outlined,
                    label: ex.restSeconds == 0 ? 'Descanso: --' : 'Descanso: ${ex.restSeconds}s',
                    onTap: () => _openRestSheet(store, i),
                  ),
                  const SizedBox(width: 10),
                  _actionChip(
                    icon: Icons.note_add_outlined,
                    label: 'Nota',
                    onTap: () => _openNote(store, i),
                  ),
                  const Spacer(),
                  Text('$done/${ex.sets.length}', style: const TextStyle(fontSize: 12, color: L.faint)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const SizedBox(width: 50, child: Padding(padding: EdgeInsets.only(left: 16), child: Text('SÉRIE', style: T.tiny))),
                  const Expanded(
                    flex: 5,
                    child: Padding(padding: EdgeInsets.only(left: 6), child: Text('ANTERIOR', style: T.tiny)),
                  ),
                  Expanded(flex: 4, child: _headerChip('KG', Icons.fitness_center_rounded)),
                  const SizedBox(width: 6),
                  Expanded(flex: 4, child: _headerChip('REPS', Icons.repeat_rounded)),
                  const SizedBox(width: 52, child: Icon(Icons.check_rounded, size: 15, color: L.faint)),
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
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 13),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_rounded, size: 18, color: L.soft),
                        SizedBox(width: 6),
                        Text('Adicionar série', style: TextStyle(fontSize: 13.5, color: L.ink, fontWeight: FontWeight.w600)),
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
              Text(label, style: const TextStyle(fontSize: 12.5, color: L.ink, fontWeight: FontWeight.w600)),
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
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 0),
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: s.done ? const Color(0xFF1B4B22) : Colors.transparent,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
          // Selo do tipo: toque abre "Selecionar tipo de série".
          GestureDetector(
            onTap: () => _openTypeMenu(store, i, j),
            child: Container(
              width: 30,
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
              child: Text(
                prev == null ? '—' : '${kg(prev.$1)}kg × ${prev.$2}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13,
                    color: s.done ? Colors.white.withValues(alpha: 0.55) : L.faint,
                    fontWeight: FontWeight.w500),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: _valueBox(i, j, _FieldKind.kg, kg(s.kg), _field == _Field(i, j, _FieldKind.kg), s.done, s.type == SetType.warmup),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 4,
            child: _valueBox(i, j, _FieldKind.reps, '${s.reps}', _field == _Field(i, j, _FieldKind.reps), s.done, s.type == SetType.warmup),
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
    );
  }

  void _openField(int exIndex, int setIndex, _FieldKind kind) {
    final s = widget.store.active!.exercises[exIndex].sets[setIndex];
    HapticFeedback.selectionClick();
    numPadOpen.value = true;
    setState(() {
      _field = _Field(exIndex, setIndex, kind);
      _buffer = kind == _FieldKind.kg ? kg(s.kg) : '${s.reps}';
    });
  }

  /// kg → reps → próxima série (kg) → … → conclui a série.
  void _nextField() {
    final f = _field;
    if (f == null) return;
    if (f.kind == _FieldKind.kg) {
      _openField(f.exIndex, f.setIndex, _FieldKind.reps);
      return;
    }
    final ex = widget.store.active!.exercises[f.exIndex];
    if (f.setIndex + 1 < ex.sets.length) {
      _openField(f.exIndex, f.setIndex + 1, _FieldKind.kg);
    } else {
      _toggleSet(widget.store, f.exIndex, f.setIndex);
    }
  }

  void _closePad() {
    numPadOpen.value = false;
    final f = _field;
    if (f == null) return;
    // Fecha marcando a série atual como concluída.
    final ex = widget.store.active!.exercises[f.exIndex];
    if (!ex.sets[f.setIndex].done) _toggleSet(widget.store, f.exIndex, f.setIndex);
    setState(() {
      _field = null;
      _buffer = '';
    });
  }

  void _pressDigit(String d) {
    if (d == ',' && _field?.kind == _FieldKind.reps) return;
    var next = '$_buffer$d';
    if (next.startsWith('0') && next.length > 1 && next[1] != ',') next = next.substring(1);
    if (next.length > 6) return;
    HapticFeedback.selectionClick();
    setState(() => _buffer = next);
    _commit();
  }

  void _backspace() {
    HapticFeedback.selectionClick();
    setState(() => _buffer = _buffer.isEmpty ? '' : _buffer.substring(0, _buffer.length - 1));
    _commit();
  }

  void _bump(int sign) {
    final f = _field;
    if (f == null) return;
    HapticFeedback.selectionClick();
    final step = f.kind == _FieldKind.kg ? 2.5 : 1;
    final value = double.tryParse(_buffer.replaceAll(',', '.')) ?? 0;
    final next = value + step * sign;
    if (next < 0) return;
    setState(() => _buffer = f.kind == _FieldKind.kg ? kg(next) : '${next.toInt()}');
    _commit();
  }

  /// Grava o buffer direto no modelo (o campo fica aberto para editar).
  void _commit() {
    final f = _field;
    if (f == null) return;
    final value = _buffer.replaceAll(',', '.');
    if (value.isEmpty) return;
    if (f.kind == _FieldKind.kg) {
      final v = double.tryParse(value);
      if (v != null) widget.store.editSet(f.exIndex, f.setIndex, kg: v);
    } else {
      final v = value.replaceAll(RegExp(r'\D'), '');
      if (v.isNotEmpty) widget.store.editSet(f.exIndex, f.setIndex, reps: int.parse(v));
    }
  }

  Widget _pad() {
    final f = _field!;
    final ex = widget.store.active!.exercises[f.exIndex];
    final isKg = f.kind == _FieldKind.kg;
    return NumPad(
      title: isKg ? 'Carga (kg)' : 'Repetições',
      subtitle: '${ex.name} · série ${f.setIndex + 1} de ${ex.sets.length}',
      allowDecimal: isKg,
      onDigit: _pressDigit,
      onBackspace: _backspace,
      onSign: _bump,
      onNext: _nextField,
      onDone: _closePad,
    );
  }

  Future<void> _openRestSheet(AppStore store, int exIndex) async {
    HapticFeedback.selectionClick();
    final ex = store.active!.exercises[exIndex];
    final result = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (_) => RestTimerSheet(exerciseName: ex.name, current: ex.restSeconds),
    );
    if (result != null) store.setRestSeconds(exIndex, result);
  }

  Future<void> _openNote(AppStore store, int exIndex) async {
    final ex = store.active!.exercises[exIndex];
    final controller = TextEditingController(text: ex.note ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(ex.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          maxLength: 200,
          decoration: const InputDecoration(
            hintText: 'Anotações do exercício…',
            hintStyle: TextStyle(color: L.faint),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar', style: TextStyle(color: L.soft))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salvar', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (saved == true) store.setNote(exIndex, controller.text.trim());
  }

  Future<void> _openTypeMenu(AppStore store, int exIndex, int setIndex) async {
    HapticFeedback.selectionClick();
    final ex = store.active!.exercises[exIndex];
    final result = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      builder: (_) => SetTypeSheet(current: ex.sets[setIndex].type, canRemove: ex.sets.length > 1),
    );
    if (result == null) return;
    if (result == 'remove') {
      store.removeSet(exIndex, setIndex);
      _closePad();
    } else if (result is SetType) {
      store.setSetType(exIndex, setIndex, result);
    }
  }

  void _exerciseMenu(AppStore store, int exIndex) {
    final ex = store.active!.exercises[exIndex];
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
              title: const Text('Adicionar série'),
              onTap: () {
                Navigator.pop(ctx);
                store.addSet(exIndex);
              },
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Reiniciar descanso'),
              onTap: () {
                Navigator.pop(ctx);
                store.skipRest();
              },
            ),
            ListTile(
              leading: const Icon(Icons.emoji_events_outlined),
              title: Text('Melhor carga: ${kg(store.bests[ex.id] ?? 0)} kg'),
              subtitle: Text('${ex.previous.length} séries na última vez'),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleSet(AppStore store, int exIndex, int setIndex) {
    HapticFeedback.mediumImpact();
    final isPr = store.toggleSet(exIndex, setIndex);
    _closePad();
    if (!isPr || !mounted) return;
    final s = store.active!.exercises[exIndex].sets[setIndex];
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Novo recorde: ${kg(s.kg)} kg 🏆'),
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
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Finalizar treino?'),
        content: Text('$done ${done == 1 ? 'série' : 'séries'} · ${volume(w.volume)}\n'
            '$logged ${logged == 1 ? 'exercício' : 'exercícios'}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Continuar', style: TextStyle(color: L.soft))),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              final prs = List<String>.from(store.sessionPrs);
              final done = store.finishWorkout();
              HapticFeedback.mediumImpact();
              widget.onGoHome?.call();
              if (done != null) {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SummaryScreen(workout: done, prs: prs),
                ));
              }
            },
            child: const Text('Finalizar', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _confirmDiscard(AppStore store) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Descartar treino?'),
        content: const Text('As séries registradas serão perdidas.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Voltar', style: TextStyle(color: L.soft))),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              store.discardWorkout();
            },
            child: const Text('Descartar', style: TextStyle(color: L.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

enum _FieldKind { kg, reps }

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

