import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../theme.dart';

/// Bottom sheet "Timer de descanso" — escolha do descanso por exercício.
/// Opções: desativado + durações em segundos.
class RestTimerSheet extends StatefulWidget {
  const RestTimerSheet({super.key, required this.exerciseName, required this.current});
  final String exerciseName;
  final int current;

  @override
  State<RestTimerSheet> createState() => _RestTimerSheetState();
}

class _RestTimerSheetState extends State<RestTimerSheet> {
  late int _selected = widget.current >= 0 ? widget.current : 0;

  List<int> get _options {
    final values = <int>{0, 30, 60, 90, 120, 180, 240};
    if (_selected > 0) values.add(_selected);
    return values.toList()..sort();
  }

  String _label(int s) {
    if (s == 0) return tr('desativado', 'off', 'desactivado');
    if (s >= 60) {
      final m = s ~/ 60;
      final r = s % 60;
      return r == 0 ? '${m}min' : '${m}min ${r}s';
    }
    return '${s}s';
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 16),
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                tr('Timer de descanso', 'Rest timer', 'Temporizador de descanso'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3),
              ),
              const SizedBox(height: 3),
              Text(
                widget.exerciseName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: L.soft),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(color: L.surface, borderRadius: BorderRadius.circular(16)),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final s in _options)
                  InkWell(
                    onTap: () => setState(() => _selected = s),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _label(s),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: _selected == s ? FontWeight.w700 : FontWeight.w500,
                                color: _selected == s ? L.ink : L.soft,
                              ),
                            ),
                          ),
                          if (_selected == s)
                            const Icon(Icons.check_rounded, size: 20, color: L.ink)
                          else
                            const SizedBox(width: 20),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, _selected),
              style: FilledButton.styleFrom(
                backgroundColor: L.blue,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                tr('Concluído', 'Done', 'Listo'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}