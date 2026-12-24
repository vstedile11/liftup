// Modelos do Liftup. Tudo serializável para JSON (persistência local).

import 'i18n.dart';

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
        SetType.warmup => tr('Série de aquecimento', 'Warm-up set', 'Serie de calentamiento'),
        SetType.normal => tr('Série normal', 'Normal set', 'Serie normal'),
        SetType.failure => tr('Série até a falha', 'Set to failure', 'Serie al fallo'),
        SetType.drop => tr('Drop set', 'Drop set', 'Drop set'),
      };
  String get hint => switch (this) {
        SetType.warmup => tr(
            'Carga leve para aquecer, não entra nos recordes.',
            'Light load to warm up; does not count toward PRs.',
            'Carga ligera para calentar; no cuenta para récords.'),
        SetType.normal => tr('Série de trabalho comum.', 'Regular working set.', 'Serie de trabajo normal.'),
        SetType.failure => tr(
            'Levantou até não conseguir mais repetições.',
            'Lifted until unable to complete more reps.',
            'Levantó hasta no poder más repeticiones.'),
        SetType.drop => tr(
            'Reduziu a carga e continuou sem descansar.',
            'Reduced the load and continued without resting.',
            'Redujo la carga y continuó sin descansar.'),
      };
  int get hex => switch (this) {
        SetType.warmup => 0xFFFFB02E,
        SetType.normal => 0xFFFFFFFF,
        SetType.failure => 0xFFFF6B5E,
        SetType.drop => 0xFF4D9BFF,
      };
}

/// Medida corporal registrada em data específica (peso em kg, circunferências em cm).
class BodyMeasurement {
  BodyMeasurement({
    required this.id,
    required this.date,
    this.weightKg,
    this.bodyFat,
    this.chest,
    this.waist,
    this.hip,
    this.arm,
    this.thigh,
    this.notes = '',
  });

  final String id;
  final DateTime date;
  double? weightKg;
  double? bodyFat;
  double? chest;
  double? waist;
  double? hip;
  double? arm;
  double? thigh;
  String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        if (weightKg != null) 'weightKg': weightKg,
        if (bodyFat != null) 'bodyFat': bodyFat,
        if (chest != null) 'chest': chest,
        if (waist != null) 'waist': waist,
        if (hip != null) 'hip': hip,
        if (arm != null) 'arm': arm,
        if (thigh != null) 'thigh': thigh,
        if (notes.isNotEmpty) 'notes': notes,
      };

  factory BodyMeasurement.fromJson(Map<String, dynamic> j) => BodyMeasurement(
        id: j['id'] as String? ?? 'm${DateTime.now().microsecondsSinceEpoch}',
        date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
        weightKg: (j['weightKg'] as num?)?.toDouble(),
        bodyFat: (j['bodyFat'] as num?)?.toDouble(),
        chest: (j['chest'] as num?)?.toDouble(),
        waist: (j['waist'] as num?)?.toDouble(),
        hip: (j['hip'] as num?)?.toDouble(),
        arm: (j['arm'] as num?)?.toDouble(),
        thigh: (j['thigh'] as num?)?.toDouble(),
        notes: j['notes'] as String? ?? '',
      );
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
    final done = sets.where((s) => s.done).toList();
    if (done.isEmpty) return null;
    final working = done.where((s) => s.type != SetType.warmup).toList();
    final pool = working.isNotEmpty ? working : done;
    return pool.reduce((a, b) {
      if (a.kg != b.kg) return a.kg > b.kg ? a : b;
      return a.reps >= b.reps ? a : b;
    });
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

class RoutineExercise {
  RoutineExercise({
    required this.id,
    required this.name,
    required this.muscle,
    this.sets = 3,
    this.reps = 10,
    this.kg = 0,
  });

  final String id;
  String name;
  String muscle;
  int sets;
  int reps;
  double kg;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'muscle': muscle, 'sets': sets, 'reps': reps, 'kg': kg,
      };

  factory RoutineExercise.fromJson(Map<String, dynamic> j) => RoutineExercise(
        id: j['id'] as String? ?? 'ex${DateTime.now().microsecondsSinceEpoch}',
        name: j['name'] as String? ?? '',
        muscle: j['muscle'] as String? ?? 'Geral',
        sets: ((j['sets'] as num?)?.toInt() ?? 3).clamp(1, 10),
        reps: ((j['reps'] as num?)?.toInt() ?? 10).clamp(1, 999),
        kg: ((j['kg'] as num?)?.toDouble() ?? 0).clamp(0, 9999),
      );

  RoutineExercise copy() => RoutineExercise(id: id, name: name, muscle: muscle, sets: sets, reps: reps, kg: kg);
}

