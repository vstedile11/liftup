import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fmt.dart';
import 'models.dart';

class Bucket {
  const Bucket(this.label, this.value);
  final String label;
  final double value;
}

/// Dados do perfil (públicos + privados), persistidos localmente.
class ProfileData {
  String name = 'vstedile';
  String bio = '';
  String link = '';
  String sex = 'Masculino';
  String birth = '';
  String height = '';

  Map<String, dynamic> toJson() => {'name': name, 'bio': bio, 'link': link, 'sex': sex, 'birth': birth, 'height': height};

  static ProfileData fromJson(Map<String, dynamic> j) => ProfileData()
    ..name = j['name'] as String? ?? 'vstedile'
    ..bio = j['bio'] as String? ?? ''
    ..link = j['link'] as String? ?? ''
    ..sex = j['sex'] as String? ?? 'Masculino'
    ..birth = j['birth'] as String? ?? ''
    ..height = j['height'] as String? ?? '';
}

/// Estado do app: treino ativo, histórico, recordes e persistência local.
class AppStore extends ChangeNotifier {
  static const _key = 'liftup.state.v1';

  final List<Workout> history = [];
  final Map<String, double> bests = {};
  /// Recordes batidos no treino atual (para o resumo pós-treino).
  final List<String> sessionPrs = [];
  Workout? active;
  DateTime? activeStart;
  DateTime? restEndsAt;
  int restTotal = 90;
  bool ready = false;
  ProfileData profile = ProfileData();

  /// Tick de 1s enquanto há descanso ativo (mantém contadores e a barra vivos).
  Timer? _restTicker;

