import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'fmt.dart';
import 'i18n.dart';
import 'store.dart';
import 'theme.dart';

/// Marca do Liftup (seta + halteres) sobre fundo transparente.
class LiftMark extends StatelessWidget {
  const LiftMark({super.key, this.size = 28, this.opacity = 1});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: opacity,
        child: Image.asset('assets/logo_only.png', width: size, height: size, filterQuality: FilterQuality.high),
      );
}

/// Quantidade de avatares locais selecionáveis no perfil.
const avatarPresetCount = 8;

class AvatarCircle extends StatelessWidget {
  const AvatarCircle({super.key, this.size = 44, this.ring = false, this.preset = 0, this.photoPath});
  final double size;
  final bool ring;
  final int preset;
  final String? photoPath;

  static const _styles = <(List<Color>, IconData?)>[
    ([Color(0xFF2A2A2E), Color(0xFF131315)], null),
    ([Color(0xFF1D4E89), Color(0xFF12233D)], Icons.person_rounded),
    ([Color(0xFF7C3AED), Color(0xFF2E1065)], Icons.bolt_rounded),
    ([Color(0xFFB45309), Color(0xFF451A03)], Icons.local_fire_department_rounded),
    ([Color(0xFF047857), Color(0xFF022C22)], Icons.fitness_center_rounded),
    ([Color(0xFFBE123C), Color(0xFF4C0519)], Icons.favorite_rounded),
    ([Color(0xFF0E7490), Color(0xFF083344)], Icons.self_improvement_rounded),
    ([Color(0xFF4B5563), Color(0xFF111827)], Icons.sports_martial_arts_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final path = (photoPath ?? '').trim();
    final hasPhoto = path.isNotEmpty && File(path).existsSync();
    final safe = preset < 0 ? 0 : preset % _styles.length;
    final (colors, icon) = _styles[safe];
    final border = ring ? Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1.5) : null;
    if (hasPhoto) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, border: border),
        clipBehavior: Clip.antiAlias,
        child: Image.file(File(path), fit: BoxFit.cover, cacheWidth: (size * 3).round(), cacheHeight: (size * 3).round(),
            errorBuilder: (_, _, _) => _fallback(colors, icon, border)),
      );
    }
    return _fallback(colors, icon, border);
  }

  Widget _fallback(List<Color> colors, IconData? icon, BoxBorder? border) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        border: border,
      ),
      child: icon == null ? LiftMark(size: size * 0.72) : Icon(icon, size: size * 0.5, color: Colors.white),
    );
  }
}

/// Botão de ícone discreto do topo (editar, compartilhar, ajustes).
class TopIconButton extends StatelessWidget {
  const TopIconButton({super.key, required this.icon, this.onTap, this.size = 22, this.label});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: size, color: L.ink),
        ),
      ),
    );
  }
}

