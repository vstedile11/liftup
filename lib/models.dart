// Modelos do Liftup. Tudo serializável para JSON (persistência local).

/// Tipo da série: aquecimento (W), normal (1), falha (F) ou drop (D).
enum SetType { warmup, normal, failure, drop }

extension SetTypeX on SetType {
  String get tag => switch (this) {
        SetType.warmup => 'W',
        SetType.normal => '1',
        SetType.failure => 'F',
        SetType.drop => 'D',
      };
  String get label => switch (this) {
        SetType.warmup => 'Série de aquecimento',
        SetType.normal => 'Série normal',
        SetType.failure => 'Série até a falha',
        SetType.drop => 'Drop set',
      };
  String get hint => switch (this) {
        SetType.warmup => 'Carga leve para aquecer, não entra nos recordes.',
        SetType.normal => 'Série de trabalho comum.',
        SetType.failure => 'Levantou até não conseguir mais repetições.',
        SetType.drop => 'Reduziu a carga e continuou sem descansar.',
      };
  int get hex => switch (this) {
        SetType.warmup => 0xFFFFB02E,
        SetType.normal => 0xFFFFFFFF,
        SetType.failure => 0xFFFF6B5E,
        SetType.drop => 0xFF4D9BFF,
      };
}

class SetEntry {
  SetEntry({required this.kg, required this.reps, this.done = false, this.rpe, this.type = SetType.normal});

  double kg;
  int reps;
  bool done;
  int? rpe;
  SetType type;

  double get volume => kg * reps;

  Map<String, dynamic> toJson() => {'kg': kg, 'reps': reps, 'done': done, 'rpe': rpe, 'type': type.name};

  factory SetEntry.fromJson(Map<String, dynamic> j) => SetEntry(
        kg: (j['kg'] as num).toDouble(),
        reps: (j['reps'] as num).toInt(),
        done: j['done'] as bool? ?? false,
        rpe: (j['rpe'] as num?)?.toInt(),
        type: SetType.values.firstWhere(
          (t) => t.name == (j['type'] as String? ?? 'normal'),
          orElse: () => SetType.normal,
        ),
      );

  SetEntry copy() => SetEntry(kg: kg, reps: reps, done: done, rpe: rpe, type: type);
}

class Exercise {
  Exercise({
    required this.id,
    required this.name,
    required this.muscle,
    required this.sets,
    this.restSeconds = 90,
  });

  final String id;
  final String name;
  final String muscle;
  final List<SetEntry> sets;
  int restSeconds;

  /// Nota livre do usuário para o exercício (botão "Nota").
  String? note;

  /// Última vez que o exercício foi feito (kg × reps por série) — coluna "Anterior".
  List<(double, int)> previous = const [];

  double get volume => sets.where((s) => s.done).fold(0, (a, s) => a + s.volume);
  int get doneSets => sets.where((s) => s.done).length;
  SetEntry? get bestSet {
    if (sets.isEmpty) return null;
    return sets.reduce((a, b) => a.kg * a.reps >= b.kg * b.reps ? a : b);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'muscle': muscle,
        'rest': restSeconds,
        if (note != null && note!.isNotEmpty) 'note': note,
        'prev': previous.map((p) => [p.$1, p.$2]).toList(),
        'sets': sets.map((s) => s.toJson()).toList(),
      };

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        id: j['id'] as String,
        name: j['name'] as String,
        muscle: j['muscle'] as String? ?? '',
        restSeconds: (j['rest'] as num?)?.toInt() ?? 90,
        sets: (j['sets'] as List).map((e) => SetEntry.fromJson(e as Map<String, dynamic>)).toList(),
      )
        ..previous = <(double, int)>[
          for (final p in (j['prev'] as List? ?? const <dynamic>[]))
            (((p as List)[0] as num).toDouble(), (p[1] as num).toInt()),
        ]
        ..note = j['note'] as String?;

  Exercise copy() => Exercise(
        id: id,
        name: name,
        muscle: muscle,
        restSeconds: restSeconds,
        sets: sets.map((s) => s.copy()).toList(),
      )
        ..previous = List.of(previous)
        ..note = note;

  /// Exercício que ainda não tem séries registradas.
  bool get isPending => doneSets < sets.length;
}

class Workout {
  Workout({
    required this.id,
    required this.name,
    required this.date,
    required this.exercises,
    this.minutes = 0,
    this.location,
  });

  final String id;
  final String name;
  final DateTime date;
  final List<Exercise> exercises;
  final int minutes;
  final String? location;

  int get totalSets => exercises.fold(0, (a, e) => a + e.doneSets);
  double get volume => exercises.fold(0.0, (a, e) => a + e.volume);
  double get bestKg => exercises.fold(0.0, (a, e) => a > (e.bestSet?.kg ?? 0) ? a : (e.bestSet?.kg ?? 0));

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'date': date.toIso8601String(),
        'minutes': minutes,
        'location': location,
        'exercises': exercises.map((e) => e.toJson()).toList(),
      };

  factory Workout.fromJson(Map<String, dynamic> j) => Workout(
        id: j['id'] as String,
        name: j['name'] as String,
        date: DateTime.parse(j['date'] as String),
        minutes: (j['minutes'] as num?)?.toInt() ?? 0,
        location: j['location'] as String?,
        exercises: (j['exercises'] as List).map((e) => Exercise.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class Template {
  const Template({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.exercises,
  });

  final String id;
  final String name;
  final String subtitle;
  final List<({String id, String name, String muscle, int sets, int reps, double kg})> exercises;
}

const templates = <Template>[
  Template(
    id: 'push',
    name: 'Push',
    subtitle: 'Peito · ombro · tríceps',
    exercises: [
      (id: 'supino', name: 'Supino reto', muscle: 'Peito', sets: 4, reps: 8, kg: 24),
      (id: 'inclinado', name: 'Supino inclinado', muscle: 'Peito', sets: 3, reps: 10, kg: 18),
      (id: 'desenvolvimento', name: 'Desenvolvimento', muscle: 'Ombro', sets: 3, reps: 10, kg: 14),
      (id: 'lateral', name: 'Elevação lateral', muscle: 'Ombro', sets: 3, reps: 12, kg: 8),
      (id: 'triceps', name: 'Tríceps corda', muscle: 'Tríceps', sets: 3, reps: 12, kg: 22),
    ],
  ),
  Template(
    id: 'pull',
    name: 'Pull',
    subtitle: 'Costas · bíceps',
    exercises: [
      (id: 'barra', name: 'Barra fixa', muscle: 'Costas', sets: 3, reps: 8, kg: 0),
      (id: 'remada', name: 'Remada curvada', muscle: 'Costas', sets: 4, reps: 8, kg: 40),
      (id: 'puxada', name: 'Puxada alta', muscle: 'Costas', sets: 3, reps: 10, kg: 45),
      (id: 'rosca', name: 'Rosca direta', muscle: 'Bíceps', sets: 3, reps: 10, kg: 14),
    ],
  ),
  Template(
    id: 'legs',
    name: 'Perna',
    subtitle: 'Quadríceps · posterior · panturrilha',
    exercises: [
      (id: 'agachamento', name: 'Agachamento', muscle: 'Quadríceps', sets: 4, reps: 6, kg: 80),
      (id: 'legpress', name: 'Leg press', muscle: 'Quadríceps', sets: 3, reps: 10, kg: 120),
      (id: 'stiff', name: 'Stiff', muscle: 'Posterior', sets: 3, reps: 10, kg: 60),
      (id: 'panturrilha', name: 'Panturrilha', muscle: 'Panturrilha', sets: 4, reps: 12, kg: 60),
    ],
  ),
];
