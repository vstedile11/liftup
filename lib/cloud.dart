import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Projeto Supabase usado para conta e sincronização na nuvem.
/// A chave publishable é pública por design; a proteção dos dados fica nas
/// políticas de RLS da tabela `public.liftup_states` (ver `supabase/schema.sql`).
const String supabaseUrl = 'https://byuekaxjethjkaixmyue.supabase.co';
const String supabasePublishableKey =
    'sb_publishable_J_yscGAcYQfxfjbm_Mo4YA_aBre1qxl';

/// Sessão autenticada do Supabase Auth.
class CloudSession {
  const CloudSession({
    required this.userId,
    required this.email,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String userId;
  final String email;
  final String accessToken;
  final String refreshToken;

  /// Instante de expiração do access token (segundos desde a época Unix).
  final int expiresAt;

  bool get isExpiringSoon =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 >= expiresAt - 60;

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt,
      };

  static CloudSession fromJson(Map<String, dynamic> j) => CloudSession(
        userId: j['userId'] as String? ?? '',
        email: j['email'] as String? ?? '',
        accessToken: j['accessToken'] as String? ?? '',
        refreshToken: j['refreshToken'] as String? ?? '',
        expiresAt: (j['expiresAt'] as num?)?.toInt() ?? 0,
      );
}

class CloudException implements Exception {
  CloudException(this.code, [this.message = '', this.statusCode]);

  final String code;
  final String message;
  final int? statusCode;

  bool get isNetwork => code == 'network' || code == 'timeout';

  @override
  String toString() =>
      'CloudException($code${statusCode == null ? '' : ' $statusCode'}): $message';
}

class SignUpResult {
  const SignUpResult({
    this.session,
    this.needsEmailConfirmation = false,
  });

  final CloudSession? session;
  final bool needsEmailConfirmation;
}

/// Contrato mínimo de nuvem usado pelo [AppStore]. Permite trocar por um fake
/// nos testes sem depender de rede.
abstract class CloudBackend {
  CloudSession? get session;

  Future<void> loadSavedSession();

  Future<void> clearLocalSession();

  Future<SignUpResult> signUp(String email, String password);

  Future<CloudSession> signIn(String email, String password);

  Future<void> signOut();

  Future<void> changePassword(String currentPassword, String newPassword);

  Future<Map<String, dynamic>?> fetchState();

  Future<void> uploadState(Map<String, dynamic> state);

  /// Perfil público (para busca/amizades). Retorna mapas crus da tabela `profiles`.
  Future<void> upsertProfile(Map<String, dynamic> profile);

  Future<List<Map<String, dynamic>>> searchProfiles(String query, {int limit = 20});

  Future<List<Map<String, dynamic>>> fetchProfilesByIds(List<String> userIds);

  Future<List<Map<String, dynamic>>> fetchFriendships();

  Future<void> sendFriendRequest(String addresseeId);

  Future<void> acceptFriendRequest(int friendshipId);

  Future<void> deleteFriendship(int friendshipId);

  void dispose() {}
}

/// Cliente Supabase via REST (Auth + PostgREST) usando apenas `dart:io` e
/// `shared_preferences`, sem adicionar dependências ao app.
class CloudClient implements CloudBackend {
  CloudClient();

  static const _sessionKey = 'liftup.cloud.session.v1';

  CloudSession? _session;

  @override
  CloudSession? get session => _session;

  @override
  void dispose() {}

