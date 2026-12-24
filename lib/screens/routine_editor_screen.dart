import 'package:material_ui/material_ui.dart';

import '../exercise_catalog.dart';
import '../i18n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'exercise_picker_screen.dart';

class RoutineEditorScreen extends StatefulWidget {
  const RoutineEditorScreen({super.key, required this.store, this.routine});
  final AppStore store;
  final Routine? routine; // null = criar

  @override
  State<RoutineEditorScreen> createState() => _RoutineEditorScreenState();
}

class _RoutineEditorScreenState extends State<RoutineEditorScreen> {
  late final TextEditingController _name;
  late final List<RoutineExercise> _exercises;
  late final String _id;

  @override
  void initState() {
    super.initState();
    final r = widget.routine;
    _id = r?.id ?? 'r${DateTime.now().millisecondsSinceEpoch}';
    _name = TextEditingController(text: r?.name ?? '');
    _exercises = r?.exercises.map((e) => e.copy()).toList() ?? [];
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _addExercises() async {
    final picked = await Navigator.of(context).push<List<CatalogExercise>>(
      MaterialPageRoute(builder: (_) => const ExercisePickerScreen()),
    );
    if (picked == null || picked.isEmpty) return;
    final defSets = widget.store.settings.defaultSets.clamp(1, 10);
    setState(() {
      for (final e in picked) {
        _exercises.add(RoutineExercise(id: e.id, name: e.name, muscle: e.muscle, sets: defSets, reps: 10, kg: 0));
      }
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr('Dê um nome ao treino.', 'Give the workout a name.', 'Ponle un nombre al entrenamiento.')),
      ));
      return;
    }
    if (_exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr('Adicione pelo menos um exercício.', 'Add at least one exercise.', 'Añade al menos un ejercicio.')),
      ));
      return;
    }
    widget.store.saveRoutine(Routine(id: _id, name: name, exercises: _exercises));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.routine != null;
    return Scaffold(
      backgroundColor: L.bg,
      appBar: AppBar(
        backgroundColor: L.bg,
        title: Text(isEdit ? tr('Editar treino', 'Edit workout', 'Editar entrenamiento') : tr('Criar treino', 'Create workout', 'Crear entrenamiento'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: [
          TextButton(onPressed: _save, child: Text(tr('Salvar', 'Save', 'Guardar'), style: const TextStyle(fontWeight: FontWeight.w700))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: tr('Nome do treino', 'Workout name', 'Nombre del entrenamiento'),
              labelStyle: const TextStyle(color: L.soft),
              hintText: tr('Ex.: Peito e tríceps', 'E.g. Chest and triceps', 'Ej.: Pecho y tríceps'),
              hintStyle: const TextStyle(color: L.faint),
              filled: true,
              fillColor: L.surfaceHigh,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 22),
          SectionTitle(tr('Exercícios', 'Exercises', 'Ejercicios'), trailing: Text('${_exercises.length}', style: const TextStyle(color: L.soft, fontWeight: FontWeight.w600))),
          const SizedBox(height: 10),
          if (_exercises.isEmpty)
            SurfaceCard(
              padding: const EdgeInsets.all(18),
              child: Text(
                tr('Nenhum exercício. Toque em "Adicionar exercício" para montar o treino.',
                   'No exercises. Tap "Add exercise" to build the workout.',
                   'Sin ejercicios. Toca "Añadir ejercicio" para armar el entrenamiento.'),
                style: const TextStyle(color: L.soft, height: 1.4),
              ),
            )
          else
            ...List.generate(_exercises.length, (i) => _exerciseRow(i)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _addExercises,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              foregroundColor: L.ink,
              side: const BorderSide(color: L.line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Adicionar exercício', 'Add exercise', 'Añadir ejercicio'), style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _exerciseRow(int i) {
    final e = _exercises[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: L.surfaceHigh, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700, color: L.soft)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                  const SizedBox(height: 2),
                  Text('${muscleName(e.muscle)} · ${e.sets} ${tr('séries', 'sets', 'series')}', style: const TextStyle(fontSize: 12.5, color: L.soft)),
                ],
              ),
            ),
            IconButton(
              onPressed: () => setState(() => _exercises.removeAt(i)),
              icon: const Icon(Icons.remove_circle_outline_rounded, color: L.danger),
              tooltip: tr('Remover', 'Remove', 'Quitar'),
            ),
          ],
        ),
      ),
    );
  }
}
