import 'i18n.dart';

/// Exercício do catálogo (biblioteca) para seleção rápida.
class CatalogExercise {
  const CatalogExercise({
    required this.id,
    required this.namePt,
    required this.nameEn,
    required this.nameEs,
    required this.muscle,
    this.equipment = '',
    this.image = '',
  });

  final String id;
  final String namePt;
  final String nameEn;
  final String nameEs;
  final String muscle; // chave canônica usada pelo app (PT)
  final String equipment;
  final String image; // URL de demonstração

  String get name => tr(namePt, nameEn, nameEs);
}

String _img(String folder) =>
    'https://images.weserv.nl/?url=raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/$folder/0.jpg&w=180&h=180&fit=cover&output=webp&q=70';

final Map<String, CatalogExercise> _catalogIndex = {
  for (final e in exerciseCatalog) e.id: e,
};

CatalogExercise? catalogById(String id) => _catalogIndex[id];

/// Grupos musculares exibidos no seletor (ordem de exibição).
const muscleGroups = <String>[
  'Peito', 'Costas', 'Ombro', 'Bíceps', 'Tríceps',
  'Quadríceps', 'Posterior', 'Glúteos', 'Panturrilha', 'Abdômen', 'Lombar', 'Antebraço', 'Corpo todo',
];

String muscleGroupLabel(String m) => switch (m) {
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
      _ => m,
    };

String equipmentLabel(String e) => switch (e) {
      'barra' => tr('Barra', 'Barbell', 'Barra'),
      'haltere' => tr('Halter', 'Dumbbell', 'Mancuerna'),
      'cabo' => tr('Cabo/Polia', 'Cable', 'Cable/Polea'),
      'maquina' => tr('Máquina', 'Machine', 'Máquina'),
      'peso_corporal' => tr('Peso corporal', 'Bodyweight', 'Peso corporal'),
      'kettlebell' => tr('Kettlebell', 'Kettlebell', 'Kettlebell'),
      'smith' => tr('Smith', 'Smith machine', 'Smith'),
      'outro' => tr('Outro', 'Other', 'Otro'),
      _ => e,
    };