  @override
  Future<void> loadSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) {
      _session = null;
      return;
    }
    try {
      final loaded = CloudSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (loaded.userId.isEmpty ||
          loaded.email.isEmpty ||
          loaded.accessToken.isEmpty ||
          loaded.refreshToken.isEmpty) {
        await clearLocalSession();
      } else {
        _session = loaded;
      }
    } catch (_) {
      await clearLocalSession();
    }
  }

  @override
  Future<void> clearLocalSession() async {
    _session = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
    } catch (_) {
      // Sem prefs disponíveis: sessão em memória já foi limpa.
    }
  }

  Future<void> _saveSession(CloudSession session) async {
    _session = session;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
    } catch (_) {
      // Mantém a sessão em memória mesmo se a escrita local falhar.
    }
  }

  @override
  Future<SignUpResult> signUp(String email, String password) async {
    final res = await _request(
      'POST',
      '/auth/v1/signup',
      body: {'email': email, 'password': password},
    );
    if (res.statusCode >= 400) throw _errorFrom(res);
    final session = _extractSession(res.jsonMap);
    if (session != null) {
      await _saveSession(session);
      return SignUpResult(session: session);
    }
    return const SignUpResult(needsEmailConfirmation: true);
  }

  @override
  Future<CloudSession> signIn(String email, String password) async {
    final res = await _request(
      'POST',
      '/auth/v1/token?grant_type=password',
      body: {'email': email, 'password': password},
    );
    if (res.statusCode >= 400) throw _errorFrom(res);
    final session = _extractSession(res.jsonMap);
    if (session == null) {
      throw CloudException('invalid_response', 'Resposta de login inválida.', res.statusCode);
    }
    await _saveSession(session);
    return session;
  }

  @override
  Future<void> signOut() async {
    final current = _session;
    await clearLocalSession();
    if (current == null) return;
    // Best-effort: revoga a sessão no servidor sem bloquear o logout local
    // (importante quando o aparelho está sem internet).
    unawaited(() async {
      try {
        var token = current.accessToken;
        if (current.isExpiringSoon) {
          final res = await _request(
            'POST',
            '/auth/v1/token?grant_type=refresh_token',
            body: {'refresh_token': current.refreshToken},
          );
          if (res.statusCode < 400) {
            final refreshed = _extractSession(res.jsonMap);
            if (refreshed != null) token = refreshed.accessToken;
          }
        }
        await _request(
          'POST',
          '/auth/v1/logout',
          headers: {'Authorization': 'Bearer $token'},
        );
      } catch (_) {
        // Sem internet ou token já expirado: a sessão local já foi limpa.
      }
    }());
  }

  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {
    final current = _session;
    if (current == null) {
      throw CloudException('not_authenticated', 'Faça login para continuar.');
    }
    // Confirma a senha atual antes de trocar.
    await signIn(current.email, currentPassword);
    await _authorized('PUT', '/auth/v1/user', body: {'password': newPassword});
  }

  @override
  Future<Map<String, dynamic>?> fetchState() async {
    final res = await _authorized(
      'GET',
      '/rest/v1/liftup_states?select=data&limit=1',
    );
    if (res.body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is List && decoded.isNotEmpty) {
        final first = decoded.first;
        if (first is Map) {
          final data = first['data'];
          if (data is Map) return Map<String, dynamic>.from(data);
        }
      }
    } catch (_) {
      throw CloudException('invalid_response', 'Dados da nuvem inválidos.');
    }
    return null;
  }

  @override
  Future<void> uploadState(Map<String, dynamic> state) async {
    final current = _session;
    if (current == null) {
      throw CloudException('not_authenticated', 'Faça login para continuar.');
    }
    await _authorized(
      'POST',
      '/rest/v1/liftup_states?on_conflict=user_id',
      body: [
        {
          'user_id': current.userId,
          'data': state,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }
      ],
      extraHeaders: const {'Prefer': 'resolution=merge-duplicates,return=minimal'},
    );
  }

  Future<CloudSession> _refreshSession() async {
    final current = _session;
    if (current == null) {
      throw CloudException('not_authenticated', 'Faça login para continuar.');
    }
    final res = await _request(
      'POST',
      '/auth/v1/token?grant_type=refresh_token',
      body: {'refresh_token': current.refreshToken},
    );
    if (res.statusCode >= 400) {
      final err = _errorFrom(res);
      if (res.statusCode == 400 || res.statusCode == 401) {
        await clearLocalSession();
        throw CloudException('session_expired', err.message, res.statusCode);
      }
      throw err;
    }
    final next = _extractSession(res.jsonMap);
    if (next == null) {
      await clearLocalSession();
      throw CloudException('session_expired', 'Sessão expirada.', res.statusCode);
    }
    await _saveSession(next);
    return next;
  }

  Future<_CloudResponse> _authorized(
    String method,
    String path, {
    Object? body,
    Map<String, String>? extraHeaders,
  }) async {
    var current = _session;
    if (current == null) {
      throw CloudException('not_authenticated', 'Faça login para continuar.');
    }
    if (current.isExpiringSoon) current = await _refreshSession();

    Future<_CloudResponse> send() {
      final token = current!.accessToken;
      return _request(
        method,
        path,
        body: body,
        headers: {
          'Authorization': 'Bearer $token',
          ...?extraHeaders,
        },
      );
    }

    var res = await send();
    if (res.statusCode == 401) {
      current = await _refreshSession();
      res = await send();
    }
    if (res.statusCode >= 400) throw _errorFrom(res);
    return res;
  }

  CloudSession? _extractSession(Map<String, dynamic> json) {
    var map = json;
    if (json['access_token'] == null && json['session'] is Map) {
      map = Map<String, dynamic>.from(json['session'] as Map);
      if (map['user'] == null && json['user'] is Map) {
        map['user'] = json['user'];
      }
    }
    final token = map['access_token'];
    final refresh = map['refresh_token'];
    if (token is! String || token.isEmpty || refresh is! String || refresh.isEmpty) {
      return null;
    }
    final user = map['user'] is Map
        ? Map<String, dynamic>.from(map['user'] as Map)
        : const <String, dynamic>{};
    final userId = user['id'] as String? ?? '';
    final email = user['email'] as String? ?? '';
    if (userId.isEmpty || email.isEmpty) return null;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final expiresAt = (map['expires_at'] as num?)?.toInt() ??
        now + ((map['expires_in'] as num?)?.toInt() ?? 3600);
    return CloudSession(
      userId: userId,
      email: email,
      accessToken: token,
      refreshToken: refresh,
      expiresAt: expiresAt,
    );
  }

  Future<_CloudResponse> _request(
    String method,
    String path, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client
          .openUrl(method, Uri.parse('$supabaseUrl$path'))
          .timeout(const Duration(seconds: 12));
      request.headers.set('apikey', supabasePublishableKey);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      headers?.forEach((name, value) => request.headers.set(name, value));
      if (body != null) {
        final bytes = utf8.encode(jsonEncode(body));
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close().timeout(const Duration(seconds: 20));
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 20));
      return _CloudResponse(response.statusCode, text);
    } on CloudException {
      rethrow;
    } on SocketException {
      throw CloudException('network', 'Sem conexão com a internet.');
    } on HandshakeException {
      throw CloudException('network', 'Falha na conexão segura.');
    } on TimeoutException {
      throw CloudException('timeout', 'Tempo esgotado ao conectar.');
    } on HttpException catch (e) {
      throw CloudException('network', e.message);
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<void> upsertProfile(Map<String, dynamic> profile) async {
    final current = _session;
    if (current == null) {
      throw CloudException('not_authenticated', 'Faça login para continuar.');
    }
    final body = Map<String, dynamic>.from(profile);
    body['user_id'] = current.userId;
    body['email'] = current.email;
    body['updated_at'] = DateTime.now().toUtc().toIso8601String();
    await _authorized(
      'POST',
      '/rest/v1/profiles?on_conflict=user_id',
      body: [body],
      extraHeaders: const {'Prefer': 'resolution=merge-duplicates,return=minimal'},
    );
  }

  @override
  Future<List<Map<String, dynamic>>> searchProfiles(String query, {int limit = 20}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final safe = q.replaceAll(',', ' ').replaceAll('(', ' ').replaceAll(')', ' ').replaceAll('*', ' ').trim();
    final pattern = Uri.encodeQueryComponent('*$safe*');
    final res = await _authorized(
      'GET',
      '/rest/v1/profiles?select=user_id,name,email,bio,link,avatar_preset,private_profile,show_stats,show_history'
      '&or=(name.ilike.$pattern,email.ilike.$pattern)'
      '&order=name.asc&limit=$limit',
    );
    return _decodeList(res.body);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchProfilesByIds(List<String> userIds) async {
    final ids = userIds.where((e) => e.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return const [];
    final quoted = ids.map((id) => '"${id.replaceAll('"', '')}"').join(',');
    final inFilter = Uri.encodeQueryComponent('($quoted)');
    final res = await _authorized(
      'GET',
      '/rest/v1/profiles?select=user_id,name,email,bio,link,avatar_preset,private_profile,show_stats,show_history'
      '&user_id=in.$inFilter',
    );
    return _decodeList(res.body);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchFriendships() async {
    final current = _session;
    if (current == null) {
      throw CloudException('not_authenticated', 'Faça login para continuar.');
    }
    final uid = Uri.encodeQueryComponent(current.userId);
    final res = await _authorized(
      'GET',
      '/rest/v1/friendships?select=id,requester_id,addressee_id,status,created_at'
      '&or=(requester_id.eq.$uid,addressee_id.eq.$uid)'
      '&order=created_at.desc',
    );
    return _decodeList(res.body);
  }

  @override
  Future<void> sendFriendRequest(String addresseeId) async {
    final current = _session;
    if (current == null) {
      throw CloudException('not_authenticated', 'Faça login para continuar.');
    }
    if (addresseeId == current.userId) {
      throw CloudException('invalid', 'Você não pode adicionar a si mesmo.');
    }
    await _authorized(
      'POST',
      '/rest/v1/friendships',
      body: {
        'requester_id': current.userId,
        'addressee_id': addresseeId,
        'status': 'pending',
      },
      extraHeaders: const {'Prefer': 'return=minimal'},
    );
  }

  @override
  Future<void> acceptFriendRequest(int friendshipId) async {
    await _authorized(
      'PATCH',
      '/rest/v1/friendships?id=eq.$friendshipId',
      body: {'status': 'accepted'},
      extraHeaders: const {'Prefer': 'return=minimal'},
    );
  }

  @override
  Future<void> deleteFriendship(int friendshipId) async {
    await _authorized(
      'DELETE',
      '/rest/v1/friendships?id=eq.$friendshipId',
      extraHeaders: const {'Prefer': 'return=minimal'},
    );
  }

  List<Map<String, dynamic>> _decodeList(String body) {
    if (body.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(body);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {
      // cai no erro abaixo
    }
    throw CloudException('invalid_response', 'Resposta da nuvem inválida.');
  }

  CloudException _errorFrom(_CloudResponse res) {
    var code = '';
    var message = '';
    try {
      final j = res.jsonMap;
      final rawCode = j['error_code'] ?? j['code'] ?? j['error'];
      if (rawCode != null) code = rawCode.toString();
      final rawMessage = j['msg'] ?? j['message'] ?? j['error_description'] ?? j['error'];
      if (rawMessage != null) message = rawMessage.toString();
    } catch (_) {
      // Corpo não-JSON: usa status HTTP.
    }
    if (code == 'PGRST205' ||
        (res.statusCode == 404 && (res.body.contains('liftup_states') || res.body.contains('profiles') || res.body.contains('friendships')))) {
      code = 'table_missing';
    } else if (code == '23505') {
      code = 'duplicate';
    } else if (res.statusCode == 401 && code.isEmpty) {
      code = 'unauthorized';
    } else if (res.statusCode == 403 && code.isEmpty) {
      code = 'forbidden';
    }
    if (message.isEmpty) message = 'HTTP ${res.statusCode}';
    return CloudException(
      code.isEmpty ? 'http_${res.statusCode}' : code,
      message,
      res.statusCode,
    );
  }
}
class _CloudResponse {
  _CloudResponse(this.statusCode, this.body);

  final int statusCode;
  final String body;

  Map<String, dynamic> get jsonMap {
    if (body.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(body);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return <String, dynamic>{};
  }
}






