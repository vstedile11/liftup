import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:liftup/cloud.dart';
import 'package:liftup/i18n.dart';
import 'package:liftup/settings.dart';
import 'package:liftup/store.dart';

Map<String, dynamic> _deepCopy(Map<String, dynamic> value) =>
    Map<String, dynamic>.from(jsonDecode(jsonEncode(value)) as Map);

/// Backend falso em memória para testar a sincronização sem rede.
class FakeCloudBackend implements CloudBackend {
  FakeCloudBackend({CloudSession? session, this.remote}) {
    _session = session;
  }

  CloudSession? _session;
  Map<String, dynamic>? remote;
  bool offline = false;
  bool signUpNeedsConfirmation = false;
  bool expireOnFetch = false;
  int uploads = 0;
  int fetches = 0;
  final Map<String, String> _passwords = {};

  @override
  CloudSession? get session => _session;

  set session(CloudSession? value) => _session = value;

  CloudSession _makeSession(String email) => CloudSession(
        userId: 'user-1',
        email: email,
        accessToken: 'access',
        refreshToken: 'refresh',
        expiresAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600,
      );

  @override
  Future<void> loadSavedSession() async {}

  @override
  Future<void> clearLocalSession() async {
    _session = null;
  }

  @override
  Future<SignUpResult> signUp(String email, String password) async {
    if (offline) throw CloudException('network', 'offline');
    if (signUpNeedsConfirmation) {
      return const SignUpResult(needsEmailConfirmation: true);
    }
    _passwords[email] = password;
    _session = _makeSession(email);
    return SignUpResult(session: _session);
  }

  @override
  Future<CloudSession> signIn(String email, String password) async {
    if (offline) throw CloudException('network', 'offline');
    if (_passwords.containsKey(email) && _passwords[email] != password) {
      throw CloudException('invalid_credentials', 'invalid');
    }
    _session = _makeSession(email);
    return _session!;
  }

  @override
  Future<void> signOut() async {
    _session = null;
  }

  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {
    final current = _session;
    if (current == null) throw CloudException('not_authenticated', 'no session');
    if (offline) throw CloudException('network', 'offline');
    if (_passwords.containsKey(current.email) &&
        _passwords[current.email] != currentPassword) {
      throw CloudException('invalid_credentials', 'invalid');
    }
    _passwords[current.email] = newPassword;
  }

  @override
  Future<Map<String, dynamic>?> fetchState() async {
    fetches++;
    if (offline) throw CloudException('network', 'offline');
    if (_session == null) throw CloudException('not_authenticated', 'no session');
    if (expireOnFetch) {
      expireOnFetch = false;
      _session = null;
      throw CloudException('session_expired', 'expired');
    }
    return remote == null ? null : _deepCopy(remote!);
  }

  @override
  Future<void> uploadState(Map<String, dynamic> state) async {
    uploads++;
    if (offline) throw CloudException('network', 'offline');
    if (_session == null) throw CloudException('not_authenticated', 'no session');
    remote = _deepCopy(state);
  }


  final List<Map<String, dynamic>> profiles = [];
  final List<Map<String, dynamic>> friendships = [];
  int _friendshipId = 1;

  @override
  Future<void> upsertProfile(Map<String, dynamic> profile) async {
    if (offline) throw CloudException('network', 'offline');
    if (_session == null) throw CloudException('not_authenticated', 'no session');
    final uid = _session!.userId;
    profiles.removeWhere((p) => p['user_id'] == uid);
    final row = Map<String, dynamic>.from(profile);
    row['user_id'] = uid;
    row['email'] = _session!.email;
    profiles.add(row);
  }

  @override
  Future<List<Map<String, dynamic>>> searchProfiles(String query, {int limit = 20}) async {
    if (offline) throw CloudException('network', 'offline');
    if (_session == null) throw CloudException('not_authenticated', 'no session');
    final q = query.trim().toLowerCase();
    return profiles
        .where((p) => (p['name'] ?? '').toString().toLowerCase().contains(q) || (p['email'] ?? '').toString().toLowerCase().contains(q))
        .take(limit)
        .map((p) => Map<String, dynamic>.from(p))
        .toList();
  }