/// Catálogo amplo de exercícios por grupo muscular.
final exerciseCatalog = <CatalogExercise>[
  // ===================== PEITO =====================
  CatalogExercise(id: 'supino_reto', namePt: 'Supino reto com barra', nameEn: 'Barbell Bench Press', nameEs: 'Press de banca con barra', muscle: 'Peito', equipment: 'barra', image: _img('Barbell_Bench_Press_-_Medium_Grip')),
  CatalogExercise(id: 'supino_inclinado', namePt: 'Supino inclinado com barra', nameEn: 'Incline Barbell Bench Press', nameEs: 'Press inclinado con barra', muscle: 'Peito', equipment: 'barra', image: _img('Barbell_Incline_Bench_Press_-_Medium_Grip')),
  CatalogExercise(id: 'supino_declinado', namePt: 'Supino declinado com barra', nameEn: 'Decline Barbell Bench Press', nameEs: 'Press declinado con barra', muscle: 'Peito', equipment: 'barra', image: _img('Decline_Barbell_Bench_Press')),
  CatalogExercise(id: 'supino_halteres', namePt: 'Supino reto com halteres', nameEn: 'Dumbbell Bench Press', nameEs: 'Press con mancuernas', muscle: 'Peito', equipment: 'haltere', image: _img('Dumbbell_Bench_Press')),
  CatalogExercise(id: 'supino_inclinado_halteres', namePt: 'Supino inclinado com halteres', nameEn: 'Incline Dumbbell Press', nameEs: 'Press inclinado con mancuernas', muscle: 'Peito', equipment: 'haltere', image: _img('Incline_Dumbbell_Press')),
  CatalogExercise(id: 'supino_declinado_halteres', namePt: 'Supino declinado com halteres', nameEn: 'Decline Dumbbell Press', nameEs: 'Press declinado con mancuernas', muscle: 'Peito', equipment: 'haltere', image: _img('Decline_Dumbbell_Bench_Press')),
  CatalogExercise(id: 'supino_maquina', namePt: 'Supino na máquina', nameEn: 'Machine Chest Press', nameEs: 'Press de pecho en máquina', muscle: 'Peito', equipment: 'maquina', image: _img('Machine_Bench_Press')),
  CatalogExercise(id: 'supino_inclinado_maquina', namePt: 'Supino inclinado na máquina', nameEn: 'Incline Machine Press', nameEs: 'Press inclinado en máquina', muscle: 'Peito', equipment: 'maquina', image: _img('Hammer_Grip_Incline_DB_Bench_Press')),
  CatalogExercise(id: 'supino_smith', namePt: 'Supino no Smith', nameEn: 'Smith Machine Bench Press', nameEs: 'Press en Smith', muscle: 'Peito', equipment: 'smith', image: _img('Smith_Machine_Bench_Press')),
  CatalogExercise(id: 'supino_inclinado_smith', namePt: 'Supino inclinado no Smith', nameEn: 'Smith Incline Press', nameEs: 'Press inclinado en Smith', muscle: 'Peito', equipment: 'smith', image: _img('Smith_Machine_Incline_Bench_Press')),
  CatalogExercise(id: 'crucifixo', namePt: 'Crucifixo com halteres', nameEn: 'Dumbbell Flyes', nameEs: 'Aperturas con mancuernas', muscle: 'Peito', equipment: 'haltere', image: _img('Dumbbell_Flyes')),
  CatalogExercise(id: 'crucifixo_inclinado', namePt: 'Crucifixo inclinado com halteres', nameEn: 'Incline Dumbbell Flyes', nameEs: 'Aperturas inclinadas', muscle: 'Peito', equipment: 'haltere', image: _img('Incline_Dumbbell_Flyes')),
  CatalogExercise(id: 'crucifixo_declinado', namePt: 'Crucifixo declinado', nameEn: 'Decline Dumbbell Flyes', nameEs: 'Aperturas declinadas', muscle: 'Peito', equipment: 'haltere', image: _img('Decline_Dumbbell_Flyes')),
  CatalogExercise(id: 'crossover', namePt: 'Crossover no cabo (meio)', nameEn: 'Cable Crossover', nameEs: 'Cruce de poleas', muscle: 'Peito', equipment: 'cabo', image: _img('Cable_Crossover')),
  CatalogExercise(id: 'crossover_alto', namePt: 'Crossover polia alta (foco inferior)', nameEn: 'High Cable Crossover', nameEs: 'Cruce de poleas alto', muscle: 'Peito', equipment: 'cabo', image: _img('Cable_Crossover')),
  CatalogExercise(id: 'crossover_baixo', namePt: 'Crossover polia baixa (foco superior)', nameEn: 'Low Cable Crossover', nameEs: 'Cruce de poleas bajo', muscle: 'Peito', equipment: 'cabo', image: _img('Low_Cable_Crossover')),
  CatalogExercise(id: 'crucifixo_cabo', namePt: 'Crucifixo no cabo', nameEn: 'Cable Fly', nameEs: 'Aperturas en cable', muscle: 'Peito', equipment: 'cabo', image: _img('Cable_Crossover')),
  CatalogExercise(id: 'peck_deck', namePt: 'Peck deck / voador', nameEn: 'Pec Deck', nameEs: 'Pec deck', muscle: 'Peito', equipment: 'maquina', image: _img('Butterfly')),
  CatalogExercise(id: 'flexao', namePt: 'Flexão de braços', nameEn: 'Push-Up', nameEs: 'Flexiones', muscle: 'Peito', equipment: 'peso_corporal', image: _img('Pushups')),
  CatalogExercise(id: 'flexao_inclinada', namePt: 'Flexão inclinada', nameEn: 'Incline Push-Up', nameEs: 'Flexión inclinada', muscle: 'Peito', equipment: 'peso_corporal', image: _img('Incline_Push-Up')),
  CatalogExercise(id: 'flexao_declinado', namePt: 'Flexão declinada', nameEn: 'Decline Push-Up', nameEs: 'Flexión declinada', muscle: 'Peito', equipment: 'peso_corporal', image: _img('Decline_Push-Up')),
  CatalogExercise(id: 'mergulho_peito', namePt: 'Mergulho nas paralelas (foco peito)', nameEn: 'Chest Dips', nameEs: 'Fondos para pecho', muscle: 'Peito', equipment: 'peso_corporal', image: _img('Dips_-_Chest_Version')),
  CatalogExercise(id: 'pullover', namePt: 'Pullover com halter', nameEn: 'Dumbbell Pullover', nameEs: 'Pullover con mancuerna', muscle: 'Peito', equipment: 'haltere', image: _img('Bent-Arm_Dumbbell_Pullover')),
  CatalogExercise(id: 'pullover_barra', namePt: 'Pullover com barra', nameEn: 'Barbell Pullover', nameEs: 'Pullover con barra', muscle: 'Peito', equipment: 'barra', image: _img('Bent-Arm_Barbell_Pullover')),
  CatalogExercise(id: 'supino_fechado_halter', namePt: 'Supino com halteres pegada neutra', nameEn: 'Neutral Grip Dumbbell Press', nameEs: 'Press neutro con mancuernas', muscle: 'Peito', equipment: 'haltere', image: _img('Hammer_Grip_Incline_DB_Bench_Press')),

  // ===================== COSTAS =====================
  CatalogExercise(id: 'barra_fixa', namePt: 'Barra fixa (pronada)', nameEn: 'Pull-Up', nameEs: 'Dominadas', muscle: 'Costas', equipment: 'peso_corporal', image: _img('Pullups')),
  CatalogExercise(id: 'barra_fixa_supinada', namePt: 'Barra fixa supinada (chin-up)', nameEn: 'Chin-Up', nameEs: 'Dominada supina', muscle: 'Costas', equipment: 'peso_corporal', image: _img('Chin-Up')),
  CatalogExercise(id: 'barra_fixa_neutra', namePt: 'Barra fixa pegada neutra', nameEn: 'Neutral Grip Pull-Up', nameEs: 'Dominada neutra', muscle: 'Costas', equipment: 'peso_corporal', image: _img('Pullups')),
  CatalogExercise(id: 'puxada_frontal', namePt: 'Puxada frontal (aberta)', nameEn: 'Wide-Grip Lat Pulldown', nameEs: 'Jalón al pecho agarre ancho', muscle: 'Costas', equipment: 'cabo', image: _img('Wide-Grip_Lat_Pulldown')),
  CatalogExercise(id: 'puxada_supinada', namePt: 'Puxada frontal supinada', nameEn: 'Underhand Lat Pulldown', nameEs: 'Jalón supino', muscle: 'Costas', equipment: 'cabo', image: _img('Underhand_Cable_Pulldowns')),
  CatalogExercise(id: 'puxada_triangulo', namePt: 'Puxada triângulo (pegada fechada)', nameEn: 'Close-Grip Lat Pulldown', nameEs: 'Jalón agarre cerrado', muscle: 'Costas', equipment: 'cabo', image: _img('Close-Grip_Front_Lat_Pulldown')),
  CatalogExercise(id: 'puxada_neutra', namePt: 'Puxada pegada neutra', nameEn: 'Neutral Grip Pulldown', nameEs: 'Jalón agarre neutro', muscle: 'Costas', equipment: 'cabo', image: _img('Close-Grip_Front_Lat_Pulldown')),
  CatalogExercise(id: 'puxada_atras', namePt: 'Puxada por trás', nameEn: 'Behind-the-Neck Pulldown', nameEs: 'Jalón tras nuca', muscle: 'Costas', equipment: 'cabo', image: _img('Wide-Grip_Pulldown_Behind_The_Neck')),
  CatalogExercise(id: 'remada_curvada', namePt: 'Remada curvada com barra', nameEn: 'Barbell Bent-Over Row', nameEs: 'Remo con barra', muscle: 'Costas', equipment: 'barra', image: _img('Bent_Over_Barbell_Row')),
  CatalogExercise(id: 'remada_curvada_supinada', namePt: 'Remada curvada supinada', nameEn: 'Reverse-Grip Barbell Row', nameEs: 'Remo con barra supino', muscle: 'Costas', equipment: 'barra', image: _img('Reverse_Grip_Bent-Over_Rows')),
  CatalogExercise(id: 'remada_unilateral', namePt: 'Remada unilateral com halter', nameEn: 'One-Arm Dumbbell Row', nameEs: 'Remo con mancuerna a una mano', muscle: 'Costas', equipment: 'haltere', image: _img('One-Arm_Dumbbell_Row')),
  CatalogExercise(id: 'remada_cavalinho', namePt: 'Remada cavalinho (T-bar)', nameEn: 'T-Bar Row', nameEs: 'Remo en T', muscle: 'Costas', equipment: 'barra', image: _img('T-Bar_Row_with_Handle')),
  CatalogExercise(id: 'remada_baixa', namePt: 'Remada baixa no cabo (sentado)', nameEn: 'Seated Cable Row', nameEs: 'Remo en polea baja', muscle: 'Costas', equipment: 'cabo', image: _img('Seated_Cable_Rows')),
  CatalogExercise(id: 'remada_baixa_neutra', namePt: 'Remada baixa pegada neutra', nameEn: 'Neutral Seated Row', nameEs: 'Remo bajo neutro', muscle: 'Costas', equipment: 'cabo', image: _img('Seated_Cable_Rows')),
  CatalogExercise(id: 'remada_maquina', namePt: 'Remada na máquina', nameEn: 'Machine Row', nameEs: 'Remo en máquina', muscle: 'Costas', equipment: 'maquina', image: _img('Leverage_Iso_Row')),
  CatalogExercise(id: 'remada_maquina_unilateral', namePt: 'Remada unilateral na máquina', nameEn: 'One-Arm Machine Row', nameEs: 'Remo unilateral en máquina', muscle: 'Costas', equipment: 'maquina', image: _img('Lying_T-Bar_Row')),
  CatalogExercise(id: 'remada_halteres_inclinada', namePt: 'Remada com halteres inclinada', nameEn: 'Bent-Over Dumbbell Row', nameEs: 'Remo inclinado con mancuernas', muscle: 'Costas', equipment: 'haltere', image: _img('Bent_Over_Two-Dumbbell_Row')),
  CatalogExercise(id: 'remada_smith', namePt: 'Remada no Smith', nameEn: 'Smith Machine Row', nameEs: 'Remo en Smith', muscle: 'Costas', equipment: 'smith', image: _img('Smith_Machine_Bent_Over_Row')),
  CatalogExercise(id: 'remada_unilateral_cabo', namePt: 'Remada unilateral no cabo', nameEn: 'Single-Arm Cable Row', nameEs: 'Remo unilateral en cable', muscle: 'Costas', equipment: 'cabo', image: _img('Seated_One-arm_Cable_Pulley_Rows')),
  CatalogExercise(id: 'pulldown_bracos_retos', namePt: 'Pulldown com braços retos', nameEn: 'Straight-Arm Pulldown', nameEs: 'Jalón con brazos rectos', muscle: 'Costas', equipment: 'cabo', image: _img('Straight-Arm_Pulldown')),
  CatalogExercise(id: 'pullover_maquina', namePt: 'Pullover na máquina', nameEn: 'Machine Pullover', nameEs: 'Pullover en máquina', muscle: 'Costas', equipment: 'maquina', image: _img('Leverage_High_Row')),
  CatalogExercise(id: 'levantamento_terra', namePt: 'Levantamento terra', nameEn: 'Deadlift', nameEs: 'Peso muerto', muscle: 'Costas', equipment: 'barra', image: _img('Barbell_Deadlift')),
  CatalogExercise(id: 'remada_pendlay', namePt: 'Remada Pendlay', nameEn: 'Pendlay Row', nameEs: 'Remo Pendlay', muscle: 'Costas', equipment: 'barra', image: _img('Bent_Over_Barbell_Row')),
  CatalogExercise(id: 'encolhimento_barra', namePt: 'Encolhimento com barra', nameEn: 'Barbell Shrug', nameEs: 'Encogimiento con barra', muscle: 'Costas', equipment: 'barra', image: _img('Barbell_Shrug')),
  CatalogExercise(id: 'pulldown_unilateral', namePt: 'Puxada unilateral no cabo', nameEn: 'Single-Arm Lat Pulldown', nameEs: 'Jalón unilateral', muscle: 'Costas', equipment: 'cabo', image: _img('One_Handed_Hang')),

  // ===================== OMBRO =====================
  CatalogExercise(id: 'desenvolvimento_militar', namePt: 'Desenvolvimento militar (barra)', nameEn: 'Overhead Press', nameEs: 'Press militar', muscle: 'Ombro', equipment: 'barra', image: _img('Standing_Military_Press')),
  CatalogExercise(id: 'desenvolvimento_halteres', namePt: 'Desenvolvimento com halteres', nameEn: 'Dumbbell Shoulder Press', nameEs: 'Press con mancuernas', muscle: 'Ombro', equipment: 'haltere', image: _img('Dumbbell_Shoulder_Press')),
  CatalogExercise(id: 'desenvolvimento_arnold', namePt: 'Desenvolvimento Arnold', nameEn: 'Arnold Press', nameEs: 'Press Arnold', muscle: 'Ombro', equipment: 'haltere', image: _img('Arnold_Dumbbell_Press')),
  CatalogExercise(id: 'desenvolvimento_maquina', namePt: 'Desenvolvimento na máquina', nameEn: 'Machine Shoulder Press', nameEs: 'Press de hombro en máquina', muscle: 'Ombro', equipment: 'maquina', image: _img('Machine_Shoulder_(Military)_Press')),
  CatalogExercise(id: 'desenvolvimento_smith', namePt: 'Desenvolvimento no Smith', nameEn: 'Smith Shoulder Press', nameEs: 'Press de hombro en Smith', muscle: 'Ombro', equipment: 'smith', image: _img('Smith_Machine_Overhead_Shoulder_Press')),
  CatalogExercise(id: 'desenvolvimento_sentado_barra', namePt: 'Desenvolvimento sentado com barra', nameEn: 'Seated Barbell Press', nameEs: 'Press sentado con barra', muscle: 'Ombro', equipment: 'barra', image: _img('Seated_Barbell_Military_Press')),
  CatalogExercise(id: 'elevacao_lateral', namePt: 'Elevação lateral com halteres', nameEn: 'Lateral Raise', nameEs: 'Elevación lateral', muscle: 'Ombro', equipment: 'haltere', image: _img('Side_Lateral_Raise')),
  CatalogExercise(id: 'elevacao_lateral_cabo', namePt: 'Elevação lateral no cabo', nameEn: 'Cable Lateral Raise', nameEs: 'Elevación lateral en cable', muscle: 'Ombro', equipment: 'cabo', image: _img('Cable_Seated_Lateral_Raise')),
  CatalogExercise(id: 'elevacao_lateral_maquina', namePt: 'Elevação lateral na máquina', nameEn: 'Machine Lateral Raise', nameEs: 'Elevación lateral en máquina', muscle: 'Ombro', equipment: 'maquina', image: _img('Lateral_Raise_-_With_Dumbbells')),
  CatalogExercise(id: 'elevacao_frontal', namePt: 'Elevação frontal com halteres', nameEn: 'Front Raise', nameEs: 'Elevación frontal', muscle: 'Ombro', equipment: 'haltere', image: _img('Front_Dumbbell_Raise')),
  CatalogExercise(id: 'elevacao_frontal_barra', namePt: 'Elevação frontal com barra', nameEn: 'Barbell Front Raise', nameEs: 'Elevación frontal con barra', muscle: 'Ombro', equipment: 'barra', image: _img('Front_Barbell_Raise')),
  CatalogExercise(id: 'elevacao_frontal_cabo', namePt: 'Elevação frontal no cabo', nameEn: 'Cable Front Raise', nameEs: 'Elevación frontal en cable', muscle: 'Ombro', equipment: 'cabo', image: _img('Front_Cable_Raise')),
  CatalogExercise(id: 'crucifixo_inverso', namePt: 'Crucifixo inverso com halteres', nameEn: 'Reverse Fly', nameEs: 'Pájaros con mancuernas', muscle: 'Ombro', equipment: 'haltere', image: _img('Reverse_Flyes')),
  CatalogExercise(id: 'crucifixo_inverso_cabo', namePt: 'Crucifixo inverso no cabo', nameEn: 'Cable Reverse Fly', nameEs: 'Pájaros en cable', muscle: 'Ombro', equipment: 'cabo', image: _img('Cable_Rear_Delt_Fly')),
  CatalogExercise(id: 'crucifixo_inverso_maquina', namePt: 'Crucifixo inverso na máquina', nameEn: 'Reverse Pec Deck', nameEs: 'Pájaros en máquina', muscle: 'Ombro', equipment: 'maquina', image: _img('Reverse_Machine_Flyes')),
  CatalogExercise(id: 'face_pull', namePt: 'Face pull', nameEn: 'Face Pull', nameEs: 'Face pull', muscle: 'Ombro', equipment: 'cabo', image: _img('Face_Pull')),
  CatalogExercise(id: 'remada_alta', namePt: 'Remada alta com barra', nameEn: 'Upright Row', nameEs: 'Remo al mentón', muscle: 'Ombro', equipment: 'barra', image: _img('Upright_Barbell_Row')),
  CatalogExercise(id: 'remada_alta_halteres', namePt: 'Remada alta com halteres', nameEn: 'Dumbbell Upright Row', nameEs: 'Remo al mentón con mancuernas', muscle: 'Ombro', equipment: 'haltere', image: _img('Upright_Row_-_With_Dumbbells')),
  CatalogExercise(id: 'encolhimento', namePt: 'Encolhimento com halteres', nameEn: 'Dumbbell Shrug', nameEs: 'Encogimiento con mancuernas', muscle: 'Ombro', equipment: 'haltere', image: _img('Dumbbell_Shrug')),
  CatalogExercise(id: 'encolhimento_maquina', namePt: 'Encolhimento na máquina', nameEn: 'Machine Shrug', nameEs: 'Encogimiento en máquina', muscle: 'Ombro', equipment: 'maquina', image: _img('Leverage_Shrug')),

  // ===================== BÍCEPS =====================
  CatalogExercise(id: 'rosca_direta', namePt: 'Rosca direta com barra', nameEn: 'Barbell Curl', nameEs: 'Curl con barra', muscle: 'Bíceps', equipment: 'barra', image: _img('Barbell_Curl')),
  CatalogExercise(id: 'rosca_direta_barra_w', namePt: 'Rosca direta barra W (EZ)', nameEn: 'EZ-Bar Curl', nameEs: 'Curl con barra EZ', muscle: 'Bíceps', equipment: 'barra', image: _img('EZ-Bar_Curl')),
  CatalogExercise(id: 'rosca_alternada', namePt: 'Rosca alternada com halteres', nameEn: 'Dumbbell Curl', nameEs: 'Curl alterno con mancuernas', muscle: 'Bíceps', equipment: 'haltere', image: _img('Dumbbell_Bicep_Curl')),
  CatalogExercise(id: 'rosca_simultanea', namePt: 'Rosca simultânea com halteres', nameEn: 'Seated Dumbbell Curl', nameEs: 'Curl simultáneo con mancuernas', muscle: 'Bíceps', equipment: 'haltere', image: _img('Dumbbell_Alternate_Bicep_Curl')),
  CatalogExercise(id: 'rosca_martelo', namePt: 'Rosca martelo', nameEn: 'Hammer Curl', nameEs: 'Curl martillo', muscle: 'Bíceps', equipment: 'haltere', image: _img('Hammer_Curls')),
  CatalogExercise(id: 'rosca_martelo_corda', namePt: 'Rosca martelo na corda (cabo)', nameEn: 'Rope Hammer Curl', nameEs: 'Curl martillo en cuerda', muscle: 'Bíceps', equipment: 'cabo', image: _img('Cable_Hammer_Curls_-_Rope_Attachment')),
  CatalogExercise(id: 'rosca_scott', namePt: 'Rosca Scott com barra', nameEn: 'Preacher Curl', nameEs: 'Curl predicador con barra', muscle: 'Bíceps', equipment: 'barra', image: _img('Preacher_Curl')),
  CatalogExercise(id: 'rosca_scott_halter', namePt: 'Rosca Scott com halter', nameEn: 'One-Arm Dumbbell Preacher Curl', nameEs: 'Curl predicador con mancuerna', muscle: 'Bíceps', equipment: 'haltere', image: _img('One_Arm_Dumbbell_Preacher_Curl')),
  CatalogExercise(id: 'rosca_scott_maquina', namePt: 'Rosca Scott na máquina', nameEn: 'Machine Preacher Curl', nameEs: 'Curl predicador en máquina', muscle: 'Bíceps', equipment: 'maquina', image: _img('Machine_Preacher_Curls')),
  CatalogExercise(id: 'rosca_concentrada', namePt: 'Rosca concentrada', nameEn: 'Concentration Curl', nameEs: 'Curl de concentración', muscle: 'Bíceps', equipment: 'haltere', image: _img('Concentration_Curls')),
  CatalogExercise(id: 'rosca_cabo', namePt: 'Rosca no cabo (barra reta)', nameEn: 'Cable Curl', nameEs: 'Curl en cable', muscle: 'Bíceps', equipment: 'cabo', image: _img('Cable_Curl')),
  CatalogExercise(id: 'rosca_cabo_unilateral', namePt: 'Rosca unilateral no cabo', nameEn: 'Single-Arm Cable Curl', nameEs: 'Curl unilateral en cable', muscle: 'Bíceps', equipment: 'cabo', image: _img('Standing_One-Arm_Cable_Curl')),
  CatalogExercise(id: 'rosca_inclinada', namePt: 'Rosca inclinada com halteres', nameEn: 'Incline Dumbbell Curl', nameEs: 'Curl inclinado', muscle: 'Bíceps', equipment: 'haltere', image: _img('Incline_Dumbbell_Curl')),
  CatalogExercise(id: 'rosca_punho', namePt: 'Rosca inversa (antebraço/bíceps)', nameEn: 'Reverse Curl', nameEs: 'Curl inverso', muscle: 'Bíceps', equipment: 'barra', image: _img('Reverse_Barbell_Curl')),
  CatalogExercise(id: 'rosca_21', namePt: 'Rosca 21', nameEn: '21s Bicep Curl', nameEs: 'Curl 21', muscle: 'Bíceps', equipment: 'barra', image: _img('Barbell_Curl')),
  CatalogExercise(id: 'rosca_aranha', namePt: 'Rosca aranha (spider curl)', nameEn: 'Spider Curl', nameEs: 'Curl araña', muscle: 'Bíceps', equipment: 'barra', image: _img('Spider_Curl')),

  // ===================== TRÍCEPS =====================
  CatalogExercise(id: 'triceps_corda', namePt: 'Tríceps na corda (polia)', nameEn: 'Rope Pushdown', nameEs: 'Extensión de tríceps con cuerda', muscle: 'Tríceps', equipment: 'cabo', image: _img('Triceps_Pushdown_-_Rope_Attachment')),
  CatalogExercise(id: 'triceps_barra', namePt: 'Tríceps na barra reta (polia)', nameEn: 'Triceps Pushdown', nameEs: 'Extensión de tríceps en polea', muscle: 'Tríceps', equipment: 'cabo', image: _img('Triceps_Pushdown')),
  CatalogExercise(id: 'triceps_barra_v', namePt: 'Tríceps na barra V (polia)', nameEn: 'V-Bar Pushdown', nameEs: 'Extensión con barra V', muscle: 'Tríceps', equipment: 'cabo', image: _img('Triceps_Pushdown_-_V-Bar_Attachment')),
  CatalogExercise(id: 'triceps_unilateral_cabo', namePt: 'Tríceps unilateral no cabo', nameEn: 'Single-Arm Cable Pushdown', nameEs: 'Extensión unilateral en cable', muscle: 'Tríceps', equipment: 'cabo', image: _img('Triceps_Pushdown')),
  CatalogExercise(id: 'triceps_testa', namePt: 'Tríceps testa com barra', nameEn: 'Lying Triceps Extension', nameEs: 'Extensión de tríceps acostado', muscle: 'Tríceps', equipment: 'barra', image: _img('Lying_Triceps_Press')),
  CatalogExercise(id: 'triceps_testa_halteres', namePt: 'Tríceps testa com halteres', nameEn: 'Dumbbell Skull Crusher', nameEs: 'Rompecráneos con mancuernas', muscle: 'Tríceps', equipment: 'haltere', image: _img('Lying_Dumbbell_Tricep_Extension')),
  CatalogExercise(id: 'triceps_testa_barra_w', namePt: 'Tríceps testa barra W (skull crusher)', nameEn: 'EZ-Bar Skull Crusher', nameEs: 'Rompecráneos con barra EZ', muscle: 'Tríceps', equipment: 'barra', image: _img('EZ-Bar_Skullcrusher')),
  CatalogExercise(id: 'triceps_frances', namePt: 'Tríceps francês com halter', nameEn: 'Dumbbell Overhead Triceps Extension', nameEs: 'Extensión de tríceps sobre la cabeza (mancuerna)', muscle: 'Tríceps', equipment: 'haltere', image: _img('Standing_Dumbbell_Triceps_Extension')),
  CatalogExercise(id: 'triceps_frances_barra', namePt: 'Tríceps francês com barra', nameEn: 'Barbell Overhead Triceps Extension', nameEs: 'Extensión de tríceps con barra', muscle: 'Tríceps', equipment: 'barra', image: _img('Standing_Overhead_Barbell_Triceps_Extension')),
  CatalogExercise(id: 'triceps_frances_corda', namePt: 'Tríceps francês na polia (corda)', nameEn: 'Cable Overhead Triceps Extension (Rope)', nameEs: 'Extensión de tríceps en polea (cuerda)', muscle: 'Tríceps', equipment: 'cabo', image: _img('Cable_Rope_Overhead_Triceps_Extension')),
  CatalogExercise(id: 'triceps_frances_cabo', namePt: 'Tríceps francês na polia (barra)', nameEn: 'Cable Overhead Triceps Extension', nameEs: 'Extensión de tríceps en polea', muscle: 'Tríceps', equipment: 'cabo', image: _img('Standing_Overhead_Barbell_Triceps_Extension')),
  CatalogExercise(id: 'triceps_frances_unilateral', namePt: 'Tríceps francês unilateral (halter)', nameEn: 'One-Arm Overhead Extension', nameEs: 'Extensión unilateral sobre la cabeza', muscle: 'Tríceps', equipment: 'haltere', image: _img('Seated_Triceps_Press')),
  CatalogExercise(id: 'triceps_frances_unilateral_cabo', namePt: 'Tríceps francês unilateral na polia', nameEn: 'Single-Arm Cable Overhead Extension', nameEs: 'Extensión unilateral en polea', muscle: 'Tríceps', equipment: 'cabo', image: _img('One_Arm_Tricep_Extension_-_Cable')),
  CatalogExercise(id: 'mergulho_banco', namePt: 'Mergulho no banco', nameEn: 'Bench Dips', nameEs: 'Fondos en banco', muscle: 'Tríceps', equipment: 'peso_corporal', image: _img('Bench_Dips')),
  CatalogExercise(id: 'paralelas', namePt: 'Paralelas (foco tríceps)', nameEn: 'Triceps Dips', nameEs: 'Fondos en paralelas', muscle: 'Tríceps', equipment: 'peso_corporal', image: _img('Dips_-_Triceps_Version')),
  CatalogExercise(id: 'supino_fechado', namePt: 'Supino pegada fechada', nameEn: 'Close-Grip Bench Press', nameEs: 'Press de banca agarre cerrado', muscle: 'Tríceps', equipment: 'barra', image: _img('Close-Grip_Barbell_Bench_Press')),
  CatalogExercise(id: 'triceps_coice', namePt: 'Tríceps coice com halter', nameEn: 'Triceps Kickback', nameEs: 'Patada de tríceps', muscle: 'Tríceps', equipment: 'haltere', image: _img('Tricep_Dumbbell_Kickback')),
  CatalogExercise(id: 'triceps_coice_cabo', namePt: 'Tríceps coice no cabo', nameEn: 'Cable Kickback', nameEs: 'Patada de tríceps en cable', muscle: 'Tríceps', equipment: 'cabo', image: _img('Cable_Kickback')),
  CatalogExercise(id: 'triceps_maquina', namePt: 'Tríceps na máquina', nameEn: 'Machine Triceps Extension', nameEs: 'Extensión de tríceps en máquina', muscle: 'Tríceps', equipment: 'maquina', image: _img('Machine_Triceps_Extension')),

  // ===================== QUADRÍCEPS =====================
  CatalogExercise(id: 'agachamento_livre', namePt: 'Agachamento livre com barra', nameEn: 'Barbell Squat', nameEs: 'Sentadilla con barra', muscle: 'Quadríceps', equipment: 'barra', image: _img('Barbell_Full_Squat')),
  CatalogExercise(id: 'agachamento_frontal', namePt: 'Agachamento frontal', nameEn: 'Front Squat', nameEs: 'Sentadilla frontal', muscle: 'Quadríceps', equipment: 'barra', image: _img('Front_Barbell_Squat')),
  CatalogExercise(id: 'agachamento_hack', namePt: 'Agachamento hack', nameEn: 'Hack Squat', nameEs: 'Sentadilla hack', muscle: 'Quadríceps', equipment: 'maquina', image: _img('Hack_Squat')),
  CatalogExercise(id: 'agachamento_goblet', namePt: 'Agachamento goblet', nameEn: 'Goblet Squat', nameEs: 'Sentadilla goblet', muscle: 'Quadríceps', equipment: 'haltere', image: _img('Goblet_Squat')),
  CatalogExercise(id: 'agachamento_smith', namePt: 'Agachamento no Smith', nameEn: 'Smith Machine Squat', nameEs: 'Sentadilla en Smith', muscle: 'Quadríceps', equipment: 'smith', image: _img('Smith_Machine_Squat')),
  CatalogExercise(id: 'agachamento_sumô', namePt: 'Agachamento sumô', nameEn: 'Sumo Squat', nameEs: 'Sentadilla sumo', muscle: 'Quadríceps', equipment: 'haltere', image: _img('Plie_Dumbbell_Squat')),
  CatalogExercise(id: 'agachamento_bulgaro', namePt: 'Agachamento búlgaro', nameEn: 'Bulgarian Split Squat', nameEs: 'Sentadilla búlgara', muscle: 'Quadríceps', equipment: 'haltere', image: _img('Single_Leg_Squat')),
  CatalogExercise(id: 'leg_press', namePt: 'Leg press 45°', nameEn: 'Leg Press', nameEs: 'Prensa de piernas 45°', muscle: 'Quadríceps', equipment: 'maquina', image: _img('Leg_Press')),
  CatalogExercise(id: 'leg_press_horizontal', namePt: 'Leg press horizontal', nameEn: 'Seated Leg Press', nameEs: 'Prensa horizontal', muscle: 'Quadríceps', equipment: 'maquina', image: _img('Lever_Seated_Leg_Press')),
  CatalogExercise(id: 'cadeira_extensora', namePt: 'Cadeira extensora', nameEn: 'Leg Extension', nameEs: 'Extensión de piernas', muscle: 'Quadríceps', equipment: 'maquina', image: _img('Leg_Extensions')),
  CatalogExercise(id: 'afundo', namePt: 'Afundo com halteres', nameEn: 'Dumbbell Lunges', nameEs: 'Zancadas con mancuernas', muscle: 'Quadríceps', equipment: 'haltere', image: _img('Dumbbell_Lunges')),
  CatalogExercise(id: 'afundo_barra', namePt: 'Afundo com barra', nameEn: 'Barbell Lunge', nameEs: 'Zancada con barra', muscle: 'Quadríceps', equipment: 'barra', image: _img('Barbell_Lunge')),
  CatalogExercise(id: 'afundo_smith', namePt: 'Afundo no Smith', nameEn: 'Smith Lunge', nameEs: 'Zancada en Smith', muscle: 'Quadríceps', equipment: 'smith', image: _img('Smith_Single-Leg_Split_Squat')),
  CatalogExercise(id: 'passada', namePt: 'Passada / walking lunge', nameEn: 'Walking Lunge', nameEs: 'Zancada caminando', muscle: 'Quadríceps', equipment: 'haltere', image: _img('Dumbbell_Walking_Lunge')),
  CatalogExercise(id: 'sissy_squat', namePt: 'Sissy squat', nameEn: 'Sissy Squat', nameEs: 'Sentadilla sissy', muscle: 'Quadríceps', equipment: 'peso_corporal', image: _img('Weighted_Sissy_Squat')),
  CatalogExercise(id: 'agachamento_livre_halteres', namePt: 'Agachamento com halteres', nameEn: 'Dumbbell Squat', nameEs: 'Sentadilla con mancuernas', muscle: 'Quadríceps', equipment: 'haltere', image: _img('Dumbbell_Squat')),
  CatalogExercise(id: 'step_up_quadriceps', namePt: 'Step up (subida no banco)', nameEn: 'Step-Up', nameEs: 'Subida al banco', muscle: 'Quadríceps', equipment: 'haltere', image: _img('Dumbbell_Step_Ups')),

  // ===================== POSTERIOR =====================
  CatalogExercise(id: 'mesa_flexora', namePt: 'Mesa flexora', nameEn: 'Lying Leg Curl', nameEs: 'Curl femoral acostado', muscle: 'Posterior', equipment: 'maquina', image: _img('Lying_Leg_Curls')),
  CatalogExercise(id: 'cadeira_flexora', namePt: 'Cadeira flexora', nameEn: 'Seated Leg Curl', nameEs: 'Curl femoral sentado', muscle: 'Posterior', equipment: 'maquina', image: _img('Seated_Leg_Curl')),
  CatalogExercise(id: 'flexora_em_pe', namePt: 'Flexora em pé', nameEn: 'Standing Leg Curl', nameEs: 'Curl femoral de pie', muscle: 'Posterior', equipment: 'maquina', image: _img('Standing_Leg_Curl')),
  CatalogExercise(id: 'stiff_barra', namePt: 'Stiff com barra', nameEn: 'Romanian Deadlift (Barbell)', nameEs: 'Peso muerto rumano con barra', muscle: 'Posterior', equipment: 'barra', image: _img('Romanian_Deadlift')),
  CatalogExercise(id: 'stiff_halteres', namePt: 'Stiff com halteres', nameEn: 'Dumbbell Romanian Deadlift', nameEs: 'Peso muerto rumano con mancuernas', muscle: 'Posterior', equipment: 'haltere', image: _img('Stiff-Legged_Dumbbell_Deadlift')),
  CatalogExercise(id: 'stiff_smith', namePt: 'Stiff no Smith', nameEn: 'Smith Romanian Deadlift', nameEs: 'Peso muerto rumano en Smith', muscle: 'Posterior', equipment: 'smith', image: _img('Smith_Machine_Stiff-Legged_Deadlift')),
  CatalogExercise(id: 'bom_dia', namePt: 'Bom dia', nameEn: 'Good Morning', nameEs: 'Buenos días', muscle: 'Posterior', equipment: 'barra', image: _img('Good_Morning')),
  CatalogExercise(id: 'terra_sumo', namePt: 'Levantamento terra sumô', nameEn: 'Sumo Deadlift', nameEs: 'Peso muerto sumo', muscle: 'Posterior', equipment: 'barra', image: _img('Sumo_Deadlift')),
  CatalogExercise(id: 'terra_romeno', namePt: 'Levantamento terra romeno', nameEn: 'Romanian Deadlift', nameEs: 'Peso muerto rumano', muscle: 'Posterior', equipment: 'barra', image: _img('Romanian_Deadlift')),
  CatalogExercise(id: 'kettlebell_swing_posterior', namePt: 'Kettlebell swing (posterior)', nameEn: 'Kettlebell Swing', nameEs: 'Swing con kettlebell', muscle: 'Posterior', equipment: 'kettlebell', image: _img('Kettlebell_Swing')),

  // ===================== GLÚTEOS =====================
  CatalogExercise(id: 'elevacao_pelvica', namePt: 'Elevação pélvica com barra (hip thrust)', nameEn: 'Barbell Hip Thrust', nameEs: 'Hip thrust con barra', muscle: 'Glúteos', equipment: 'barra', image: _img('Barbell_Hip_Thrust')),
  CatalogExercise(id: 'elevacao_pelvica_maquina', namePt: 'Elevação pélvica na máquina', nameEn: 'Machine Hip Thrust', nameEs: 'Hip thrust en máquina', muscle: 'Glúteos', equipment: 'maquina', image: _img('Barbell_Glute_Bridge')),
  CatalogExercise(id: 'gluteo_cabo', namePt: 'Coice no cabo (glúteo)', nameEn: 'Cable Glute Kickback', nameEs: 'Patada de glúteo en cable', muscle: 'Glúteos', equipment: 'cabo', image: _img('One-Legged_Cable_Kickback')),
  CatalogExercise(id: 'gluteo_maquina', namePt: 'Glúteo na máquina (coice)', nameEn: 'Glute Kickback Machine', nameEs: 'Patada de glúteo en máquina', muscle: 'Glúteos', equipment: 'maquina', image: _img('Glute_Kickback')),
  CatalogExercise(id: 'abducao_maquina', namePt: 'Abdução de quadril na máquina', nameEn: 'Hip Abduction Machine', nameEs: 'Abducción en máquina', muscle: 'Glúteos', equipment: 'maquina', image: _img('Thigh_Abductor')),
  CatalogExercise(id: 'aducao_maquina', namePt: 'Adução de quadril na máquina', nameEn: 'Hip Adduction Machine', nameEs: 'Aducción en máquina', muscle: 'Glúteos', equipment: 'maquina', image: _img('Thigh_Adductor')),
  CatalogExercise(id: 'agachamento_sumo', namePt: 'Agachamento sumô com halter', nameEn: 'Sumo Squat', nameEs: 'Sentadilla sumo', muscle: 'Glúteos', equipment: 'haltere', image: _img('Plie_Dumbbell_Squat')),
  CatalogExercise(id: 'passada_gluteo', namePt: 'Passada longa (foco glúteo)', nameEn: 'Long Lunge', nameEs: 'Zancada larga', muscle: 'Glúteos', equipment: 'haltere', image: _img('Dumbbell_Lunges')),
  CatalogExercise(id: 'ponte_gluteo', namePt: 'Ponte de glúteo', nameEn: 'Glute Bridge', nameEs: 'Puente de glúteos', muscle: 'Glúteos', equipment: 'peso_corporal', image: _img('Butt_Lift_(Bridge)')),
  CatalogExercise(id: 'step_up', namePt: 'Step up', nameEn: 'Step-Up', nameEs: 'Subida al banco', muscle: 'Glúteos', equipment: 'haltere', image: _img('Dumbbell_Step_Ups')),
  CatalogExercise(id: 'abducao_cabo', namePt: 'Abdução no cabo', nameEn: 'Cable Hip Abduction', nameEs: 'Abducción en cable', muscle: 'Glúteos', equipment: 'cabo', image: _img('Cable_Hip_Adduction')),

  // ===================== PANTURRILHA =====================
  CatalogExercise(id: 'panturrilha_em_pe', namePt: 'Panturrilha em pé (máquina)', nameEn: 'Standing Calf Raise', nameEs: 'Elevación de talones de pie', muscle: 'Panturrilha', equipment: 'maquina', image: _img('Standing_Calf_Raises')),
  CatalogExercise(id: 'panturrilha_sentado', namePt: 'Panturrilha sentado', nameEn: 'Seated Calf Raise', nameEs: 'Elevación de talones sentado', muscle: 'Panturrilha', equipment: 'maquina', image: _img('Seated_Calf_Raise')),
  CatalogExercise(id: 'panturrilha_leg_press', namePt: 'Panturrilha no leg press', nameEn: 'Leg Press Calf Raise', nameEs: 'Gemelos en prensa', muscle: 'Panturrilha', equipment: 'maquina', image: _img('Calf_Press_On_The_Leg_Press_Machine')),
  CatalogExercise(id: 'panturrilha_unilateral', namePt: 'Panturrilha unilateral', nameEn: 'Single-Leg Calf Raise', nameEs: 'Gemelo a una pierna', muscle: 'Panturrilha', equipment: 'peso_corporal', image: _img('Standing_Dumbbell_Calf_Raise')),
  CatalogExercise(id: 'panturrilha_smith', namePt: 'Panturrilha no Smith', nameEn: 'Smith Machine Calf Raise', nameEs: 'Gemelos en Smith', muscle: 'Panturrilha', equipment: 'smith', image: _img('Smith_Machine_Calf_Raise')),
  CatalogExercise(id: 'panturrilha_burrinho', namePt: 'Panturrilha no burrinho (donkey)', nameEn: 'Donkey Calf Raise', nameEs: 'Elevación de talones tipo burro', muscle: 'Panturrilha', equipment: 'maquina', image: _img('Donkey_Calf_Raises')),
  CatalogExercise(id: 'panturrilha_hack', namePt: 'Panturrilha no hack', nameEn: 'Hack Squat Calf Raise', nameEs: 'Gemelos en hack', muscle: 'Panturrilha', equipment: 'maquina', image: _img('Hack_Squat_Calf_Raise')),

  // ===================== ABDÔMEN =====================
  CatalogExercise(id: 'abdominal_supra', namePt: 'Abdominal supra (crunch)', nameEn: 'Crunch', nameEs: 'Abdominal crunch', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Crunches')),
  CatalogExercise(id: 'abdominal_infra', namePt: 'Elevação de pernas (infra)', nameEn: 'Lying Leg Raise', nameEs: 'Elevación de piernas', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Flat_Bench_Lying_Leg_Raise')),
  CatalogExercise(id: 'abdominal_infra_paralela', namePt: 'Elevação de joelhos na paralela', nameEn: 'Captain\'s Chair Knee Raise', nameEs: 'Elevación de rodillas en paralela', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Hanging_Leg_Raise')),
  CatalogExercise(id: 'prancha', namePt: 'Prancha isométrica', nameEn: 'Plank', nameEs: 'Plancha', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Plank')),
  CatalogExercise(id: 'abdominal_bicicleta', namePt: 'Abdominal bicicleta', nameEn: 'Air Bike', nameEs: 'Abdominal bicicleta', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Air_Bike')),
  CatalogExercise(id: 'abdominal_cabo', namePt: 'Abdominal no cabo (crunch na polia)', nameEn: 'Cable Crunch', nameEs: 'Crunch en polea', muscle: 'Abdômen', equipment: 'cabo', image: _img('Cable_Crunch')),
  CatalogExercise(id: 'elevacao_pernas_barra', namePt: 'Elevação de pernas na barra fixa', nameEn: 'Hanging Leg Raise', nameEs: 'Elevación de piernas colgado', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Hanging_Leg_Raise')),
  CatalogExercise(id: 'abdominal_maquina', namePt: 'Abdominal na máquina', nameEn: 'Ab Crunch Machine', nameEs: 'Crunch en máquina', muscle: 'Abdômen', equipment: 'maquina', image: _img('Ab_Crunch_Machine')),
  CatalogExercise(id: 'prancha_lateral', namePt: 'Prancha lateral', nameEn: 'Side Plank', nameEs: 'Plancha lateral', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Side_Bridge')),
  CatalogExercise(id: 'ab_wheel', namePt: 'Roda abdominal (ab wheel)', nameEn: 'Ab Roller', nameEs: 'Rueda abdominal', muscle: 'Abdômen', equipment: 'outro', image: _img('Ab_Roller')),
  CatalogExercise(id: 'abdominal_declinado', namePt: 'Abdominal no banco declinado', nameEn: 'Decline Crunch', nameEs: 'Crunch declinado', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Decline_Crunch')),
  CatalogExercise(id: 'russian_twist', namePt: 'Russian twist', nameEn: 'Russian Twist', nameEs: 'Giro ruso', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Russian_Twist')),
  CatalogExercise(id: 'mountain_climber', namePt: 'Mountain climber', nameEn: 'Mountain Climber', nameEs: 'Escalador', muscle: 'Abdômen', equipment: 'peso_corporal', image: _img('Mountain_Climbers')),
  CatalogExercise(id: 'woodchopper', namePt: 'Woodchopper no cabo', nameEn: 'Cable Woodchopper', nameEs: 'Leñador en cable', muscle: 'Abdômen', equipment: 'cabo', image: _img('Cable_Woodchoppers')),

  // ===================== LOMBAR =====================
  CatalogExercise(id: 'hiperextensao', namePt: 'Hiperextensão lombar', nameEn: 'Back Extension', nameEs: 'Extensión lumbar', muscle: 'Lombar', equipment: 'peso_corporal', image: _img('Hyperextensions_(Back_Extensions)')),
  CatalogExercise(id: 'good_morning', namePt: 'Bom dia (lombar)', nameEn: 'Good Morning', nameEs: 'Buenos días', muscle: 'Lombar', equipment: 'barra', image: _img('Good_Morning')),
  CatalogExercise(id: 'superman', namePt: 'Superman', nameEn: 'Superman', nameEs: 'Superman', muscle: 'Lombar', equipment: 'peso_corporal', image: _img('Superman')),
  CatalogExercise(id: 'bird_dog', namePt: 'Bird dog', nameEn: 'Bird Dog', nameEs: 'Bird dog', muscle: 'Lombar', equipment: 'peso_corporal', image: _img('Quadruped_Arm_and_Leg_Raise')),
  CatalogExercise(id: 'levantamento_terra_lombar', namePt: 'Levantamento terra (ênfase lombar)', nameEn: 'Deadlift', nameEs: 'Peso muerto', muscle: 'Lombar', equipment: 'barra', image: _img('Barbell_Deadlift')),

  // ===================== ANTEBRAÇO =====================
  CatalogExercise(id: 'rosca_punho_barra', namePt: 'Rosca de punho com barra', nameEn: 'Wrist Curl', nameEs: 'Curl de muñeca', muscle: 'Antebraço', equipment: 'barra', image: _img('Palms-Up_Barbell_Wrist_Curl_Over_A_Bench')),
  CatalogExercise(id: 'rosca_punho_inversa', namePt: 'Rosca de punho inversa', nameEn: 'Reverse Wrist Curl', nameEs: 'Curl de muñeca inverso', muscle: 'Antebraço', equipment: 'barra', image: _img('Palms-Down_Wrist_Curl_Over_A_Bench')),
  CatalogExercise(id: 'farmers_walk', namePt: 'Caminhada do fazendeiro', nameEn: "Farmer's Walk", nameEs: 'Paseo del granjero', muscle: 'Antebraço', equipment: 'haltere', image: _img('Farmers_Walk')),
  CatalogExercise(id: 'rosca_inversa_halter', namePt: 'Rosca inversa com halteres', nameEn: 'Dumbbell Reverse Curl', nameEs: 'Curl inverso con mancuernas', muscle: 'Antebraço', equipment: 'haltere', image: _img('Reverse_Curl')),
  CatalogExercise(id: 'pegada_dead_hang', namePt: 'Dead hang (suspensão na barra)', nameEn: 'Dead Hang', nameEs: 'Suspensión en barra', muscle: 'Antebraço', equipment: 'peso_corporal', image: _img('Hanging_Leg_Raise')),

  // ===================== CORPO TODO =====================
  CatalogExercise(id: 'burpee', namePt: 'Burpee', nameEn: 'Burpee', nameEs: 'Burpee', muscle: 'Corpo todo', equipment: 'peso_corporal', image: _img('Burpee')),
  CatalogExercise(id: 'kettlebell_swing', namePt: 'Kettlebell swing', nameEn: 'Kettlebell Swing', nameEs: 'Swing con kettlebell', muscle: 'Corpo todo', equipment: 'kettlebell', image: _img('Kettlebell_Swing')),
  CatalogExercise(id: 'clean_press', namePt: 'Clean and press', nameEn: 'Clean and Press', nameEs: 'Clean and press', muscle: 'Corpo todo', equipment: 'barra', image: _img('Clean_and_Press')),
  CatalogExercise(id: 'thruster', namePt: 'Thruster (agachamento + desenvolvimento)', nameEn: 'Thruster', nameEs: 'Thruster', muscle: 'Corpo todo', equipment: 'barra', image: _img('Thruster')),
  CatalogExercise(id: 'agachamento_terra', namePt: 'Levantamento terra convencional', nameEn: 'Conventional Deadlift', nameEs: 'Peso muerto convencional', muscle: 'Corpo todo', equipment: 'barra', image: _img('Barbell_Deadlift')),
  CatalogExercise(id: 'man_maker', namePt: 'Man maker', nameEn: 'Man Maker', nameEs: 'Man maker', muscle: 'Corpo todo', equipment: 'haltere', image: _img('Dumbbell_Burpee')),
];
