import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../theme.dart';

/// Teclado numérico embutido do Liftup (estilo Hevy): teclado próprio em vez
/// do do sistema, para os campos da tabela continuarem visíveis enquanto digita.
///
/// Layout (5 colunas):
///   ⌨  1  2  3  ⌫
///   4  5  6  −  →
///   7  8  9  +  (vazio)
///     0        ,  (vazio)
class NumPad extends StatelessWidget {
  const NumPad({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onDigit,
    required this.onBackspace,
    required this.onNext,
    required this.onDone,
    required this.onSign,
    this.allowDecimal = false,
  });

  final String title;
  final String subtitle;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onNext;
  final VoidCallback onDone;

  /// −1 / +1 em passos (−2,5 / +2,5 kg quando [allowDecimal]).
  final ValueChanged<int> onSign;
  final bool allowDecimal;

  @override
  Widget build(BuildContext context) {
    final step = allowDecimal ? tr('2,5', '2.5', '2,5') : '1';
    return Container(
      key: const ValueKey('liftup-numpad'),
      decoration: const BoxDecoration(
        color: Color(0xFF0B0B0C),
        border: Border(top: BorderSide(color: L.line)),
      ),
      padding: EdgeInsets.fromLTRB(10, 8, 10, MediaQuery.of(context).padding.bottom + 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const SizedBox(width: 6),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: L.soft, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onDone,
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(tr('Concluído', 'Done', 'Listo'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 1),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _row([
            _iconKey(Icons.keyboard_hide_rounded, onDone, dim: true),
            _digit('1'),
            _digit('2'),
            _digit('3'),
            _iconKey(Icons.backspace_outlined, onBackspace),
          ]),
          _row([
            _digit('4'),
            _digit('5'),
            _digit('6'),
            _iconKey(Icons.remove_rounded, () => onSign(-1), hint: '-$step', iconSize: 30),
            _special(Icons.arrow_forward_rounded, onNext),
          ]),
          _row([
            _digit('7'),
            _digit('8'),
            _digit('9'),
            _iconKey(Icons.add_rounded, () => onSign(1), hint: '+$step', iconSize: 30),
            const SizedBox(),
          ]),
          _row([
            const SizedBox(),
            _digit('0'),
            allowDecimal
                ? _digit(
                    decimalSeparator(),
                    onTap: () => onDigit(decimalSeparator()),
                  )
                : const SizedBox(),
            const SizedBox(),
            const SizedBox(),
          ]),
        ],
      ),
    );
  }

  Widget _row(List<Widget> cells) {
    return SizedBox(
      height: 58,
      child: Row(children: cells.map((c) => Expanded(child: c)).toList()),
    );
  }

  Widget _digit(String d, {VoidCallback? onTap}) => _key(
        child: Text(d, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500, color: L.ink)),
        onTap: onTap ?? () => onDigit(d),
      );

  Widget _iconKey(IconData icon, VoidCallback? onTap, {bool dim = false, String? hint, double iconSize = 22}) {
    return _key(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, size: iconSize, color: dim || onTap == null ? L.faint : L.ink),
          if (hint != null)
            Positioned(
              top: 4,
              right: 6,
              child: Text(hint, style: const TextStyle(fontSize: 9.5, color: L.faint, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }

  Widget _special(IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: L.ink,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Center(child: Icon(icon, size: 22, color: L.bg)),
        ),
      ),
    );
  }

  Widget _key({required Widget child, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Center(child: child),
        ),
      ),
    );
  }
}