  @override
  Future<List<Map<String, dynamic>>> fetchProfilesByIds(List<String> userIds) async {
    if (offline) throw CloudException('network', 'offline');
    if (_session == null) throw CloudException('not_authenticated', 'no session');
    return profiles.where((p) => userIds.contains(p['user_id'])).map((p) => Map<String, dynamic>.from(p)).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> fetchFriendships() async {
    if (offline) throw CloudException('network', 'offline');
    if (_session == null) throw CloudException('not_authenticated', 'no session');
    final uid = _session!.userId;
    return friendships
        .where((f) => f['requester_id'] == uid || f['addressee_id'] == uid)
        .map((f) => Map<String, dynamic>.from(f))
        .toList();
  }

  @override
  Future<void> sendFriendRequest(String addresseeId) async {
    if (offline) throw CloudException('network', 'offline');
    if (_session == null) throw CloudException('not_authenticated', 'no session');
    friendships.add({
      'id': _friendshipId++,
      'requester_id': _session!.userId,
      'addressee_id': addresseeId,
      'status': 'pending',
    });
  }

  @override
  Future<void> acceptFriendRequest(int friendshipId) async {
    if (offline) throw CloudException('network', 'offline');
    if (_session == null) throw CloudException('not_authenticated', 'no session');
    final idx = friendships.indexWhere((f) => f['id'] == friendshipId);
    if (idx >= 0) friendships[idx]['status'] = 'accepted';
  }

  @override
  Future<void> deleteFriendship(int friendshipId) async {
    if (offline) throw CloudException('network', 'offline');
    if (_session == null) throw CloudException('not_authenticated', 'no session');
    friendships.removeWhere((f) => f['id'] == friendshipId);
  }
  @override
  void dispose() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    currentLanguage = AppLanguage.pt;
  });

  tearDown(() {
    currentLanguage = AppLanguage.pt;
  });

  test('cadastro cria conta e envia os dados locais para a nuvem', () async {
    final cloud = FakeCloudBackend();
    final store = AppStore(cloud: cloud);
    addTearDown(store.dispose);
    await store.load();

    final profile = store.profile..name = 'Ana';
    await store.saveProfile(profile);
    expect(store.signedIn, isFalse);
    expect(store.syncStatus, CloudSyncStatus.local);

    final needsConfirmation = await store.signUp('ana@example.com', '123456');
    await store.syncNow();

    expect(needsConfirmation, isFalse);
    expect(store.signedIn, isTrue);
    expect(store.accountEmail, 'ana@example.com');
    expect(store.syncStatus, CloudSyncStatus.synced);
    expect(cloud.uploads, 1);
    expect((cloud.remote!['profile'] as Map)['name'], 'Ana');
    expect((cloud.remote!['settings'] as Map)['accountEmail'], 'ana@example.com');
    expect((cloud.remote!['settings'] as Map)['accountPasswordHash'], '');
  });

  test('login baixa o estado da nuvem e substitui o cache local', () async {
    final cloud = FakeCloudBackend(
      remote: {
        'profile': {
          'name': 'Nuvem',
          'bio': 'bio da nuvem',
          'link': '',
          'sex': 'Feminino',
          'birth': '',
          'height': '165 cm',
          'avatarPreset': 3,
        },
        'settings': {
          'language': 'pt',
          'weightUnit': 'kg',
          'accountEmail': 'antigo@example.com',
        },
        'history': [],
        'measurements': [],
        'bests': {},
      },
    );
    final store = AppStore(cloud: cloud);
    addTearDown(store.dispose);
    await store.load();

    final profile = store.profile..name = 'Local';
    await store.saveProfile(profile);

    await store.signIn('ana@example.com', '123456');
    await store.syncNow();

    expect(store.signedIn, isTrue);
    expect(store.profile.name, 'Nuvem');
    expect(store.profile.avatarPreset, 3);
    expect(store.accountEmail, 'ana@example.com');
    expect(store.syncStatus, CloudSyncStatus.synced);
    expect(cloud.uploads, 0);
    expect(cloud.fetches, 1);
  });

  test('alteração local com conta logada marca pendência e envia depois', () async {
    final cloud = FakeCloudBackend();
    final store = AppStore(cloud: cloud);
    addTearDown(store.dispose);
    await store.load();

    await store.signUp('ana@example.com', '123456');
    await store.syncNow();
    expect(store.syncStatus, CloudSyncStatus.synced);
    expect(cloud.uploads, 1);

    final next = store.settings.copy()..defaultSets = 4;
    await store.saveSettings(next);

    expect(store.hasPendingChanges, isTrue);
    expect(store.syncStatus, CloudSyncStatus.pending);

    final ok = await store.syncNow();
    expect(ok, isTrue);
    expect(store.hasPendingChanges, isFalse);
    expect(store.syncStatus, CloudSyncStatus.synced);
    expect(cloud.uploads, 2);
    expect((cloud.remote!['settings'] as Map)['defaultSets'], 4);
  });

  test('sem internet mantém os dados locais e sincroniza quando volta', () async {
    final cloud = FakeCloudBackend();
    final store = AppStore(cloud: cloud);
    addTearDown(store.dispose);
    await store.load();

    await store.signUp('ana@example.com', '123456');
    await store.syncNow();
    expect(store.syncStatus, CloudSyncStatus.synced);

    cloud.offline = true;
    final profile = store.profile..name = 'Treino offline';
    await store.saveProfile(profile);
    final offlineResult = await store.syncNow();

    expect(offlineResult, isFalse);
    expect(store.profile.name, 'Treino offline');
    expect(store.syncStatus, CloudSyncStatus.offline);
    expect(store.hasPendingChanges, isTrue);
    expect(store.syncError, isNotNull);

    cloud.offline = false;
    final onlineResult = await store.syncNow();

    expect(onlineResult, isTrue);
    expect(store.syncStatus, CloudSyncStatus.synced);
    expect(store.hasPendingChanges, isFalse);
    expect((cloud.remote!['profile'] as Map)['name'], 'Treino offline');
  });

  test('sessão expirada desloga mantendo os dados locais', () async {
    final cloud = FakeCloudBackend();
    final store = AppStore(cloud: cloud);
    addTearDown(store.dispose);
    await store.load();

    await store.signUp('ana@example.com', '123456');
    await store.syncNow();
    final profile = store.profile..name = 'Preservado';
    await store.saveProfile(profile);
    await store.syncNow();

    cloud.expireOnFetch = true;
    final ok = await store.syncNow();

    expect(ok, isFalse);
    expect(store.signedIn, isFalse);
    expect(store.syncStatus, CloudSyncStatus.local);
    expect(store.profile.name, 'Preservado');
    expect(store.accountEmail, 'ana@example.com');
    expect(store.notice, contains('sessão expirou'));
  });

  test('sair limpa o estado local e mantém os dados na nuvem', () async {
    final cloud = FakeCloudBackend();
    final store = AppStore(cloud: cloud);
    addTearDown(store.dispose);
    await store.load();

    await store.signUp('ana@example.com', '123456');
    await store.syncNow();
    final profile = store.profile..name = 'Nuvem';
    await store.saveProfile(profile);
    await store.syncNow();

    await store.signOut();

    expect(store.signedIn, isFalse);
    expect(store.syncStatus, CloudSyncStatus.local);
    expect(store.profile.name, '');
    expect(cloud.session, isNull);
    expect((cloud.remote!['profile'] as Map)['name'], 'Nuvem');

    final reloaded = AppStore(cloud: cloud);
    addTearDown(reloaded.dispose);
    await reloaded.load();
    expect(reloaded.signedIn, isFalse);
    expect(reloaded.profile.name, '');
  });

  test('cadastro com confirmação de e-mail pendente não loga na hora', () async {
    final cloud = FakeCloudBackend()..signUpNeedsConfirmation = true;
    final store = AppStore(cloud: cloud);
    addTearDown(store.dispose);
    await store.load();

    final needsConfirmation = await store.signUp('ana@example.com', '123456');

    expect(needsConfirmation, isTrue);
    expect(store.signedIn, isFalse);
    expect(store.syncStatus, CloudSyncStatus.local);
  });

  test('restaurar sessão ao abrir o app baixa o estado da nuvem', () async {
    final cloud = FakeCloudBackend(
      session: CloudSession(
        userId: 'user-1',
        email: 'ana@example.com',
        accessToken: 'access',
        refreshToken: 'refresh',
        expiresAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600,
      ),
      remote: {
        'profile': {
          'name': 'Servidor',
          'bio': '',
          'link': '',
          'sex': 'Masculino',
          'birth': '',
          'height': '',
          'avatarPreset': 0,
        },
        'settings': {'language': 'pt', 'weightUnit': 'kg'},
        'history': [],
        'measurements': [],
        'bests': {},
      },
    );
    final store = AppStore(cloud: cloud);
    addTearDown(store.dispose);
    await store.load();
    await store.syncNow();

    expect(store.signedIn, isTrue);
    expect(store.profile.name, 'Servidor');
    expect(store.syncStatus, CloudSyncStatus.synced);
  });

  test('alteração de senha verifica a senha atual e atualiza no backend', () async {
    final cloud = FakeCloudBackend();
    final store = AppStore(cloud: cloud);
    addTearDown(store.dispose);
    await store.load();

    await store.signUp('ana@example.com', '123456');
    await store.syncNow();

    await expectLater(
      store.changePassword('errada', '654321'),
      throwsA(isA<CloudException>().having((e) => e.code, 'code', 'invalid_credentials')),
    );
    await store.changePassword('123456', '654321');

    expect(cloud._passwords['ana@example.com'], '654321');
    expect(store.signedIn, isTrue);
  });

  test('preferências padrão continuam funcionando sem nuvem', () async {
    final store = AppStore(cloud: FakeCloudBackend());
    addTearDown(store.dispose);
    await store.load();
    await store.saveSettings(store.settings.copy()..weightUnit = WeightUnit.lb);

    expect(store.signedIn, isFalse);
    expect(store.settings.weightUnit, WeightUnit.lb);
    expect(store.syncStatus, CloudSyncStatus.local);
  });
}