/// Chip de filtro/segmento (Duração · Volume · Repetições).
class LChip extends StatelessWidget {
  const LChip({super.key, required this.label, this.selected = false, this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? L.ink : L.surfaceHigh,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: selected ? L.bg : L.soft),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: selected ? L.bg : L.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cartão do painel (Estatísticas, Exercícios, Medidas, Calendário).
class PanelTile extends StatelessWidget {
  const PanelTile({super.key, required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: L.surfaceHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(icon, size: 20, color: L.ink),
              const SizedBox(width: 12),
              Flexible(
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.3)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(text, style: T.title),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

/// Barras do gráfico do perfil — desenhadas à mão (sem dependências).
class LiftBarChart extends StatelessWidget {
  const LiftBarChart({super.key, required this.buckets, this.height = 190, this.unit = 'hrs'});
  final List<Bucket> buckets;
  final double height;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _BarPainter(buckets: buckets, progress: t, unit: unit)),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.buckets, required this.progress, required this.unit});
  final List<Bucket> buckets;
  final double progress;
  final String unit;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0;
    const bottom = 26.0;
    const top = 8.0;
    final plotW = size.width - left;
    final plotH = size.height - bottom - top;

    final maxData = buckets.fold<double>(0, (a, b) => math.max(a, b.value));
    final niceMax = _niceCeil(maxData);

    final grid = Paint()..color = const Color(0xFF26262A)..strokeWidth = 1;
    final labelStyle = const TextStyle(fontSize: 10.5, color: L.faint, fontWeight: FontWeight.w500);

    for (var i = 0; i <= 2; i++) {
      final y = top + plotH * (1 - i / 2);
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      final v = niceMax * i / 2;
      final label = v == 0 ? '0' : '${_axisValue(v)}$unit';
      _text(canvas, label, Offset(0, y - 7), labelStyle);
    }

    final slot = plotW / buckets.length;
    final barW = math.min(18.0, slot * 0.36);
    final barPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Color(0xFFBFBFC6)],
      ).createShader(Rect.fromLTWH(0, top, barW, plotH));

    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final h = (b.value / niceMax) * plotH * progress;
      final cx = left + slot * i + slot / 2;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - barW / 2, top + plotH - h, barW, h),
        const Radius.circular(4),
      );
      if (h > 1) canvas.drawRRect(rect, barPaint);
      _text(canvas, b.label, Offset(cx - 18, size.height - bottom + 8), labelStyle, width: 40, align: TextAlign.center);
    }
  }

  double _niceCeil(double v) {
    if (v <= 0) return 1;
    const steps = [1, 2, 3, 4, 5, 10, 15, 20, 25, 50, 75, 100, 150, 200, 300, 500, 1000];
    for (final s in steps) {
      if (v <= s) return s.toDouble();
    }
    return (v / 500).ceil() * 500.0;
  }

  void _text(Canvas c, String s, Offset at, TextStyle style, {double width = 50, TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout(maxWidth: width);
    tp.paint(c, at);
  }

  String _axisValue(double v) {
    final rounded = v.roundToDouble();
    if ((v - rounded).abs() < 0.001) return rounded.toStringAsFixed(0);
    var s = v.toStringAsFixed(1);
    if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
    return s.replaceAll('.', decimalSeparator());
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) =>
      old.progress != progress || old.buckets != buckets || old.unit != unit;
}

/// Mini barras da semana (Home).
class WeekBars extends StatelessWidget {
  const WeekBars({super.key, required this.values, this.height = 54});
  final List<double> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    final labels = switch (currentLanguage) {
      AppLanguage.pt => const ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'],
      AppLanguage.en => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
      AppLanguage.es => const ['L', 'M', 'X', 'J', 'V', 'S', 'D'],
    };
    final today = DateTime.now().weekday - 1;
    return Column(
      children: [
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (i) {
              final v = values[i].clamp(0.0, 1.0);
              final h = v == 0 ? 20.0 : (6 + (height - 6) * v);
              final isToday = i == today;
              return Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCubic,
                    width: 26,
                    height: h,
                    decoration: BoxDecoration(
                      color: v == 0
                          ? Colors.white.withValues(alpha: isToday ? 0.14 : 0.07)
                          : isToday
                              ? L.ink
                              : L.ink.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(v == 0 ? 2 : 5),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(7, (i) {
            final isToday = i == today;
            return Expanded(
              child: Text(
                labels[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  color: isToday ? L.ink : L.faint,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// Colapsa a barra inferior (tab bar + pílula do treino) enquanto o teclado
/// numérico do app cobre o rodapé.
class KeyboardInset extends StatelessWidget {
  const KeyboardInset({super.key, required this.child, required this.hidden});
  final Widget child;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: hidden ? const SizedBox(width: double.infinity) : child,
    );
  }
}

/// Barra inferior do Liftup: Início · Treino · Perfil.
class LiftBottomNav extends StatelessWidget {
  const LiftBottomNav({super.key, required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final items = [
      (Icons.home_outlined, Icons.home_rounded, tr('Início', 'Home', 'Inicio')),
      (Icons.fitness_center_outlined, Icons.fitness_center_rounded, tr('Treino', 'Workout', 'Entreno')),
      (Icons.person_outline_rounded, Icons.person_rounded, tr('Perfil', 'Profile', 'Perfil')),
    ];
    return Container(
      padding: EdgeInsets.only(top: 8, bottom: math.max(bottom, 8)),
      decoration: const BoxDecoration(
        color: L.bg,
        border: Border(top: BorderSide(color: L.line)),
      ),
      child: Row(
        children: List.generate(items.length, (i) {
          final (outline, filled, label) = items[i];
          final active = i == index;
          return Expanded(
            child: Semantics(
              button: true,
              selected: active,
              label: label,
              excludeSemantics: true,
              child: InkResponse(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(i);
                },
                radius: 36,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 30,
                      width: 46,
                      decoration: BoxDecoration(
                        color: active ? L.ink : Colors.transparent,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(active ? filled : outline, size: 21, color: active ? L.bg : L.faint),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.25,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? L.ink : L.faint,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
