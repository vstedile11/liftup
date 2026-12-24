import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud.dart';
import 'i18n.dart';
import 'fmt.dart';
import 'models.dart';
import 'settings.dart';

enum CloudSyncStatus { local, syncing, synced, pending, offline, error }

class Bucket {
  const Bucket(this.label, this.value);
  final String label;
  final double value;
}

/// Dados do perfil (públicos + privados), persistidos localmente.
class ProfileData {
  String name = '';
  String bio = '';
  String link = '';
  String sex = 'Masculino';
  String birth = '';
  String height = '';
  int avatarPreset = 0;
  String photoPath = ''; // foto própria do usuário (local)
  String photoB64 = ''; // cópia em base64 para sincronização na nuvem

  Map<String, dynamic> toJson() => {
        'name': name,
        'bio': bio,
        'link': link,
        'sex': sex,
        'birth': birth,
        'height': height,
        'avatarPreset': avatarPreset,
        'photoPath': photoPath,
        'photoB64': photoB64,
      };

  static ProfileData fromJson(Map<String, dynamic> j) => ProfileData()
    ..name = j['name'] as String? ?? ''
    ..bio = j['bio'] as String? ?? ''
    ..link = j['link'] as String? ?? ''
    ..sex = j['sex'] as String? ?? 'Masculino'
    ..birth = j['birth'] as String? ?? ''
    ..height = j['height'] as String? ?? ''
    ..avatarPreset = ((j['avatarPreset'] as num?)?.toInt() ?? 0).clamp(0, 7)
    ..photoPath = j['photoPath'] as String? ?? ''
    ..photoB64 = j['photoB64'] as String? ?? '';
}

/// Estado do app: treino ativo, histórico, recordes e persistência local,
/// com conta e sincronização opcional na nuvem (Supabase).
class AppStore extends ChangeNotifier {
  AppStore({CloudBackend? cloud}) : cloud = cloud ?? CloudClient();

  static const _key = 'liftup.state.v1';
  static const _pendingKey = 'liftup.pending.v1';
  static const _lastSyncKey = 'liftup.lastSync.v1';
  static const _photoKey = 'liftup.profile.photo.v1';

  final CloudBackend cloud;

  final List<Workout> history = [];
  final Map<String, double> bests = {};
  final List<BodyMeasurement> measurements = [];
  final List<Routine> routines = [];

  /// Recordes batidos no treino atual (para o resumo pós-treino).
  final List<String> sessionPrs = [];
  Workout? active;
  DateTime? activeStart;
  DateTime? restEndsAt;
  int restTotal = 90;
  bool ready = false;
  ProfileData profile = ProfileData();
  AppSettings settings = AppSettings();

  /// Aviso efêmero (ex.: descanso concluído) exibido como SnackBar pelo shell.
  String? notice;
  int noticeSerial = 0;

  /// Estado da sincronização com a nuvem.
  CloudSyncStatus syncStatus = CloudSyncStatus.local;
  String? syncError;
  DateTime? lastSyncAt;

  /// Amigos / social.
  final List<Friendship> friendships = [];
  final Map<String, FriendProfile> friendProfilesById = {};
  bool friendsLoading = false;
  String? friendsError;



  bool _pendingChanges = false;
  bool _applyingRemote = false;
  bool _disposed = false;
  int _changeRevision = 0;
  int _authGeneration = 0;

  /// Timer de debounce para agrupar várias alterações em um único envio.
  Timer? _syncDebounce;

  /// Timer de nova tentativa quando o envio falha (offline ou erro temporário).
  Timer? _syncRetry;

  Future<bool>? _syncFuture;
  int _syncFutureGeneration = -1;

  bool get signedIn => cloud.session != null;

  /// E-mail da conta autenticada (ou o último e-mail salvo localmente).
  String get accountEmail => cloud.session?.email ?? settings.accountEmail;

  bool get hasPendingChanges => _pendingChanges && signedIn;

  String? get userId => cloud.session?.userId;

  List<FriendProfile> get friends {
    final uid = userId;
    if (uid == null) return const [];
    final out = <FriendProfile>[];
    for (final f in friendships) {
      if (f.status != FriendshipStatus.accepted) continue;
      final otherId = f.requesterId == uid ? f.addresseeId : f.requesterId;
      final p = friendProfilesById[otherId];
      if (p != null) out.add(p);
    }
    out.sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
    return out;
  }

  List<Friendship> get incomingRequests {
    final uid = userId;
    if (uid == null) return const [];
    return friendships.where((f) => f.status == FriendshipStatus.pending && f.addresseeId == uid).toList();
  }

  List<Friendship> get outgoingRequests {
    final uid = userId;
    if (uid == null) return const [];
    return friendships.where((f) => f.status == FriendshipStatus.pending && f.requesterId == uid).toList();
  }

  FriendProfile? profileFor(String userId) => friendProfilesById[userId];

  String friendshipLabelFor(String otherUserId) {
    final uid = userId;
    if (uid == null) return 'none';
    for (final f in friendships) {
      final isPair = (f.requesterId == uid && f.addresseeId == otherUserId) ||
          (f.requesterId == otherUserId && f.addresseeId == uid);
      if (!isPair) continue;
      if (f.status == FriendshipStatus.accepted) return 'friends';
      if (f.requesterId == uid) return 'outgoing';
      return 'incoming';
    }
    return 'none';
  }