class Routine {
  Routine({required this.id, required this.name, this.subtitle = '', List<RoutineExercise>? exercises})
      : exercises = exercises ?? [];

  final String id;
  String name;
  String subtitle;
  final List<RoutineExercise> exercises;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'subtitle': subtitle,
        'exercises': exercises.map((e) => e.toJson()).toList(),
      };

  factory Routine.fromJson(Map<String, dynamic> j) => Routine(
        id: j['id'] as String? ?? 'r${DateTime.now().microsecondsSinceEpoch}',
        name: j['name'] as String? ?? tr('Treino', 'Workout', 'Entrenamiento'),
        subtitle: j['subtitle'] as String? ?? '',
        exercises: (j['exercises'] as List? ?? const [])
            .map((e) => RoutineExercise.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  Routine copy() => Routine(
        id: id, name: name, subtitle: subtitle,
        exercises: exercises.map((e) => e.copy()).toList(),
      );

  String get displayName => switch (id) {
        'push' => tr('Push', 'Push', 'Push'),
        'pull' => tr('Pull', 'Pull', 'Pull'),
        'legs' => tr('Perna', 'Legs', 'Pierna'),
        _ => name,
      };

  String get displaySubtitle {
    if (exercises.isEmpty) return subtitle.isNotEmpty ? subtitle : tr('Sem exercícios', 'No exercises', 'Sin ejercicios');
    final muscles = <String>[];
    for (final e in exercises) {
      final m = muscleName(e.muscle);
      if (!muscles.contains(m)) muscles.add(m);
      if (muscles.length == 3) break;
    }
    return muscles.join(' · ');
  }
}

List<Routine> defaultRoutines() => [
      Routine(id: 'push', name: 'Push', subtitle: 'Peito · ombro · tríceps', exercises: [
        RoutineExercise(id: 'supino_reto', name: 'Supino reto', muscle: 'Peito', sets: 4, reps: 8, kg: 24),
        RoutineExercise(id: 'supino_inclinado', name: 'Supino inclinado', muscle: 'Peito', sets: 3, reps: 10, kg: 18),
        RoutineExercise(id: 'desenvolvimento_halteres', name: 'Desenvolvimento com halteres', muscle: 'Ombro', sets: 3, reps: 10, kg: 14),
        RoutineExercise(id: 'elevacao_lateral', name: 'Elevação lateral', muscle: 'Ombro', sets: 3, reps: 12, kg: 8),
        RoutineExercise(id: 'triceps_corda', name: 'Tríceps na corda', muscle: 'Tríceps', sets: 3, reps: 12, kg: 22),
      ]),
      Routine(id: 'pull', name: 'Pull', subtitle: 'Costas · bíceps', exercises: [
        RoutineExercise(id: 'barra_fixa', name: 'Barra fixa', muscle: 'Costas', sets: 3, reps: 8, kg: 0),
        RoutineExercise(id: 'remada_curvada', name: 'Remada curvada com barra', muscle: 'Costas', sets: 4, reps: 8, kg: 40),
        RoutineExercise(id: 'puxada_frontal', name: 'Puxada frontal', muscle: 'Costas', sets: 3, reps: 10, kg: 45),
        RoutineExercise(id: 'rosca_direta', name: 'Rosca direta com barra', muscle: 'Bíceps', sets: 3, reps: 10, kg: 14),
      ]),
      Routine(id: 'legs', name: 'Perna', subtitle: 'Quadríceps · posterior · panturrilha', exercises: [
        RoutineExercise(id: 'agachamento_livre', name: 'Agachamento livre', muscle: 'Quadríceps', sets: 4, reps: 6, kg: 80),
        RoutineExercise(id: 'leg_press', name: 'Leg press 45°', muscle: 'Quadríceps', sets: 3, reps: 10, kg: 120),
        RoutineExercise(id: 'stiff_barra', name: 'Stiff com barra', muscle: 'Posterior', sets: 3, reps: 10, kg: 60),
        RoutineExercise(id: 'panturrilha_em_pe', name: 'Panturrilha em pé', muscle: 'Panturrilha', sets: 4, reps: 12, kg: 60),
      ]),
    ];

// Compatibilidade de nomes antigos usados no código.
String templateDisplayName(Routine t) => t.displayName;
String templateSubtitle(Routine t) => t.displaySubtitle;

/// Nome de exibição do grupo muscular (os dados são salvos em português).
String muscleName(String raw) => switch (raw) {
      'Peito' => tr('Peito', 'Chest', 'Pecho'),
      'Costas' => tr('Costas', 'Back', 'Espalda'),
      'Ombro' => tr('Ombros', 'Shoulders', 'Hombros'),
      'Bíceps' => tr('Bíceps', 'Biceps', 'Bíceps'),
      'Tríceps' => tr('Tríceps', 'Triceps', 'Tríceps'),
      'Quadríceps' => tr('Quadríceps', 'Quads', 'Cuádriceps'),
      'Posterior' => tr('Posterior', 'Hamstrings', 'Isquios'),
      'Glúteos' => tr('Glúteos', 'Glutes', 'Glúteos'),
      'Panturrilha' => tr('Panturrilha', 'Calves', 'Pantorrillas'),
      'Abdômen' => tr('Abdômen', 'Abs', 'Abdomen'),
      'Lombar' => tr('Lombar', 'Lower back', 'Lumbar'),
      'Antebraço' => tr('Antebraço', 'Forearms', 'Antebrazos'),
      'Corpo todo' => tr('Corpo todo', 'Full body', 'Cuerpo completo'),
      'Geral' => tr('Geral', 'General', 'General'),
      _ => raw,
    };

/// Perfil público de outro usuário (para busca/amizades).
class FriendProfile {
  const FriendProfile({
    required this.userId,
    required this.name,
    required this.email,
    this.bio = '',
    this.link = '',
    this.avatarPreset = 0,
    this.privateProfile = false,
    this.showStats = true,
    this.showHistory = true,
  });

  final String userId;
  final String name;
  final String email;
  final String bio;
  final String link;
  final int avatarPreset;
  final bool privateProfile;
  final bool showStats;
  final bool showHistory;

  String get displayName {
    final n = name.trim();
    if (n.isNotEmpty) return n;
    final at = email.indexOf('@');
    if (at > 0) return email.substring(0, at);
    return tr('Atleta', 'Athlete', 'Atleta');
  }

  factory FriendProfile.fromJson(Map<String, dynamic> j) => FriendProfile(
        userId: j['user_id'] as String? ?? j['userId'] as String? ?? '',
        name: j['name'] as String? ?? '',
        email: j['email'] as String? ?? '',
        bio: j['bio'] as String? ?? '',
        link: j['link'] as String? ?? '',
        avatarPreset: ((j['avatar_preset'] ?? j['avatarPreset']) as num?)?.toInt() ?? 0,
        privateProfile: j['private_profile'] as bool? ?? j['privateProfile'] as bool? ?? false,
        showStats: j['show_stats'] as bool? ?? j['showStats'] as bool? ?? true,
        showHistory: j['show_history'] as bool? ?? j['showHistory'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'name': name,
        'email': email,
        'bio': bio,
        'link': link,
        'avatarPreset': avatarPreset,
        'privateProfile': privateProfile,
        'showStats': showStats,
        'showHistory': showHistory,
      };
}

enum FriendshipStatus { pending, accepted }

class Friendship {
  const Friendship({
    required this.id,
    required this.requesterId,
    required this.addresseeId,
    required this.status,
  });

  final int id;
  final String requesterId;
  final String addresseeId;
  final FriendshipStatus status;

  factory Friendship.fromJson(Map<String, dynamic> j) => Friendship(
        id: (j['id'] as num).toInt(),
        requesterId: j['requester_id'] as String? ?? '',
        addresseeId: j['addressee_id'] as String? ?? '',
        status: (j['status'] as String? ?? 'pending') == 'accepted'
            ? FriendshipStatus.accepted
            : FriendshipStatus.pending,
      );
}
