import 'package:material_ui/material_ui.dart';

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
  static const _options = <int>[0, 30, 60, 90, 120, 180, 240];

  late int _selected = _options.contains(widget.current) ? widget.current : 90;

  String _label(int s) => s == 0 ? 'desativado' : (s >= 60 ? '${s ~/ 60}min${s % 60 == 0 ? '' : ' ${s % 60}s'}' : '${s}s');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).padding.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text('Timer de descanso', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                    const SizedBox(height: 3),
                    Text(
                      widget.exerciseName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, color: L.soft),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.tune_rounded, size: 22, color: L.soft),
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
              child: const Text('Concluído', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}