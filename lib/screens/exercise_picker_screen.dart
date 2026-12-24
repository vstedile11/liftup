import 'package:material_ui/material_ui.dart';

import '../exercise_catalog.dart';
import '../i18n.dart';
import '../models.dart';
import '../theme.dart';

/// Tela de seleção de exercícios do catálogo (com imagem e filtro por grupo).
class ExercisePickerScreen extends StatefulWidget {
  const ExercisePickerScreen({super.key, this.initialMuscle});
  final String? initialMuscle;

  @override
  State<ExercisePickerScreen> createState() => _ExercisePickerScreenState();
}

class _ExercisePickerScreenState extends State<ExercisePickerScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _muscle; // null = todos
  final Set<String> _selected = {};
  final List<CatalogExercise> _picked = [];
  List<CatalogExercise> _filtered = exerciseCatalog;

  @override
  void initState() {
    super.initState();
    _muscle = widget.initialMuscle;
    _applyFilter();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _applyFilter() {
    final q = _query.trim().toLowerCase();
    _filtered = exerciseCatalog.where((e) {
      if (_muscle != null && e.muscle != _muscle) return false;
      if (q.isEmpty) return true;
      final hay = '${e.namePt} ${e.nameEn} ${e.nameEs} ${e.muscle}'.toLowerCase();
      return hay.contains(q);
    }).toList(growable: false);
  }

  void _toggle(CatalogExercise e) {
    setState(() {
      if (_selected.remove(e.id)) {
        _picked.removeWhere((x) => x.id == e.id);
      } else {
        _selected.add(e.id);
        _picked.add(e);
      }
    });
  }

  Future<void> _createCustom() async {
    final result = await showDialog<CatalogExercise>(
      context: context,
      builder: (_) => const _CustomExerciseDialog(),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (_selected.add(result.id)) _picked.add(result);
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    final groups = muscleGroups;
    return Scaffold(
      backgroundColor: L.bg,
      appBar: AppBar(
        backgroundColor: L.bg,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(tr('Adicionar exercício', 'Add exercise', 'Añadir ejercicio'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: _createCustom,
            child: Text(tr('Personalizado', 'Custom', 'Personalizado'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() { _query = v; _applyFilter(); }),
              decoration: InputDecoration(
                hintText: tr('Buscar exercício...', 'Search exercise...', 'Buscar ejercicio...'),
                hintStyle: const TextStyle(color: L.faint),
                prefixIcon: const Icon(Icons.search_rounded, color: L.soft, size: 20),
                filled: true,
                fillColor: L.surfaceHigh,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _chip(null, tr('Todos', 'All', 'Todos')),
                ...groups.map((g) => _chip(g, muscleGroupLabel(g))),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  tr('${items.length} exercícios', '${items.length} exercises', '${items.length} ejercicios'),
                  style: const TextStyle(fontSize: 12.5, color: L.soft),
                ),
                const Spacer(),
                Text(
                  tr('Toque para selecionar', 'Tap to select', 'Toca para seleccionar'),
                  style: const TextStyle(fontSize: 12, color: L.faint),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(tr('Nenhum exercício encontrado.', 'No exercise found.', 'No se encontró ningún ejercicio.'),
                        style: const TextStyle(color: L.soft)),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
                    itemCount: items.length,
                    itemBuilder: (_, i) => RepaintBoundary(child: _tile(items[i])),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: _selected.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context, List<CatalogExercise>.from(_picked)),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(
                    tr('Adicionar ${_selected.length} ${_selected.length == 1 ? 'exercício' : 'exercícios'}',
                       'Add ${_selected.length} ${_selected.length == 1 ? 'exercise' : 'exercises'}',
                       'Añadir ${_selected.length} ${_selected.length == 1 ? 'ejercicio' : 'ejercicios'}'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _chip(String? value, String label) {
    final sel = _muscle == value;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: () => setState(() { _muscle = value; _applyFilter(); }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: sel ? L.ink : L.surfaceHigh,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sel ? L.bg : L.soft)),
        ),
      ),
    );
  }

  Widget _tile(CatalogExercise e) {
    final sel = _selected.contains(e.id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: sel ? const Color(0xFF1A2A1E) : L.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _toggle(e),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _thumb(e),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                      const SizedBox(height: 4),
                      Text(
                        '${muscleName(e.muscle)}${e.equipment.isNotEmpty ? ' · ${equipmentLabel(e.equipment)}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: L.soft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: sel ? L.positive : Colors.transparent,
                    border: Border.all(color: sel ? L.positive : L.faint, width: 1.6),
                  ),
                  child: sel ? const Icon(Icons.check_rounded, size: 18, color: Color(0xFF06240B)) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _thumb(CatalogExercise e) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 62,
        height: 62,
        color: L.surfaceHigh,
        child: e.image.isEmpty
            ? const Icon(Icons.fitness_center_rounded, color: L.soft, size: 26)
            : Image.network(
                e.image,
                width: 62,
                height: 62,
                fit: BoxFit.cover,
                cacheWidth: 160,
                cacheHeight: 160,
                filterQuality: FilterQuality.low,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const Icon(Icons.fitness_center_rounded, color: L.soft, size: 26),
              ),
      ),
    );
  }
}

class _CustomExerciseDialog extends StatefulWidget {
  const _CustomExerciseDialog();
  @override
  State<_CustomExerciseDialog> createState() => _CustomExerciseDialogState();
}

class _CustomExerciseDialogState extends State<_CustomExerciseDialog> {
  final _name = TextEditingController();
  String _muscle = 'Peito';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final id = 'custom:${name.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}';
    Navigator.pop(
      context,
      CatalogExercise(id: id, namePt: name, nameEn: name, nameEs: name, muscle: _muscle),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: L.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(tr('Exercício personalizado', 'Custom exercise', 'Ejercicio personalizado'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: tr('Nome do exercício', 'Exercise name', 'Nombre del ejercicio'),
              hintStyle: const TextStyle(color: L.faint),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _muscle,
            dropdownColor: L.surfaceHigh,
            decoration: InputDecoration(
              labelText: tr('Grupo muscular', 'Muscle group', 'Grupo muscular'),
              labelStyle: const TextStyle(color: L.soft),
            ),
            items: [...muscleGroups, 'Geral']
                .map((m) => DropdownMenuItem(value: m, child: Text(muscleGroupLabel(m))))
                .toList(),
            onChanged: (v) => setState(() => _muscle = v ?? 'Peito'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar', 'Cancel', 'Cancelar'), style: const TextStyle(color: L.soft))),
        TextButton(onPressed: _submit, child: Text(tr('Adicionar', 'Add', 'Añadir'), style: const TextStyle(fontWeight: FontWeight.w700))),
      ],
    );
  }
}