  Friendship? friendshipWith(String otherUserId) {
    final uid = userId;
    if (uid == null) return null;
    for (final f in friendships) {
      final isPair = (f.requesterId == uid && f.addresseeId == otherUserId) ||
          (f.requesterId == otherUserId && f.addresseeId == uid);
      if (isPair) return f;
    }
    return null;
  }


  void _emitNotice(String message) {
    notice = message;
    noticeSerial++;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Tick de 1s enquanto há descanso ativo (mantém contadores e a barra vivos).
  Timer? _restTicker;

  /// Fila de escrita para evitar gravações fora de ordem.
  Future<void> _writeQueue = Future.value();

  void _syncRestTicker() {
    if (restEndsAt == null) {
      _restTicker?.cancel();
      _restTicker = null;
      return;
    }
    _restTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      final end = restEndsAt;
      if (end == null) {
        _restTicker?.cancel();
        _restTicker = null;
        return;
      }
      if (!end.isAfter(DateTime.now())) {
        restEndsAt = null;
        _restTicker?.cancel();
        _restTicker = null;
        if (settings.notifyRestTimer) {
          _emitNotice(tr('Descanso concluído!', 'Rest finished!', '¡Descanso terminado!'));
        }
        _persist();
      }
      notifyListeners();
    });
  }

  // ---------------------------------------------------------------- leitura

  DateTime _startOfWeek(DateTime now) => DateTime(now.year, now.month, now.day - (now.weekday - 1));

  double get weekHours {
    final now = DateTime.now();
    final monday = _startOfWeek(now);
    final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
    final mins = history
        .where((w) => !w.date.isBefore(monday) && w.date.isBefore(nextMonday))
        .fold(0, (a, w) => a + w.minutes);
    return mins / 60;
  }

  int get totalWorkouts => history.length;

  double get totalVolume => history.fold(0.0, (a, w) => a + w.volume);

  int get totalSets => history.fold(0, (a, w) => a + w.totalSets);

  int get prCount => bests.length;

  /// Volume por dia da semana atual (seg → dom), normalizado 0..1 para o mini gráfico.
  List<double> get weekBars {
    final now = DateTime.now();
    final monday = _startOfWeek(now);
    final values = List<double>.filled(7, 0);
    for (final w in history) {
      final day = DateTime(w.date.year, w.date.month, w.date.day);
      final i = (day.difference(monday).inHours / 24).round();
      if (i >= 0 && i < 7) values[i] += w.minutes.toDouble();
    }
    final max = values.reduce((a, b) => a > b ? a : b);
    if (max <= 0) return values;
    return values.map((v) => v / max).toList();
  }

  /// Últimos [days] dias divididos em [count] faixas (inclui o dia de hoje).
  List<Bucket> buckets({int count = 6, int days = 90}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: days - 1));
    final end = DateTime(today.year, today.month, today.day + 1);
    final step = days / count;
    final out = <Bucket>[];
    for (var i = 0; i < count; i++) {
      final from = start.add(Duration(days: (i * step).floor()));
      final to = i == count - 1 ? end : start.add(Duration(days: ((i + 1) * step).floor()));
      final hours = history
          .where((w) => !w.date.isBefore(from) && w.date.isBefore(to))
          .fold(0, (a, w) => a + w.minutes) /
          60.0;
      out.add(Bucket(shortDate(from), hours));
    }
    return out;
  }

  /// Histórico ordenado do mais recente para o mais antigo.
  List<Workout> get recent {
    final sorted = [...history]..sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(sorted);
  }

  /// Nome de exibição de um exercício a partir do id salvo nos recordes.
  String exerciseName(String id) {
    final a = active;
    if (a != null) {
      for (final e in a.exercises) {
        if (e.id == id) return e.name;
      }
    }
    for (final w in history) {
      for (final e in w.exercises) {
        if (e.id == id) return e.name;
      }
    }
    for (final t in routines) {
      for (final e in t.exercises) {
        if (e.id == id) return e.name;
      }
    }
    for (final t in defaultRoutines()) {
      for (final e in t.exercises) {
        if (e.id == id) return e.name;
      }
    }
    if (id.isEmpty) return '—';
    final label = id.startsWith('custom:') ? id.substring('custom:'.length) : id;
    if (label.isEmpty) return '—';
    return label[0].toUpperCase() + label.substring(1);
  }

  // ---------------------------------------------------------------- escrita

  void _resetState() {
    history.clear();
    bests.clear();
    measurements.clear();
    routines
      ..clear()
      ..addAll(defaultRoutines());
    sessionPrs.clear();
    active = null;
    activeStart = null;
    restEndsAt = null;
    restTotal = 90;
    profile = ProfileData();
    settings = AppSettings();
    currentLanguage = settings.language;
    friendships.clear();
    friendProfilesById.clear();
    friendsError = null;
    friendsLoading = false;
  }

  Future<bool> _ensureProfilePhoto() async {
    final b64 = profile.photoB64.trim();
    final path = profile.photoPath.trim();
    if (b64.isEmpty) return false;
    if (path.isNotEmpty && File(path).existsSync()) return false;
    try {
      final bytes = base64Decode(b64);
      final dir = Directory('${Directory.systemTemp.path}/liftup');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final file = File('${dir.path}/profile_photo.jpg');
      await file.writeAsBytes(bytes, flush: false);
      profile.photoPath = file.path;
      return true;
    } catch (_) {
      // Sem arquivo local; mantém base64 para próxima tentativa.
      return false;
    }
  }

  /// Serializa o estado sincronizável (tudo que vai para a nuvem).
  Map<String, dynamic> _stateToJson() => {
        'history': history.map((w) => w.toJson()).toList(),
        'bests': bests,
        'active': active?.toJson(),
        'activeStart': activeStart?.toIso8601String(),
        'restEndsAt': restEndsAt?.toIso8601String(),
        'restTotal': restTotal,
        'profile': profile.toJson(),
        'settings': settings.toJson(),
        'measurements': measurements.map((m) => m.toJson()).toList(),
        'routines': routines.map((r) => r.toJson()).toList(),
      };

  /// Aplica um estado já decodificado. Faz o parse completo antes de mutar,
  /// então um JSON inválido não corrompe o estado em memória.
  void _applyDecodedState(Map<String, dynamic> j) {
    final loadedHistory = (j['history'] as List? ?? const <dynamic>[])
        .map((e) => Workout.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final a = j['active'] is Map
        ? Map<String, dynamic>.from(j['active'] as Map)
        : null;
    final loadedActive = a == null ? null : Workout.fromJson(a);
    final loadedStart = DateTime.tryParse(j['activeStart'] as String? ?? '');
    final loadedRestTotal = (j['restTotal'] as num?)?.toInt() ?? 90;
    final re = DateTime.tryParse(j['restEndsAt'] as String? ?? '');
    final p = j['profile'] is Map
        ? Map<String, dynamic>.from(j['profile'] as Map)
        : null;
    final st = j['settings'] is Map
        ? Map<String, dynamic>.from(j['settings'] as Map)
        : null;
    final loadedMeasurements = (j['measurements'] as List? ?? const <dynamic>[])
        .map((e) => BodyMeasurement.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final loadedRoutines = (j['routines'] as List?)
        ?.map((e) => Routine.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    history
      ..clear()
      ..addAll(loadedHistory);
    measurements
      ..clear()
      ..addAll(loadedMeasurements);
    routines
      ..clear()
      ..addAll((loadedRoutines == null || loadedRoutines.isEmpty) ? defaultRoutines() : loadedRoutines);
    active = loadedActive;
    activeStart = loadedStart;
    restTotal = loadedRestTotal;
    restEndsAt = (re != null && re.isAfter(DateTime.now())) ? re : null;
    profile = p == null ? ProfileData() : ProfileData.fromJson(p);
    settings = AppSettings.fromJson(st);
    currentLanguage = settings.language;
    _recomputeBests();
    _syncRestTicker();
  }

  Future<void> load() async {
    try {
      await cloud.loadSavedSession();
    } catch (_) {
      // Segue com o estado local se a leitura da sessão falhar.
    }

    var loaded = false;
    var pending = false;
    DateTime? lastSync;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      final photoB64 = prefs.getString(_photoKey);
      Map<String, dynamic>? decoded;
      if (raw != null && raw.isNotEmpty) {
        final obj = jsonDecode(raw);
        if (obj is Map) decoded = Map<String, dynamic>.from(obj);
      }
      if (decoded != null) {
        _applyDecodedState(decoded);
        loaded = true;
      }
      if (photoB64 != null && photoB64.isNotEmpty) {
        profile.photoB64 = photoB64;
      }
      final session = cloud.session;
      if (session != null) {
        pending = prefs.getString(_pendingKey) == session.userId;
        final ms = prefs.getInt(_lastSyncKey);
        if (ms != null) lastSync = DateTime.fromMillisecondsSinceEpoch(ms);
      }
    } catch (_) {
      // Estado ausente/corrompido: recomeça limpo, sem dados de demonstração.
      loaded = false;
      pending = false;
      lastSync = null;
    }

    if (!loaded) _resetState();
    _pendingChanges = pending;
    lastSyncAt = lastSync;
    final session = cloud.session;
    if (session != null) {
      // A conta real vem do Supabase Auth; o estado local não guarda senha.
      settings = settings.copy()
        ..accountEmail = session.email
        ..accountPasswordHash = '';
    }
    _recomputeBests();
    _syncRestTicker();
    ready = true;
    syncStatus = session == null
        ? CloudSyncStatus.local
        : (pending ? CloudSyncStatus.pending : CloudSyncStatus.syncing);
    notifyListeners();

    // Trabalho pesado/de rede só depois do primeiro frame para entrada rápida.
    unawaited(_postLoadTasks(session != null));
  }

  Future<void> _postLoadTasks(bool hasSession) async {
    // Deixa a primeira tela renderizar antes de IO/rede.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    var changed = false;
    try {
      changed = await _ensureProfilePhoto();
    } catch (_) {}
    if (_disposed) return;
    if (changed) _notify();
    if (hasSession) {
      // Espaça chamadas de rede para não competir com a renderização inicial.
      unawaited(syncNow());
      Future<void>.delayed(const Duration(seconds: 2), () {
        if (_disposed || !signedIn) return;
        unawaited(syncMyProfile());
      });
      Future<void>.delayed(const Duration(seconds: 4), () {
        if (_disposed || !signedIn) return;
        unawaited(refreshFriends(quiet: true));
      });
    }
  }

  Map<String, dynamic> _localState(Map<String, dynamic> state) {
    final copy = Map<String, dynamic>.from(state);
    final p = copy['profile'];
    if (p is Map) {
      final pm = Map<String, dynamic>.from(p);
      pm.remove('photoB64'); // pesado: salva separado
      copy['profile'] = pm;
    }
    return copy;
  }

  Future<void> _writeLocalNow(Map<String, dynamic> state) {
    final data = jsonEncode(_localState(state));
    final photoB64 = profile.photoB64;
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_key, data);
        if (photoB64.trim().isEmpty) {
          await prefs.remove(_photoKey);
        } else {
          await prefs.setString(_photoKey, photoB64);
        }
      } catch (_) {
        // Falha de escrita não deve derrubar a UI.
      }
    });
    return _writeQueue;
  }

  Future<void> _persist() {
    final full = _stateToJson();
    final data = jsonEncode(_localState(full));
    final photoB64 = profile.photoB64;
    final signedInNow = signedIn;
    final uid = cloud.session?.userId;
    if (signedInNow && !_applyingRemote) {
      _changeRevision++;
      _pendingChanges = true;
      if (syncStatus != CloudSyncStatus.syncing) {
        syncStatus = CloudSyncStatus.pending;
      }
      _scheduleSync();
      _notify();
    }
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_key, data);
        if (photoB64.trim().isEmpty) {
          await prefs.remove(_photoKey);
        } else {
          await prefs.setString(_photoKey, photoB64);
        }
        if (uid != null) {
          if (_pendingChanges && cloud.session?.userId == uid) {
            await prefs.setString(_pendingKey, uid);
          } else if (!_pendingChanges && cloud.session?.userId == uid) {
            await prefs.remove(_pendingKey);
          }
        }
      } catch (_) {
        // Falha de escrita não deve derrubar a UI.
      }
    });
    return _writeQueue;
  }

  // --------------------------------------------------------------- nuvem

  void _scheduleSync() {
    if (_disposed || !signedIn) return;
    _syncDebounce?.cancel();
    _syncDebounce = Timer(const Duration(milliseconds: 1200), () {
      _syncDebounce = null;
      if (signedIn) unawaited(syncNow());
    });
  }

  void _scheduleRetry([Duration delay = const Duration(seconds: 30)]) {
    if (_disposed || !signedIn) return;
    _syncRetry?.cancel();
    _syncRetry = Timer(delay, () {
      _syncRetry = null;
      if (signedIn) unawaited(syncNow());
    });
  }

  Future<void> _markSynced() async {
    _pendingChanges = false;
    syncStatus = CloudSyncStatus.synced;
    syncError = null;
    lastSyncAt = DateTime.now();
    _syncRetry?.cancel();
    _syncRetry = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final session = cloud.session;
      if (session != null) {
        await prefs.remove(_pendingKey);
        await prefs.setInt(_lastSyncKey, lastSyncAt!.millisecondsSinceEpoch);
      }
    } catch (_) {
      // Metadados de sincronização são apenas cache.
    }
    _notify();
  }

  Future<void> _handleSessionExpired() async {
    if (_disposed) return;
    final email = cloud.session?.email ?? settings.accountEmail;
    _authGeneration++;
    _syncFuture = null;
    _syncDebounce?.cancel();
    _syncRetry?.cancel();
    _syncDebounce = null;
    _syncRetry = null;
    await cloud.clearLocalSession();
    syncStatus = CloudSyncStatus.local;
    syncError = null;
    // Mantém os dados locais e o e-mail para facilitar novo login.
    settings = settings.copy()
      ..accountEmail = email
      ..accountPasswordHash = '';
    _emitNotice(tr(
      'Sua sessão expirou. Entre novamente para continuar sincronizando.',
      'Your session expired. Sign in again to keep syncing.',
      'Tu sesión expiró. Inicia sesión de nuevo para seguir sincronizando.',
    ));
    _notify();
  }

  void _syncFailed(CloudException e) {
    if (e.isNetwork) {
      syncStatus = CloudSyncStatus.offline;
      syncError = tr(
        'Sem conexão com a internet. Os dados continuam salvos no aparelho.',
        'No internet connection. Your data stays saved on this device.',
        'Sin conexión a internet. Tus datos siguen guardados en el dispositivo.',
      );
    } else {
      syncStatus = CloudSyncStatus.error;
      syncError = e.code == 'table_missing'
          ? tr(
              'A tabela de sincronização ainda não foi criada no banco.',
              'The sync table has not been created in the database yet.',
              'La tabla de sincronización aún no se ha creado en la base de datos.',
            )
          : tr(
              'Não foi possível sincronizar agora. Tentaremos novamente.',
              'Could not sync right now. We will try again.',
              'No se pudo sincronizar ahora. Lo intentaremos de nuevo.',
            );
    }
    _notify();
    _scheduleRetry();
  }

  /// Sincroniza com a nuvem. Com alterações locais pendentes envia o estado
  /// local; caso contrário baixa o estado mais recente do banco (ou envia o
  /// local na primeira vez). Retorna `true` se terminou sincronizado.
  Future<bool> syncNow() {
    if (!signedIn) {
      syncStatus = CloudSyncStatus.local;
      _notify();
      return Future.value(false);
    }
    final running = _syncFuture;
    if (running != null && _syncFutureGeneration == _authGeneration) {
      return running;
    }
    final generation = _authGeneration;
    late final Future<bool> future;
    future = _runSync(generation).whenComplete(() {
      if (identical(_syncFuture, future)) _syncFuture = null;
    });
    _syncFuture = future;
    _syncFutureGeneration = generation;
    return future;
  }

  Future<bool> _runSync(int generation) async {
    final session = cloud.session;
    if (session == null || generation != _authGeneration) return false;
    _syncRetry?.cancel();
    _syncRetry = null;
    syncStatus = CloudSyncStatus.syncing;
    syncError = null;
    _notify();

    try {
      if (_pendingChanges) {
        final sentRevision = _changeRevision;
        await cloud.uploadState(_stateToJson());
        if (generation != _authGeneration) return false;
        if (_changeRevision == sentRevision) {
          await _markSynced();
          return true;
        }
        // Houve novas alterações durante o envio: envia de novo em seguida.
        syncStatus = CloudSyncStatus.pending;
        _pendingChanges = true;
        _notify();
        _scheduleSync();
        return false;
      }

      final startRevision = _changeRevision;
      final remote = await cloud.fetchState();
      if (generation != _authGeneration) return false;
      if (_changeRevision != startRevision) {
        // O usuário alterou algo enquanto o download acontecia: preserva o local.
        _pendingChanges = true;
        syncStatus = CloudSyncStatus.pending;
        _notify();
        _scheduleSync();
        return false;
      }

      if (remote != null) {
        _applyingRemote = true;
        try {
          _applyDecodedState(remote);
          final current = cloud.session;
          if (current != null) {
            settings = settings.copy()
              ..accountEmail = current.email
              ..accountPasswordHash = '';
          }
          await _ensureProfilePhoto();
          await _writeLocalNow(_stateToJson());
        } finally {
          _applyingRemote = false;
        }
        if (generation != _authGeneration) return false;
        await _markSynced();
        _notify();
      } else {
        await cloud.uploadState(_stateToJson());
        if (generation != _authGeneration) return false;
        await _markSynced();
      }
      return true;
    } on CloudException catch (e) {
      if (generation != _authGeneration) return false;
      if (e.code == 'session_expired' || e.code == 'not_authenticated') {
        await _handleSessionExpired();
        return false;
      }
      _syncFailed(e);
      return false;
    } catch (_) {
      if (generation != _authGeneration) return false;
      _syncFailed(CloudException('sync_error', 'Erro inesperado ao sincronizar.'));
      return false;
    }
  }

  Future<bool> signUp(String email, String password) async {
    syncStatus = CloudSyncStatus.syncing;
    syncError = null;
    _notify();
    try {
      final result = await cloud.signUp(email, password);
      if (result.session != null) {
        await _onAuthenticated(result.session!);
        return false;
      }
      syncStatus = CloudSyncStatus.local;
      _notify();
      return true;
    } catch (_) {
      if (!signedIn) {
        syncStatus = CloudSyncStatus.local;
        _notify();
      }
      rethrow;
    }
  }

  Future<void> signIn(String email, String password) async {
    syncStatus = CloudSyncStatus.syncing;
    syncError = null;
    _notify();
    try {
      final session = await cloud.signIn(email, password);
      await _onAuthenticated(session);
    } catch (_) {
      if (!signedIn) {
        syncStatus = CloudSyncStatus.local;
        _notify();
      }
      rethrow;
    }
  }

  Future<void> _onAuthenticated(CloudSession session) async {
    _authGeneration++;
    _syncFuture = null;
    _syncDebounce?.cancel();
    _syncRetry?.cancel();
    _syncDebounce = null;
    _syncRetry = null;
    lastSyncAt = null;
    var pendingForUser = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      pendingForUser = prefs.getString(_pendingKey) == session.userId;
      final ms = prefs.getInt(_lastSyncKey);
      if (ms != null) lastSyncAt = DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (_) {
      pendingForUser = false;
    }
    _pendingChanges = pendingForUser;
    _changeRevision++;
    settings = settings.copy()
      ..accountEmail = session.email
      ..accountPasswordHash = '';
    currentLanguage = settings.language;
    syncStatus = pendingForUser ? CloudSyncStatus.pending : CloudSyncStatus.syncing;
    syncError = null;
    _notify();
    unawaited(syncNow());
    unawaited(syncMyProfile());
    unawaited(refreshFriends(quiet: true));
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    await cloud.changePassword(currentPassword, newPassword);
    _notify();
  }

  Future<void> signOut() async {
    _authGeneration++;
    _syncFuture = null;
    _syncDebounce?.cancel();
    _syncRetry?.cancel();
    _syncDebounce = null;
    _syncRetry = null;
    try {
      await _writeQueue;
    } catch (_) {
      // Ignora falhas de escrita antes de limpar.
    }
    try {
      await cloud.signOut();
    } catch (_) {
      // O logout local deve funcionar mesmo sem internet.
    }
    _pendingChanges = false;
    _changeRevision++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
      await prefs.remove(_pendingKey);
      await prefs.remove(_lastSyncKey);
    } catch (_) {
      // Sem prefs: apenas limpa o estado em memória.
    }
    _resetState();
    lastSyncAt = null;
    syncStatus = CloudSyncStatus.local;
    syncError = null;
    _recomputeBests();
    _syncRestTicker();
    _notify();
  }

  Future<void> saveProfile(ProfileData p) async {
    profile = p;
    // Garante que a foto própria também vá para a nuvem (base64 no estado).
    if (profile.photoPath.trim().isNotEmpty && profile.photoB64.trim().isEmpty) {
      try {
        final f = File(profile.photoPath.trim());
        if (f.existsSync()) profile.photoB64 = base64Encode(await f.readAsBytes());
      } catch (_) {}
    }
    notifyListeners();
    await _persist();
    unawaited(syncMyProfile());
  }

  Future<void> addMeasurement(BodyMeasurement measurement) async {
    measurements.add(measurement);
    measurements.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    await _persist();
  }

  Future<void> removeMeasurement(String id) async {
    measurements.removeWhere((m) => m.id == id);
    notifyListeners();
    await _persist();
  }

  /// Medidas registradas da mais recente para a mais antiga.
  List<BodyMeasurement> get measurementsRecent {
    final list = [...measurements]..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<void> saveSettings(AppSettings s) async {
    settings = s;
    currentLanguage = s.language;
    notifyListeners();
    await _persist();
    unawaited(syncMyProfile());
  }

  // --------------------------------------------------------------- unidades

  /// Número de carga formatado na unidade escolhida (sem sufixo).
  String weightNumber(num kgValue) => kg(settings.displayWeight(kgValue));

  /// Carga formatada com unidade: "30 kg" ou "66,1 lb".
  String weightText(num kgValue) {
    final number = weightNumber(kgValue);
    final unit = settings.weightUnitLabel;
    return unit == 'kg' ? '$number kg' : '$number $unit';
  }

  /// Volume formatado na unidade escolhida.
  String volumeText(num kgVolume) {
    if (settings.weightUnit == WeightUnit.lb) {
      final lb = kgVolume * 2.2046226218;
      if (lb >= 2000) {
        return '${(lb / 2000).toStringAsFixed(1).replaceAll('.', decimalSeparator())} t';
      }
      return '${lb.toStringAsFixed(0)} lb';
    }
    return volume(kgVolume);
  }

  /// Recalcula recordes a partir do histórico + treino ativo.
  /// Também recalcula os PRs da sessão atual, então desmarcar/editar uma série
  /// nunca deixa um recorde "fantasma".
  void _recomputeBests({bool updateSessionPrs = true}) {
    final computed = <String, double>{};

    void consider(Exercise e) {
      for (final s in e.sets) {
        if (!s.done || s.type == SetType.warmup) continue;
        if (s.kg > (computed[e.id] ?? 0)) computed[e.id] = s.kg;
      }
    }

    for (final w in history) {
      for (final e in w.exercises) {
        consider(e);
      }
    }
    final baseline = Map<String, double>.from(computed);
    final current = active;
    if (current != null) {
      for (final e in current.exercises) {
        consider(e);
      }
    }

    bests
      ..clear()
      ..addAll(computed);

    if (!updateSessionPrs) return;
    sessionPrs.clear();
    if (current == null) return;
    for (final e in current.exercises) {
      final baselineKg = baseline[e.id] ?? 0;
      final hasPr = e.sets.any((s) => s.done && s.type != SetType.warmup && s.kg > baselineKg);
      if (hasPr && !sessionPrs.contains(e.name)) sessionPrs.add(e.name);
    }
  }

  void startWorkout(Routine t) {
    final now = DateTime.now();
    final ex = t.exercises
        .map((e) => Exercise(
              id: e.id,
              name: e.name,
              muscle: e.muscle,
              sets: List.generate(e.sets.clamp(1, 10), (_) => SetEntry(kg: e.kg, reps: e.reps.clamp(1, 999))),
              restSeconds: settings.defaultRestSeconds,
            ))
        .toList();
    for (final e in ex) {
      Workout? latest;
      for (final w in history) {
        if (!w.exercises.any((x) => x.id == e.id)) continue;
        if (latest == null || w.date.isAfter(latest.date)) latest = w;
      }
      if (latest != null) {
        final prev = latest.exercises.firstWhere((x) => x.id == e.id);
        e.previous = prev.sets.where((s) => s.done).map((s) => (s.kg, s.reps)).toList();
      }
    }
    active = Workout(id: 'w${now.millisecondsSinceEpoch}', name: t.displayName, date: now, exercises: ex);
    activeStart = now;
    restEndsAt = null;
    _recomputeBests();
    _syncRestTicker();
    _persist();
    notifyListeners();
  }

  void startFreeWorkout({String? name}) {
    final now = DateTime.now();
    final clean = (name ?? '').trim();
    active = Workout(
      id: 'w${now.millisecondsSinceEpoch}',
      name: clean.isEmpty ? tr('Treino livre', 'Free workout', 'Entrenamiento libre') : clean,
      date: now,
      exercises: [],
    );
    activeStart = now;
    restEndsAt = null;
    _recomputeBests();
    _syncRestTicker();
    _persist();
    notifyListeners();
  }

  void saveRoutine(Routine routine) {
    final i = routines.indexWhere((r) => r.id == routine.id);
    if (i >= 0) {
      routines[i] = routine;
    } else {
      routines.add(routine);
    }
    _persist();
    notifyListeners();
  }

  void deleteRoutine(String id) {
    routines.removeWhere((r) => r.id == id);
    _persist();
    notifyListeners();
  }

  Routine? routineById(String id) {
    for (final r in routines) {
      if (r.id == id) return r;
    }
    return null;
  }

  void addExercise({
    required String name,
    String muscle = '',
    int sets = 3,
    double defaultKg = 0,
    int defaultReps = 10,
    String? id,
  }) {
    final w = active;
    final clean = name.trim();
    if (w == null || clean.isEmpty) return;
    final resolvedId = (id != null && id.trim().isNotEmpty) ? id.trim() : 'custom:${clean.toLowerCase()}';
    final count = sets < 1 ? 1 : (sets > 10 ? 10 : sets);
    final safeKg = defaultKg < 0 ? 0.0 : defaultKg;
    final safeReps = defaultReps < 1 ? 1 : (defaultReps > 999 ? 999 : defaultReps);
    final ex = Exercise(
      id: resolvedId,
      name: clean,
      muscle: muscle.trim().isEmpty ? 'Geral' : muscle.trim(),
      sets: List.generate(count, (_) => SetEntry(kg: safeKg, reps: safeReps)),
      restSeconds: settings.defaultRestSeconds,
    );

    Workout? latest;
    for (final pw in history) {
      if (!pw.exercises.any((x) => x.id == resolvedId || x.name.toLowerCase() == clean.toLowerCase())) continue;
      if (latest == null || pw.date.isAfter(latest.date)) latest = pw;
    }
    if (latest != null) {
      final prev = latest.exercises.firstWhere((x) => x.id == resolvedId || x.name.toLowerCase() == clean.toLowerCase());
      ex.previous = prev.sets.where((s) => s.done).map((s) => (s.kg, s.reps)).toList();
    }

    w.exercises.add(ex);
    _persist();
    notifyListeners();
  }

  void addSet(int exIndex) {
    final w = active;
    if (w == null || exIndex < 0 || exIndex >= w.exercises.length) return;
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
    if (w == null || exIndex < 0 || exIndex >= w.exercises.length) return;
    final sets = w.exercises[exIndex].sets;
    if (setIndex < 0 || setIndex >= sets.length) return;
    final s = sets[setIndex];
    if (kg != null) s.kg = kg < 0 ? 0 : kg;
    if (reps != null) s.reps = reps.clamp(0, 999);
    _recomputeBests();
    _persist();
    notifyListeners();
  }

  void setSetType(int exIndex, int setIndex, SetType type) {
    final w = active;
    if (w == null || exIndex < 0 || exIndex >= w.exercises.length) return;
    final sets = w.exercises[exIndex].sets;
    if (setIndex < 0 || setIndex >= sets.length) return;
    sets[setIndex].type = type;
    _recomputeBests();
    _persist();
    notifyListeners();
  }

  /// Nota do exercício (botão "Nota" no card).
  void setNote(int exIndex, String note) {
    final w = active;
    if (w == null || exIndex < 0 || exIndex >= w.exercises.length) return;
    w.exercises[exIndex].note = note;
    _persist();
    notifyListeners();
  }

  /// Timer de descanso do exercício (0 = desativado).
  void setRestSeconds(int exIndex, int seconds) {
    final w = active;
    if (w == null || exIndex < 0 || exIndex >= w.exercises.length) return;
    w.exercises[exIndex].restSeconds = seconds < 0 ? 0 : (seconds > 3600 ? 3600 : seconds);
    _persist();
    notifyListeners();
  }

  /// Marca/desmarca a série como concluída. Retorna o aviso de recorde, se houver.
  bool toggleSet(int exIndex, int setIndex) {
    final w = active;
    if (w == null || exIndex < 0 || exIndex >= w.exercises.length) return false;
    final ex = w.exercises[exIndex];
    if (setIndex < 0 || setIndex >= ex.sets.length) return false;
    final s = ex.sets[setIndex];
    if (s.done) {
      s.done = false;
      _recomputeBests();
      _persist();
      notifyListeners();
      return false;
    }
    final prevBest = bests[ex.id] ?? 0;
    s.done = true;
    _recomputeBests();
    final isPr = s.type != SetType.warmup && s.kg > prevBest;
    if (settings.autoStartRest && ex.restSeconds > 0) {
      restTotal = ex.restSeconds;
      restEndsAt = DateTime.now().add(Duration(seconds: ex.restSeconds));
    } else if (ex.restSeconds == 0) {
      restEndsAt = null;
    }
    _persist();
    notifyListeners();
    _syncRestTicker();
    return isPr;
  }

  void removeSet(int exIndex, int setIndex) {
    final w = active;
    if (w == null || exIndex < 0 || exIndex >= w.exercises.length) return;
    final sets = w.exercises[exIndex].sets;
    if (sets.length <= 1 || setIndex < 0 || setIndex >= sets.length) return;
    sets.removeAt(setIndex);
    _recomputeBests();
    _persist();
    notifyListeners();
  }

  void removeExercise(int exIndex) {
    final w = active;
    if (w == null || exIndex < 0 || exIndex >= w.exercises.length) return;
    w.exercises.removeAt(exIndex);
    _recomputeBests();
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
    final safe = seconds < 1 ? 1 : (seconds > 3600 ? 3600 : seconds);
    restTotal = safe;
    restEndsAt = DateTime.now().add(Duration(seconds: safe));
    notifyListeners();
    _persist();
    _syncRestTicker();
  }

  /// âˆ’15/+15 segundos no descanso atual; termina se zerar.
  void adjustRest(int delta) {
    final end = restEndsAt;
    if (end == null) return;
    final now = DateTime.now();
    var newTotal = restTotal + delta;
    if (newTotal < 15) newTotal = 15;
    if (newTotal > 3600) newTotal = 3600;
    var shifted = end.add(Duration(seconds: delta));
    final maxEnd = now.add(Duration(seconds: newTotal));
    if (shifted.isAfter(maxEnd)) shifted = maxEnd;
    if (!shifted.isAfter(now)) {
      restEndsAt = null;
    } else {
      restEndsAt = shifted;
      restTotal = newTotal;
    }
    notifyListeners();
    _syncRestTicker();
    _persist();
  }

  int get restRemaining {
    final end = restEndsAt;
    if (end == null) return 0;
    final ms = end.difference(DateTime.now()).inMilliseconds;
    if (ms <= 0) return 0;
    return (ms / 1000).ceil();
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
    _recomputeBests();
    _syncRestTicker();
    _persist();
    notifyListeners();
    return done.exercises.isEmpty ? null : done;
  }

  void discardWorkout() {
    active = null;
    activeStart = null;
    restEndsAt = null;
    _recomputeBests();
    _syncRestTicker();
    _persist();
    notifyListeners();
  }

  /// Inicia um novo treino a partir de um treino do histórico, preservando
  /// exercícios, séries e cargas (todas as séries voltam como não concluídas).
  void repeatWorkout(Workout source) {
    final now = DateTime.now();
    final exercises = source.exercises.where((e) => e.sets.isNotEmpty).map((e) {
      final sets = e.sets
          .map((s) => SetEntry(kg: s.kg, reps: s.reps, type: s.type))
          .toList();
      return Exercise(
        id: e.id,
        name: e.name,
        muscle: e.muscle,
        sets: sets,
        restSeconds: settings.defaultRestSeconds,
      )..previous = e.sets.map((s) => (s.kg, s.reps)).toList();
    }).toList();

    active = Workout(
      id: 'w${now.millisecondsSinceEpoch}',
      name: source.name,
      date: now,
      exercises: exercises,
    );
    activeStart = now;
    restEndsAt = null;
    _recomputeBests();
    _syncRestTicker();
    _persist();
    notifyListeners();
  }

  /// Remove um treino do histórico e recalcula os recordes.
  void deleteWorkout(String id) {
    final before = history.length;
    history.removeWhere((w) => w.id == id);
    if (history.length == before) return;
    _recomputeBests();
    _persist();
    notifyListeners();
  }


  Future<void> syncMyProfile() async {
    final session = cloud.session;
    if (session == null) return;
    try {
      await cloud.upsertProfile({
        'name': profile.name.trim(),
        'bio': profile.bio.trim(),
        'link': profile.link.trim(),
        'avatar_preset': profile.avatarPreset,
        'private_profile': settings.privateProfile,
        'show_stats': settings.showProfileStats,
        'show_history': settings.showProfileHistory,
      });
    } catch (_) {
      // Perfil público é best-effort; não bloqueia o app.
    }
  }

  Future<void> refreshFriends({bool quiet = false}) async {
    final session = cloud.session;
    if (session == null) {
      friendships.clear();
      friendProfilesById.clear();
      friendsError = null;
      friendsLoading = false;
      _notify();
      return;
    }
    if (!quiet) {
      friendsLoading = true;
      friendsError = null;
      _notify();
    }
    try {
      final rows = await cloud.fetchFriendships();
      final list = rows.map(Friendship.fromJson).toList();
      final ids = <String>{};
      for (final f in list) {
        if (f.requesterId != session.userId) ids.add(f.requesterId);
        if (f.addresseeId != session.userId) ids.add(f.addresseeId);
      }
      final profiles = ids.isEmpty ? <Map<String, dynamic>>[] : await cloud.fetchProfilesByIds(ids.toList());
      friendships
        ..clear()
        ..addAll(list);
      friendProfilesById.removeWhere((k, _) => !ids.contains(k));
      for (final p in profiles) {
        final fp = FriendProfile.fromJson(p);
        if (fp.userId.isNotEmpty) friendProfilesById[fp.userId] = fp;
      }
      friendsError = null;
    } on CloudException catch (e) {
      friendsError = e.code == 'table_missing'
          ? tr(
              'Recursos de amizade ainda não configurados no banco.',
              'Friend features are not configured in the database yet.',
              'Las funciones de amistad aún no están configuradas en la base de datos.',
            )
          : (e.message.isNotEmpty
              ? e.message
              : tr('Não foi possível carregar amizades.', 'Could not load friends.', 'No se pudieron cargar las amistades.'));
    } catch (_) {
      friendsError = tr('Não foi possível carregar amizades.', 'Could not load friends.', 'No se pudieron cargar las amistades.');
    } finally {
      friendsLoading = false;
      _notify();
    }
  }

  Future<List<FriendProfile>> searchPeople(String query) async {
    final session = cloud.session;
    if (session == null) {
      throw CloudException('not_authenticated', 'Faça login para buscar pessoas.');
    }
    final rows = await cloud.searchProfiles(query, limit: 30);
    final out = <FriendProfile>[];
    for (final row in rows) {
      final p = FriendProfile.fromJson(row);
      if (p.userId.isEmpty || p.userId == session.userId) continue;
      friendProfilesById[p.userId] = p;
      out.add(p);
    }
    return out;
  }

  Future<void> sendFriendRequestTo(String otherUserId) async {
    final existing = friendshipWith(otherUserId);
    if (existing != null) {
      await refreshFriends(quiet: true);
      return;
    }
    try {
      await cloud.sendFriendRequest(otherUserId);
    } on CloudException catch (e) {
      if (e.code != 'duplicate') rethrow;
    }
    await refreshFriends(quiet: true);
  }

  Future<void> acceptFriendRequestId(int id) async {
    await cloud.acceptFriendRequest(id);
    await refreshFriends(quiet: true);
  }

  Future<void> removeFriendshipId(int id) async {
    await cloud.deleteFriendship(id);
    friendships.removeWhere((f) => f.id == id);
    final uid = userId;
    final keep = <String>{};
    for (final f in friendships) {
      if (uid == null) break;
      if (f.requesterId != uid) keep.add(f.requesterId);
      if (f.addresseeId != uid) keep.add(f.addresseeId);
    }
    friendProfilesById.removeWhere((k, _) => !keep.contains(k));
    _notify();
    await refreshFriends(quiet: true);
  }

  @override
  void dispose() {
    _disposed = true;
    _syncDebounce?.cancel();
    _syncDebounce = null;
    _syncRetry?.cancel();
    _syncRetry = null;
    _restTicker?.cancel();
    _restTicker = null;
    cloud.dispose();
    super.dispose();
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



















