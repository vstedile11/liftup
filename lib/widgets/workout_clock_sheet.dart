import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../theme.dart';

/// Sheet do relógio (ícone do header do treino): abas Timer e Cronômetro.
/// Timer usa o descanso do treino (store); cronômetro é local.
class WorkoutClockSheet extends StatefulWidget {
  const WorkoutClockSheet({super.key, required this.store});
  final AppStore store;

  @override
  State<WorkoutClockSheet> createState() => _WorkoutClockSheetState();
}

class _WorkoutClockSheetState extends State<WorkoutClockSheet> {
  int _tab = 0; // 0 = Timer, 1 = Cronômetro

  // Timer
  int _timerSeconds = 60;
  Timer? _timerTick;
  int _timerLeft = 0;
  bool _timerRunning = false;

  // Cronômetro
  Timer? _swTick;
  int _swElapsed = 0; // ms
  DateTime? _swStartedAt;
  bool _swRunning = false;

  @override
  void initState() {
    super.initState();
    // Espelha o descanso ativo, se houver.
    final r = widget.store.restRemaining;
    if (r > 0) {
      _timerLeft = r;
      _timerRunning = true;
      _startTimerTick();
    }
  }

  @override
  void dispose() {
    _timerTick?.cancel();
    _swTick?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------------ timer

  void _startTimerTick() {
    _timerTick?.cancel();
    _timerTick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _timerLeft = widget.store.restRemaining);
      if (widget.store.restRemaining <= 0) {
        _timerTick?.cancel();
        _timerRunning = false;
        HapticFeedback.mediumImpact();
      }
    });
  }

  void _toggleTimer() {
    setState(() {
      if (_timerRunning) {
        widget.store.skipRest();
        _timerTick?.cancel();
        _timerRunning = false;
      } else {
        _timerLeft = _timerSeconds;
        widget.store.startRest(_timerSeconds);
        _timerRunning = true;
        _startTimerTick();
      }
    });
  }

  void _bumpTimer(int delta) {
    setState(() {
      if (_timerRunning) {
        widget.store.adjustRest(delta);
        _timerLeft = widget.store.restRemaining;
      } else {
        _timerSeconds = (_timerSeconds + delta).clamp(15, 3600);
      }
    });
  }

  // -------------------------------------------------------------- cronômetro

  void _toggleStopwatch() {
    setState(() {
      if (_swRunning) {
        _swElapsed += DateTime.now().difference(_swStartedAt!).inMilliseconds;
        _swTick?.cancel();
        _swRunning = false;
      } else {
        _swStartedAt = DateTime.now();
        _swRunning = true;
        _swTick = Timer.periodic(const Duration(milliseconds: 100), (_) {
          if (!mounted) return;
          setState(() {});
        });
      }
    });
  }

  void _resetStopwatch() {
    _swTick?.cancel();
    setState(() {
      _swElapsed = 0;
      _swRunning = false;
      _swStartedAt = null;
    });
  }

  int get _swMs => _swRunning ? _swElapsed + DateTime.now().difference(_swStartedAt!).inMilliseconds : _swElapsed;

  // -------------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Cabeçalho: título + engrenagem.
          Row(
            children: [
              const Spacer(),
              const Text('Relógio', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const Spacer(),
              Icon(Icons.tune_rounded, size: 22, color: L.soft),
            ],
          ),
          const SizedBox(height: 16),
          // Segmento Timer / Cronômetro.
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: L.surfaceHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _seg('Timer', 0),
                _seg('Cronômetro', 1),
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (_tab == 0) _timerView() else _stopwatchView(),
        ],
      ),
    );
  }

  Widget _seg(String label, int i) {
    final active = _tab == i;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = i),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? L.blue : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : L.soft,
            ),
          ),
        ),
      ),
    );
  }

  Widget _timerView() {
    final shown = _timerRunning ? _timerLeft : _timerSeconds;
    final total = _timerRunning ? widget.store.restTotal : _timerSeconds;
    final progress = total == 0 ? 0.0 : (shown / total).clamp(0.0, 1.0);
    return Column(
      children: [
        _clockCircle(
          label: _mmss(shown),
          progress: progress,
          sub: _timerRunning ? 'descanso' : null,
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _linkBtn('−15s', () => _bumpTimer(-15)),
            _linkBtn('+15s', () => _bumpTimer(15)),
          ],
        ),
        const SizedBox(height: 18),
        _bigBtn(_timerRunning ? 'Pausar' : 'Iniciar', _toggleTimer),
      ],
    );
  }

  Widget _stopwatchView() {
    final ms = _swMs;
    final label = '${(_swMs ~/ 60000).toString().padLeft(2, '0')}:${((ms ~/ 1000) % 60).toString().padLeft(2, '0')}';
    return Column(
      children: [
        _clockCircle(label: label, progress: 1),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _linkBtn('Zerar', _resetStopwatch),
            const SizedBox(width: 10),
            _bigBtnSmall(_swRunning ? 'Pausar' : 'Iniciar', _toggleStopwatch),
          ],
        ),
      ],
    );
  }

  Widget _clockCircle({required String label, required double progress, String? sub}) {
    return SizedBox(
      width: 210,
      height: 210,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CustomPaint(
              painter: _RingPainter(progress: progress),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              if (sub != null) ...[
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(fontSize: 13, color: L.soft)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _linkBtn(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: L.blue)),
      ),
    );
  }

  Widget _bigBtn(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: L.blue, borderRadius: BorderRadius.circular(16)),
        child: Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }

  Widget _bigBtnSmall(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
        decoration: BoxDecoration(color: L.blue, borderRadius: BorderRadius.circular(14)),
        child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }

  String _mmss(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}

/// Anel azul de progresso (estilo Hevy).
class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = Colors.white.withValues(alpha: 0.08);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = L.blue;
    canvas.drawCircle(center, radius, track);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arc,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}