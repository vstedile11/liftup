import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../cloud.dart';
import '../i18n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'public_profile_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  bool _searching = false;
  String _query = '';
  List<FriendProfile> _results = const [];
  String? _searchError;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStore);
    unawaited(widget.store.refreshFriends(quiet: widget.store.friendships.isNotEmpty));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    widget.store.removeListener(_onStore);
    super.dispose();
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  void _onQueryChanged(String v) {
    _debounce?.cancel();
    final q = v.trim();
    setState(() {
      _query = q;
      _searchError = null;
      if (q.isEmpty) {
        _results = const [];
        _searching = false;
      }
    });
    if (q.isEmpty) return;
    _debounce = Timer(const Duration(milliseconds: 350), () => _runSearch(q));
  }

  Future<void> _runSearch(String q) async {
    if (!mounted) return;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final res = await widget.store.searchPeople(q);
      if (!mounted) return;
      if (_query.trim() != q) return;
      setState(() {
        _results = res;
      });
    } on CloudException catch (e) {
      if (!mounted) return;
      setState(() {
        _searchError = e.code == 'not_authenticated'
            ? tr('Entre na sua conta para buscar pessoas.', 'Sign in to search for people.', 'Inicia sesión para buscar personas.')
            : (e.code == 'table_missing'
                ? tr(
                    'A tabela de perfis ainda não foi criada no Supabase.',
                    'The profiles table has not been created in Supabase yet.',
                    'La tabla de perfiles aún no se ha creado en Supabase.',
                  )
                : (e.message.isNotEmpty ? e.message : tr('Erro ao buscar.', 'Search error.', 'Error al buscar.')));
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searchError = tr('Erro ao buscar pessoas.', 'Error searching people.', 'Error al buscar personas.');
      });
    } finally {
      if (mounted && _query.trim() == q) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _sendRequest(FriendProfile p) async {
    try {
      await widget.store.sendFriendRequestTo(p.userId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(tr('Solicitação enviada.', 'Request sent.', 'Solicitud enviada.'))));
    } on CloudException catch (e) {
      if (!mounted) return;
      final msg = e.code == 'duplicate'
          ? tr('Solicitação já existe.', 'Request already exists.', 'La solicitud ya existe.')
          : (e.message.isNotEmpty ? e.message : tr('Não foi possível enviar.', 'Could not send.', 'No se pudo enviar.'));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
      await widget.store.refreshFriends(quiet: true);
    }
  }

  Future<void> _accept(int friendshipId) async {
    try {
      await widget.store.acceptFriendRequestId(friendshipId);
    } on CloudException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message.isNotEmpty ? e.message : tr('Erro ao aceitar.', 'Error accepting.', 'Error al aceptar.'))));
    }
  }

  Future<void> _remove(int friendshipId, {String? confirmTitle}) async {
    if (confirmTitle != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: L.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(confirmTitle, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancelar', 'Cancel', 'Cancelar'), style: const TextStyle(color: L.soft))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Confirmar', 'Confirm', 'Confirmar'), style: const TextStyle(color: L.danger, fontWeight: FontWeight.w700))),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    try {
      await widget.store.removeFriendshipId(friendshipId);
    } on CloudException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message.isNotEmpty ? e.message : tr('Erro ao remover.', 'Error removing.', 'Error al eliminar.'))));
    }
  }

  void _openProfile(FriendProfile p) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PublicProfileScreen(store: widget.store, profile: p)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final signedIn = store.signedIn;
    final incoming = store.incomingRequests;
    final outgoing = store.outgoingRequests;
    final friends = store.friends;

    return Scaffold(
      backgroundColor: L.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    icon: const Icon(Icons.arrow_back_rounded, size: 24),
                  ),
                  Expanded(
                    child: Text(
                      tr('Amigos', 'Friends', 'Amigos'),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                    ),
                  ),
                  IconButton(
                    onPressed: store.friendsLoading ? null : () => store.refreshFriends(),
                    tooltip: tr('Atualizar', 'Refresh', 'Actualizar'),
                    icon: store.friendsLoading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.refresh_rounded, size: 22),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
                children: [
                  if (!signedIn)
                    _infoBanner(
                      icon: Icons.person_outline_rounded,
                      text: tr(
                        'Entre na sua conta para adicionar amigos e ver perfis de outras pessoas.',
                        'Sign in to add friends and view other people\'s profiles.',
                        'Inicia sesión para agregar amigos y ver perfiles de otras personas.',
                      ),
                    )
                  else ...[
                    TextField(
                      controller: _searchCtrl,
                      onChanged: _onQueryChanged,
                      style: const TextStyle(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: tr('Buscar por nome ou e-mail', 'Search by name or email', 'Buscar por nombre o correo'),
                        hintStyle: const TextStyle(color: L.faint),
                        prefixIcon: const Icon(Icons.search_rounded, color: L.soft),
                        filled: true,
                        fillColor: L.surface,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: L.blue, width: 1.4)),
                      ),
                    ),
                    if (_searching)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
                      ),
                    if (_searchError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_searchError!, style: const TextStyle(fontSize: 13.5, color: L.danger)),
                      ),
                    if (_query.isNotEmpty && !_searching && _searchError == null) ...[
                      const SizedBox(height: 18),
                      Text(tr('Resultados', 'Results', 'Resultados'), style: T.headline),
                      const SizedBox(height: 6),
                      if (_results.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(tr('Nenhuma pessoa encontrada.', 'No people found.', 'No se encontraron personas.'), style: const TextStyle(fontSize: 14, color: L.soft)),
                        )
                      else
                        ..._results.map((p) => _personTile(p)),
                    ],
                    const SizedBox(height: 22),
                    if (incoming.isNotEmpty) ...[
                      Text(tr('Solicitações recebidas', 'Incoming requests', 'Solicitudes recibidas'), style: T.headline),
                      const SizedBox(height: 8),
                      ...incoming.map((f) => _incomingTile(f)),
                      const SizedBox(height: 18),
                    ],
                    if (outgoing.isNotEmpty) ...[
                      Text(tr('Solicitações enviadas', 'Sent requests', 'Solicitudes enviadas'), style: T.headline),
                      const SizedBox(height: 8),
                      ...outgoing.map((f) => _outgoingTile(f)),
                      const SizedBox(height: 18),
                    ],
                    Row(
                      children: [
                        Expanded(child: Text(tr('Seus amigos', 'Your friends', 'Tus amigos'), style: T.headline)),
                        Text('${friends.length}', style: const TextStyle(fontSize: 14, color: L.soft, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (store.friendsError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(store.friendsError!, style: const TextStyle(fontSize: 13.5, color: L.danger)),
                      ),
                    if (friends.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          tr(
                            'Você ainda não tem amigos. Busque pelo nome ou e-mail acima.',
                            'You have no friends yet. Search by name or email above.',
                            'Aún no tienes amigos. Busca por nombre o correo arriba.',
                          ),
                          style: const TextStyle(fontSize: 14, color: L.soft, height: 1.4),
                        ),
                      )
                    else
                      ...friends.map((p) => _friendTile(p)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoBanner({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: L.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: L.line)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: L.soft),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14, color: L.soft, height: 1.4))),
        ],
      ),
    );
  }

  Widget _personTile(FriendProfile p) {
    final status = widget.store.friendshipLabelFor(p.userId);
    return _tileShell(
      p: p,
      trailing: _actionForStatus(status, p),
      onTap: () => _openProfile(p),
    );
  }

  Widget _actionForStatus(String status, FriendProfile p) {
    switch (status) {
      case 'friends':
        return _pill(tr('Amigos', 'Friends', 'Amigos'), muted: true);
      case 'outgoing':
        return _pill(tr('Pendente', 'Pending', 'Pendiente'), muted: true);
      case 'incoming':
        final f = widget.store.friendshipWith(p.userId);
        return TextButton(
          onPressed: f == null ? null : () => _accept(f.id),
          child: Text(tr('Aceitar', 'Accept', 'Aceptar'), style: const TextStyle(color: L.blue, fontWeight: FontWeight.w700)),
        );
      default:
        return TextButton(
          onPressed: () => _sendRequest(p),
          child: Text(tr('Adicionar', 'Add', 'Agregar'), style: const TextStyle(color: L.blue, fontWeight: FontWeight.w700)),
        );
    }
  }

  Widget _incomingTile(Friendship f) {
    final p = widget.store.profileFor(f.requesterId);
    final name = p?.displayName ?? tr('Usuário', 'User', 'Usuario');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AvatarCircle(size: 44, preset: p?.avatarPreset ?? 0),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      subtitle: Text(tr('Quer ser seu amigo', 'Wants to be your friend', 'Quiere ser tu amigo'), style: const TextStyle(fontSize: 12.5, color: L.soft)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(onPressed: () => _remove(f.id), child: Text(tr('Recusar', 'Decline', 'Rechazar'), style: const TextStyle(color: L.soft))),
          TextButton(onPressed: () => _accept(f.id), child: Text(tr('Aceitar', 'Accept', 'Aceptar'), style: const TextStyle(color: L.blue, fontWeight: FontWeight.w700))),
        ],
      ),
      onTap: p == null ? null : () => _openProfile(p),
    );
  }

  Widget _outgoingTile(Friendship f) {
    final p = widget.store.profileFor(f.addresseeId);
    final name = p?.displayName ?? tr('Usuário', 'User', 'Usuario');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AvatarCircle(size: 44, preset: p?.avatarPreset ?? 0),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      subtitle: Text(tr('Solicitação pendente', 'Pending request', 'Solicitud pendiente'), style: const TextStyle(fontSize: 12.5, color: L.soft)),
      trailing: TextButton(
        onPressed: () => _remove(f.id),
        child: Text(tr('Cancelar', 'Cancel', 'Cancelar'), style: const TextStyle(color: L.soft)),
      ),
      onTap: p == null ? null : () => _openProfile(p),
    );
  }

  Widget _friendTile(FriendProfile p) {
    return _tileShell(
      p: p,
      trailing: IconButton(
        icon: const Icon(Icons.person_remove_outlined, color: L.soft, size: 20),
        tooltip: tr('Remover amigo', 'Remove friend', 'Eliminar amigo'),
        onPressed: () {
          final f = widget.store.friendshipWith(p.userId);
          if (f == null) return;
          _remove(f.id, confirmTitle: tr('Remover ${p.displayName}?', 'Remove ${p.displayName}?', '¿Eliminar a ${p.displayName}?'));
        },
      ),
      onTap: () => _openProfile(p),
    );
  }

  Widget _tileShell({required FriendProfile p, required Widget trailing, VoidCallback? onTap}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AvatarCircle(size: 44, preset: p.avatarPreset),
      title: Text(p.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      subtitle: Text(
        p.bio.trim().isNotEmpty ? p.bio.trim() : (p.email.isNotEmpty ? p.email : tr('Atleta Liftup', 'Liftup athlete', 'Atleta Liftup')),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12.5, color: L.soft),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }

  Widget _pill(String text, {bool muted = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: muted ? L.surfaceHigh : L.blue.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: muted ? L.soft : L.blue)),
    );
  }
}