  void _syncRestTicker() {
    if (restEndsAt != null) {
      _restTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (restEndsAt != null) {
          notifyListeners();
        } else {
          _restTicker?.cancel();
          _restTicker = null;
        }
      });
    } else {
      _restTicker?.cancel();
      _restTicker = null;
    }
  }

  // ---------------------------------------------------------------- leitura

  double get weekHours {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final mins = history.where((w) => w.date.isAfter(monday)).fold(0, (a, w) => a + w.minutes);
    return mins / 60;
  }

  int get totalWorkouts => history.length;

  double get totalVolume => history.fold(0.0, (a, w) => a + w.volume);

  int get totalSets => history.fold(0, (a, w) => a + w.totalSets);

  int get prCount => bests.length;

  /// Volume por dia da semana atual (seg → dom), normalizado 0..1 para o mini gráfico.
  List<double> get weekBars {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final values = List<double>.filled(7, 0);
    for (final w in history) {
      final i = w.date.difference(monday).inDays;
      if (i >= 0 && i < 7) values[i] += w.minutes.toDouble();
    }
    final max = values.reduce((a, b) => a > b ? a : b);
    if (max <= 0) return values;
    return values.map((v) => v / max).toList();
  }

  /// Últimos N dias divididos em `count` faixas (para o gráfico do perfil).
  List<Bucket> buckets({int count = 6, int days = 90}) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
    final step = days ~/ count;
    final out = <Bucket>[];
    for (var i = 0; i < count; i++) {
      final from = start.add(Duration(days: i * step));
      final to = start.add(Duration(days: (i + 1) * step));
      final hours = history
          .where((w) => !w.date.isBefore(from) && w.date.isBefore(to))
          .fold(0, (a, w) => a + w.minutes) /
          60.0;
      out.add(Bucket(shortDate(from), hours));
    }
    return out;
  }

  /// Lista de treinos agrupada (mais recente primeiro).
  List<Workout> get recent => List.unmodifiable(history);

  // ---------------------------------------------------------------- escrita

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        history
          ..clear()
          ..addAll((j['history'] as List).map((e) => Workout.fromJson(e as Map<String, dynamic>)));
        bests
          ..clear()
          ..addAll((j['bests'] as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toDouble())));
        final a = j['active'] as Map<String, dynamic>?;
        if (a != null) {
          active = Workout.fromJson(a);
          activeStart = DateTime.tryParse(j['activeStart'] as String? ?? '');
        }
        // Descanso ativo sobrevive a reinícios do app.
        restTotal = (j['restTotal'] as num?)?.toInt() ?? 90;
        final re = DateTime.tryParse(j['restEndsAt'] as String? ?? '');
        if (re != null && re.isAfter(DateTime.now())) restEndsAt = re;
        final p = j['profile'] as Map<String, dynamic>?;
        if (p != null) profile = ProfileData.fromJson(p);
      } catch (_) {
        // estado corrompido: recomeça com o demo
      }
    }
    if (history.isEmpty) _seed();
    ready = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'history': history.map((w) => w.toJson()).toList(),
        'bests': bests,
        'active': active?.toJson(),
        'activeStart': activeStart?.toIso8601String(),
        'restEndsAt': restEndsAt?.toIso8601String(),
        'restTotal': restTotal,
        'profile': profile.toJson(),
      }),
    );
  }

  Future<void> saveProfile(ProfileData p) async {
    profile = p;
    _persist();
    notifyListeners();
  }

  void startWorkout(Template t) {
    sessionPrs.clear();
    final ex = t.exercises
        .map((e) => Exercise(
              id: e.id,
              name: e.name,
              muscle: e.muscle,
              sets: List.generate(e.sets, (_) => SetEntry(kg: e.kg, reps: e.reps)),
            ))
        .toList();
    // Snapshot da última execução de cada exercício (coluna "Anterior").
    for (final e in ex) {
      for (final w in history) {
        final prev = w.exercises.where((x) => x.id == e.id);
        if (prev.isNotEmpty) {
          e.previous = prev.first.sets.map((s) => (s.kg, s.reps)).toList();
          break;
        }
      }
    }
    active = Workout(id: 'w${DateTime.now().millisecondsSinceEpoch}', name: t.name, date: DateTime.now(), exercises: ex);
    activeStart = DateTime.now();
    restEndsAt = null;
    _persist();
    notifyListeners();
  }

  /// Registra/atualiza uma série. Retorna true quando é recorde pessoal.
  bool completeSet(int exIndex, int setIndex, double kgValue, int reps) {
    final w = active;
    if (w == null) return false;
    final s = w.exercises[exIndex].sets[setIndex];
    s
      ..kg = kgValue
      ..reps = reps
      ..done = true;
    final ex = w.exercises[exIndex];
    final isPr = kgValue > (bests[ex.id] ?? 0);
    if (isPr) {
      bests[ex.id] = kgValue;
      if (!sessionPrs.contains(ex.name)) sessionPrs.add(ex.name);
    }
    if (ex.restSeconds > 0) {
      restTotal = ex.restSeconds;
      restEndsAt = DateTime.now().add(Duration(seconds: ex.restSeconds));
    } else {
      restEndsAt = null;
    }
    _persist();
    notifyListeners();
    _syncRestTicker();
    return isPr;
  }

  void updateSet(int exIndex, int setIndex, double kgValue, int reps) {
    final w = active;
    if (w == null) return;
    w.exercises[exIndex].sets[setIndex]
      ..kg = kgValue
      ..reps = reps;
    _persist();
    notifyListeners();
  }

  void addSet(int exIndex) {
    final w = active;
    if (w == null) return;
    final sets = w.exercises[exIndex].sets;
    final last = sets.isEmpty ? null : sets.last;
    final prev = w.exercises[exIndex].previous;
    final fromHistory = prev.length > sets.length ? prev[sets.length] : null;
    sets.add(SetEntry(
      kg: fromHistory?.$1 ?? last?.kg ?? 20,
      reps: fromHistory?.$2 ?? last?.reps ?? 10,
    ));
    _persist();
    notifyListeners();
  }

  /// Edita carga/reps de uma série direto pela tabela (teclado numérico).
  void editSet(int exIndex, int setIndex, {double? kg, int? reps}) {
    final w = active;
    if (w == null) return;
    final s = w.exercises[exIndex].sets[setIndex];
    if (kg != null) s.kg = kg < 0 ? 0 : kg;
    if (reps != null) s.reps = reps.clamp(0, 999);
    _persist();
    notifyListeners();
  }

  void setSetType(int exIndex, int setIndex, SetType type) {
    final w = active;
    if (w == null) return;
    w.exercises[exIndex].sets[setIndex].type = type;
    _persist();
    notifyListeners();
  }

  /// Nota do exercício (botão "Nota" no card).
  void setNote(int exIndex, String note) {
    final w = active;
    if (w == null) return;
    w.exercises[exIndex].note = note;
    _persist();
    notifyListeners();
  }

  /// Timer de descanso do exercício (0 = desativado).
  void setRestSeconds(int exIndex, int seconds) {
    final w = active;
    if (w == null) return;
    w.exercises[exIndex].restSeconds = seconds;
    _persist();
    notifyListeners();
  }

  /// Marca/desmarca a série como concluída. Retorna o aviso de recorde, se houver.
  bool toggleSet(int exIndex, int setIndex) {
    final w = active;
    if (w == null) return false;
    final ex = w.exercises[exIndex];
    final s = ex.sets[setIndex];
    if (s.done) {
      s.done = false;
      _persist();
      notifyListeners();
      return false;
    }
    s.done = true;
    var isPr = false;
    if (s.type != SetType.warmup) {
      isPr = s.kg > (bests[ex.id] ?? 0);
      if (isPr) {
        bests[ex.id] = s.kg;
        if (!sessionPrs.contains(ex.name)) sessionPrs.add(ex.name);
      }
    }
    if (ex.restSeconds > 0) {
      restTotal = ex.restSeconds;
      restEndsAt = DateTime.now().add(Duration(seconds: ex.restSeconds));
    } else {
      restEndsAt = null;
    }
    _persist();
    notifyListeners();
    _syncRestTicker();
    return isPr;
  }

  void removeSet(int exIndex, int setIndex) {
    final w = active;
    if (w == null) return;
    final sets = w.exercises[exIndex].sets;
    if (sets.length <= 1 || setIndex >= sets.length) return;
    sets.removeAt(setIndex);
    _persist();
    notifyListeners();
  }

  void skipRest() {
    restEndsAt = null;
    notifyListeners();
    _persist();
    _syncRestTicker();
  }

  /// Inicia um descanso de [seconds] segundos (usado pelo sheet do relógio).
  void startRest(int seconds) {
    restTotal = seconds;
    restEndsAt = DateTime.now().add(Duration(seconds: seconds));
    notifyListeners();
    _persist();
    _syncRestTicker();
  }

  /// −15/+15 segundos no descanso atual; termina se zerar.
  void adjustRest(int delta) {
    final end = restEndsAt;
    if (end == null) return;
    final shifted = end.add(Duration(seconds: delta));
    final left = shifted.difference(DateTime.now()).inSeconds;
    if (left <= 0) {
      restEndsAt = null;
    } else {
      restEndsAt = shifted;
      restTotal = (restTotal + delta).clamp(15, 3600);
    }
    notifyListeners();
    _syncRestTicker();
    _persist();
  }

  int get restRemaining {
    final end = restEndsAt;
    if (end == null) return 0;
    final s = end.difference(DateTime.now()).inSeconds;
    return s < 0 ? 0 : s;
  }

  Workout? finishWorkout() {
    final w = active;
    if (w == null) return null;
    final minutes = activeStart == null ? 0 : DateTime.now().difference(activeStart!).inMinutes;
    final done = w.copyWith(
      minutes: minutes < 1 ? 1 : minutes,
      exercises: w.exercises.map((e) {
        final copy = e.copy();
        copy.sets.removeWhere((s) => !s.done);
        return copy;
      }).where((e) => e.sets.isNotEmpty).toList(),
    );
    if (done.exercises.isNotEmpty) {
      history.insert(0, done);
    }
    active = null;
    activeStart = null;
    restEndsAt = null;
    _persist();
    notifyListeners();
    _syncRestTicker();
    return done.exercises.isEmpty ? null : done;
  }

  void discardWorkout() {
    sessionPrs.clear();
    active = null;
    activeStart = null;
    restEndsAt = null;
    _persist();
    notifyListeners();
    _syncRestTicker();
  }

  // ------------------------------------------------------------------- demo

  void _seed() {
    Exercise ex(String id, String name, String muscle, List<List<num>> sets) => Exercise(
          id: id,
          name: name,
          muscle: muscle,
          sets: sets.map((s) => SetEntry(kg: s[0].toDouble(), reps: s[1].toInt(), done: true)).toList(),
        );

    history.addAll([
      Workout(
        id: 'seed1',
        name: 'perna',
        date: DateTime(2026, 11, 19),
        minutes: 58,
        location: 'White River Society',
        exercises: [
          ex('agachamento', 'Agachamento', 'Quadríceps', [[80, 6], [80, 6], [80, 6], [80, 5]]),
          ex('legpress', 'Leg press', 'Quadríceps', [[120, 10], [120, 10], [120, 9]]),
          ex('stiff', 'Stiff', 'Posterior', [[60, 10], [60, 10], [60, 10]]),
          ex('panturrilha', 'Panturrilha', 'Panturrilha', [[60, 12], [60, 12], [60, 12], [60, 11]]),
        ],
      ),
      Workout(
        id: 'seed2',
        name: 'Push',
        date: DateTime(2026, 11, 12),
        minutes: 47,
        exercises: [
          ex('supino', 'Supino reto', 'Peito', [[24, 8], [24, 8], [24, 7], [24, 6]]),
          ex('inclinado', 'Supino inclinado', 'Peito', [[18, 10], [18, 10], [18, 9]]),
          ex('desenvolvimento', 'Desenvolvimento', 'Ombro', [[14, 10], [14, 9], [14, 8]]),
        ],
      ),
      Workout(
        id: 'seed3',
        name: 'Pull',
        date: DateTime(2026, 10, 25),
        minutes: 51,
        exercises: [
          ex('remada', 'Remada curvada', 'Costas', [[42, 8], [42, 8], [42, 8], [42, 7]]),
          ex('puxada', 'Puxada alta', 'Costas', [[45, 10], [45, 10], [45, 9]]),
          ex('rosca', 'Rosca direta', 'Bíceps', [[14, 10], [14, 9], [14, 8]]),
        ],
      ),
      Workout(
        id: 'seed4',
        name: 'perna',
        date: DateTime(2026, 10, 11),
        minutes: 55,
        exercises: [
          ex('agachamento', 'Agachamento', 'Quadríceps', [[77.5, 6], [77.5, 6], [77.5, 6], [77.5, 6]]),
          ex('legpress', 'Leg press', 'Quadríceps', [[115, 10], [115, 10], [115, 10]]),
          ex('panturrilha', 'Panturrilha', 'Panturrilha', [[55, 12], [55, 12], [55, 12]]),
        ],
      ),
      Workout(
        id: 'seed5',
        name: 'Push',
        date: DateTime(2026, 9, 27),
        minutes: 44,
        exercises: [
          ex('supino', 'Supino reto', 'Peito', [[22, 8], [22, 8], [22, 8]]),
          ex('desenvolvimento', 'Desenvolvimento', 'Ombro', [[12, 10], [12, 10], [12, 10]]),
        ],
      ),
      Workout(
        id: 'seed6',
        name: 'Pull',
        date: DateTime(2026, 9, 20),
        minutes: 46,
        exercises: [
          ex('remada', 'Remada curvada', 'Costas', [[40, 8], [40, 8], [40, 8]]),
          ex('rosca', 'Rosca direta', 'Bíceps', [[12, 10], [12, 10], [12, 10]]),
        ],
      ),
    ]);

    for (final w in history) {
      for (final e in w.exercises) {
        final top = e.sets.fold<double>(0, (a, s) => s.kg > a ? s.kg : a);
        if (top > (bests[e.id] ?? 0)) bests[e.id] = top;
      }
    }
  }
}

extension on Workout {
  Workout copyWith({int? minutes, List<Exercise>? exercises}) => Workout(
        id: id,
        name: name,
        date: date,
        minutes: minutes ?? this.minutes,
        location: location,
        exercises: exercises ?? this.exercises,
      );
}
