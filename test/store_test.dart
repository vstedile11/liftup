import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:liftup/i18n.dart';
import 'package:liftup/models.dart';
import 'package:liftup/settings.dart';
import 'package:liftup/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    currentLanguage = AppLanguage.pt;
  });

  tearDown(() {
    currentLanguage = AppLanguage.pt;
  });

  test('recorde da sessão é criado ao concluir série e removido ao desmarcar', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    store.startFreeWorkout();
    store.addExercise(name: 'Supino reto', sets: 2, defaultKg: 20, defaultReps: 8);
    store.editSet(0, 0, kg: 30);

    final isPr = store.toggleSet(0, 0);
    expect(isPr, isTrue);
    expect(store.sessionPrs, ['Supino reto']);
    expect(store.bests['custom:supino reto'], 30);

    store.toggleSet(0, 0);
    expect(store.sessionPrs, isEmpty);
    expect(store.bests.containsKey('custom:supino reto'), isFalse);
  });

  test('série de aquecimento não conta como recorde', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    store.startFreeWorkout();
    store.addExercise(name: 'Agachamento', sets: 1, defaultKg: 40, defaultReps: 5);
    store.setSetType(0, 0, SetType.warmup);
    store.editSet(0, 0, kg: 100);

    final isPr = store.toggleSet(0, 0);
    expect(isPr, isFalse);
    expect(store.sessionPrs, isEmpty);
    expect(store.bests, isEmpty);
  });

  test('finalizar treino sem séries concluídas descarta o treino ativo', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    store.startFreeWorkout();
    store.addExercise(name: 'Rosca direta', sets: 2);

    final result = store.finishWorkout();
    expect(result, isNull);
    expect(store.active, isNull);
    expect(store.history, isEmpty);
  });

  test('finalizar treino concluído salva histórico, volume e melhor carga', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    store.startFreeWorkout();
    store.addExercise(name: 'Supino reto', sets: 2, defaultKg: 20, defaultReps: 10);
    store.editSet(0, 0, kg: 30);
    store.editSet(0, 1, kg: 25);
    store.toggleSet(0, 0);
    store.toggleSet(0, 1);

    final done = store.finishWorkout();
    expect(done, isNotNull);
    expect(store.history, hasLength(1));
    expect(done!.totalSets, 2);
    expect(done.bestKg, 30);
    expect(done.volume, 30 * 10 + 25 * 10);
    expect(store.bests['custom:supino reto'], 30);
  });

  test('remover série não apaga o recorde se outra série concluída continuar', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    store.startFreeWorkout();
    store.addExercise(name: 'Remada', sets: 2, defaultKg: 20, defaultReps: 8);
    store.editSet(0, 0, kg: 40);
    store.editSet(0, 1, kg: 35);
    store.toggleSet(0, 0);
    store.toggleSet(0, 1);

    store.removeSet(0, 0);
    expect(store.bests['custom:remada'], 35);
    expect(store.sessionPrs, contains('Remada'));
  });

  test('preferências são salvas, recarregadas e aplicam idioma global', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    final next = store.settings.copy()
      ..accountEmail = 'atleta@exemplo.com'
      ..accountPasswordHash = hashLocalPassword('1234')
      ..plan = SubscriptionPlan.monthly
      ..proUntil = DateTime.now().add(const Duration(days: 30))
      ..notifyWorkoutReminder = true
      ..notifyRestTimer = false
      ..notifyWeeklySummary = true
      ..reminderHour = 7
      ..reminderMinute = 30
      ..defaultRestSeconds = 45
      ..defaultSets = 5
      ..autoStartRest = false
      ..confirmDiscard = false
      ..privateProfile = true
      ..showProfileHistory = false
      ..showProfileStats = false
      ..allowMentions = false
      ..weightUnit = WeightUnit.lb
      ..language = AppLanguage.en
      ..themeMode = AppThemeMode.light;
    await store.saveSettings(next);

    expect(currentLanguage, AppLanguage.en);
    expect(store.settings.isPro, isTrue);
    expect(hashLocalPassword('1234'), store.settings.accountPasswordHash);
    expect(hashLocalPassword('1234'), isNot(hashLocalPassword('4321')));

    final reloaded = AppStore();
    addTearDown(reloaded.dispose);
    await reloaded.load();
    final s = reloaded.settings;
    expect(s.accountEmail, 'atleta@exemplo.com');
    expect(s.plan, SubscriptionPlan.monthly);
    expect(s.isPro, isTrue);
    expect(s.notifyWorkoutReminder, isTrue);
    expect(s.notifyRestTimer, isFalse);
    expect(s.notifyWeeklySummary, isTrue);
    expect(s.reminderHour, 7);
    expect(s.reminderMinute, 30);
    expect(s.defaultRestSeconds, 45);
    expect(s.defaultSets, 5);
    expect(s.autoStartRest, isFalse);
    expect(s.confirmDiscard, isFalse);
    expect(s.privateProfile, isTrue);
    expect(s.showProfileHistory, isFalse);
    expect(s.showProfileStats, isFalse);
    expect(s.allowMentions, isFalse);
    expect(s.weightUnit, WeightUnit.lb);
    expect(s.language, AppLanguage.en);
    expect(s.themeMode, AppThemeMode.light);
    expect(currentLanguage, AppLanguage.en);
  });

  test('assinatura PRO expirada deixa de ser PRO', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();
    final expired = store.settings.copy()
      ..plan = SubscriptionPlan.annual
      ..proUntil = DateTime.now().subtract(const Duration(days: 1));
    await store.saveSettings(expired);
    expect(store.settings.isPro, isFalse);
    expect(store.settings.isProExpired, isTrue);

    final active = store.settings.copy()..proUntil = DateTime.now().add(const Duration(days: 1));
    await store.saveSettings(active);
    expect(store.settings.isPro, isTrue);
    expect(store.settings.isProExpired, isFalse);
  });

  test('unidades convertem exibição e entrada mantendo o modelo em kg', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    expect(store.weightText(30), '30 kg');
    expect(store.settings.kgFromDisplay(store.settings.displayWeight(100)), closeTo(100, 0.0001));
    expect(store.settings.displayWeight(100), 100);

    final lb = store.settings.copy()..weightUnit = WeightUnit.lb;
    await store.saveSettings(lb);
    expect(store.settings.displayWeight(100), closeTo(220.46226218, 0.0001));
    expect(store.settings.kgFromDisplay(store.settings.displayWeight(100)), closeTo(100, 0.0001));
    expect(store.weightText(100), '220,46 lb');
    expect(store.volumeText(1000), '1,1 t');

    final en = store.settings.copy()..language = AppLanguage.en;
    await store.saveSettings(en);
    expect(store.weightText(100), '220.46 lb');
    expect(store.volumeText(1000), '1.1 t');
  });

  test('descanso e séries padrão valem para novos exercícios e templates', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();
    final next = store.settings.copy()
      ..defaultRestSeconds = 45
      ..defaultSets = 5;
    await store.saveSettings(next);

    store.startWorkout(defaultRoutines().first);
    expect(store.active, isNotNull);
    expect(store.active!.exercises, isNotEmpty);
    for (final e in store.active!.exercises) {
      expect(e.restSeconds, 45);
    }
    store.discardWorkout();

    store.startFreeWorkout();
    store.addExercise(name: 'Rosca', sets: 5, defaultKg: 10, defaultReps: 8);
    expect(store.active!.exercises.single.restSeconds, 45);
    expect(store.active!.exercises.single.sets, hasLength(5));
  });

  test('medidas corporais são adicionadas, ordenadas, removidas e persistidas', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    final older = BodyMeasurement(
      id: 'm1',
      date: DateTime(2026, 1, 10),
      weightKg: 80,
      bodyFat: 18.5,
      waist: 82,
      notes: 'início',
    );
    final newer = BodyMeasurement(
      id: 'm2',
      date: DateTime(2026, 2, 10),
      weightKg: 78.5,
      chest: 102,
    );
    await store.addMeasurement(older);
    await store.addMeasurement(newer);
    expect(store.measurementsRecent.map((m) => m.id).toList(), ['m2', 'm1']);

    final reloaded = AppStore();
    addTearDown(reloaded.dispose);
    await reloaded.load();
    expect(reloaded.measurements, hasLength(2));
    final saved = reloaded.measurementsRecent.first;
    expect(saved.weightKg, 78.5);
    expect(saved.chest, 102);
    expect(reloaded.measurementsRecent.last.notes, 'início');

    await reloaded.removeMeasurement('m2');
    expect(reloaded.measurements.map((m) => m.id).toList(), ['m1']);
  });

  test('perfil salva avatar, sexo, nascimento e altura', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    final profile = store.profile
      ..name = 'Ana'
      ..sex = 'Feminino'
      ..birth = '15/03/1995'
      ..height = '170 cm'
      ..avatarPreset = 4;
    await store.saveProfile(profile);

    final reloaded = AppStore();
    addTearDown(reloaded.dispose);
    await reloaded.load();
    expect(reloaded.profile.name, 'Ana');
    expect(reloaded.profile.sex, 'Feminino');
    expect(reloaded.profile.birth, '15/03/1995');
    expect(reloaded.profile.height, '170 cm');
    expect(reloaded.profile.avatarPreset, 4);
  });

  test('repetir treino recria séries não concluídas e excluir recalcula recordes', () async {
    final store = AppStore();
    addTearDown(store.dispose);
    await store.load();

    store.startFreeWorkout();
    store.addExercise(name: 'Supino reto', sets: 2, defaultKg: 20, defaultReps: 8);
    store.editSet(0, 0, kg: 40);
    store.editSet(0, 1, kg: 35);
    store.setSetType(0, 1, SetType.drop);
    store.toggleSet(0, 0);
    store.toggleSet(0, 1);
    final done = store.finishWorkout();
    expect(done, isNotNull);
    expect(store.bests['custom:supino reto'], 40);

    store.repeatWorkout(done!);
    final active = store.active!;
    expect(active.name, 'Treino livre');
    expect(active.exercises, hasLength(1));
    final ex = active.exercises.single;
    expect(ex.sets, hasLength(2));
    expect(ex.sets.every((s) => !s.done), isTrue);
    expect(ex.sets.map((s) => s.kg).toList(), [40, 35]);
    expect(ex.sets.last.type, SetType.drop);
    expect(ex.previous, hasLength(2));
    store.discardWorkout();

    store.startFreeWorkout();
    store.addExercise(name: 'Remada', sets: 1, defaultKg: 50, defaultReps: 8);
    store.toggleSet(0, 0);
    final second = store.finishWorkout();
    expect(second, isNotNull);
    expect(store.bests['custom:remada'], 50);

    store.deleteWorkout(second!.id);
    expect(store.history.where((w) => w.id == second.id), isEmpty);
    expect(store.bests.containsKey('custom:remada'), isFalse);
  });
}
