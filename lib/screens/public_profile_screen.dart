import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// Visualização pública de um perfil (como outros usuários veem).
/// - selfPreview=true: mostra como o SEU perfil aparece para os outros (usa dados locais).
/// - profile!=null: mostra o perfil público de outro usuário (apenas dados públicos).
class PublicProfileScreen extends StatelessWidget {
  const PublicProfileScreen({
    super.key,
    required this.store,
    this.profile,
    this.selfPreview = false,
  });

  final AppStore store;
  final FriendProfile? profile;
  final bool selfPreview;

  FriendProfile _selfAsProfile() {
    final p = store.profile;
    final s = store.settings;
    return FriendProfile(
      userId: store.userId ?? '',
      name: p.name,
      email: store.accountEmail,
      bio: p.bio,
      link: p.link,
      avatarPreset: p.avatarPreset,
      privateProfile: s.privateProfile,
      showStats: s.showProfileStats,
      showHistory: s.showProfileHistory,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = profile ?? _selfAsProfile();
    final isPrivate = p.privateProfile;
    final showStats = !isPrivate && p.showStats;
    final showHistory = !isPrivate && p.showHistory;
    final viewingOther = !selfPreview && profile != null;

    final workouts = store.recent;
    final totalWorkouts = store.totalWorkouts;
    final totalVolume = store.totalVolume;
    final totalMinutes = store.history.fold(0, (a, w) => a + w.minutes);
    final prCount = store.prCount;
    final friendCount = store.friends.length;

    return Scaffold(
      backgroundColor: L.bg,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: store,
          builder: (context, _) => Column(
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
                        selfPreview
                            ? tr('Pré-visualização', 'Preview', 'Vista previa')
                            : tr('Perfil', 'Profile', 'Perfil'),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                  children: [
                    if (selfPreview)
                      Container(
                        margin: const EdgeInsets.only(bottom: 18),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: L.surfaceHigh,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: L.line),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.visibility_outlined, size: 18, color: L.soft),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                tr(
                                  'É assim que outras pessoas veem seu perfil.',
                                  'This is how other people see your profile.',
                                  'Así es como otras personas ven tu perfil.',
                                ),
                                style: const TextStyle(fontSize: 13, color: L.soft, height: 1.35),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AvatarCircle(size: 92, ring: true, preset: p.avatarPreset),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              Text(
                                p.displayName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: T.title,
                              ),
                              if (p.bio.trim().isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  p.bio.trim(),
                                  style: const TextStyle(fontSize: 14, color: L.soft, height: 1.4),
                                ),
                              ],
                              if (p.link.trim().isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  p.link.trim(),
                                  style: const TextStyle(fontSize: 13.5, color: L.blue, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (isPrivate) ...[
                      const SizedBox(height: 18),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: L.surfaceHigh,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.lock_rounded, size: 14, color: L.soft),
                              const SizedBox(width: 8),
                              Text(
                                tr('Perfil privado', 'Private profile', 'Perfil privado'),
                                style: const TextStyle(fontSize: 12.5, color: L.soft, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (selfPreview) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _stat('$totalWorkouts', tr('Treinos', 'Workouts', 'Entrenos')),
                          _stat('$friendCount', tr('Amigos', 'Friends', 'Amigos')),
                          _stat('$prCount', tr('Recordes', 'PRs', 'Récords')),
                        ],
                      ),
                      const SizedBox(height: 26),
                      const Divider(color: L.line, height: 1),
                      const SizedBox(height: 20),
                      if (isPrivate)
                        _blockedCard(
                          icon: Icons.lock_outline_rounded,
                          title: tr('Este perfil é privado', 'This profile is private', 'Este perfil es privado'),
                          subtitle: tr(
                            'As informações de treino ficam visíveis apenas para o dono da conta.',
                            'Workout information is visible only to the account owner.',
                            'La información de entrenamiento solo es visible para el dueño de la cuenta.',
                          ),
                        )
                      else ...[
                        if (showStats) ...[
                          Text(tr('Estatísticas', 'Statistics', 'Estadísticas'), style: T.headline),
                          const SizedBox(height: 14),
                          _infoRow(tr('Treinos concluídos', 'Workouts completed', 'Entrenamientos completados'), '$totalWorkouts'),
                          _infoRow(tr('Volume total', 'Total volume', 'Volumen total'), store.volumeText(totalVolume)),
                          _infoRow(tr('Tempo total', 'Total time', 'Tiempo total'), '${formatHours(totalMinutes / 60)} h'),
                          _infoRow(tr('Recordes pessoais', 'Personal records', 'Récords personales'), '$prCount'),
                          const SizedBox(height: 22),
                        ] else
                          _blockedCard(
                            icon: Icons.bar_chart_rounded,
                            title: tr('Estatísticas ocultas', 'Statistics hidden', 'Estadísticas ocultas'),
                            subtitle: tr(
                              'Este usuário optou por não mostrar estatísticas.',
                              'This user chose not to show statistics.',
                              'Este usuario eligió no mostrar estadísticas.',
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(tr('Treinos recentes', 'Recent workouts', 'Entrenamientos recientes'), style: T.headline),
                        const SizedBox(height: 10),
                        if (!showHistory)
                          _blockedCard(
                            icon: Icons.history_rounded,
                            title: tr('Histórico oculto', 'History hidden', 'Historial oculto'),
                            subtitle: tr(
                              'Este usuário optou por não mostrar o histórico.',
                              'This user chose not to show history.',
                              'Este usuario eligió no mostrar el historial.',
                            ),
                          )
                        else if (workouts.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text(
                              tr('Nenhum treino registrado ainda.', 'No workouts recorded yet.', 'Aún no hay entrenamientos registrados.'),
                              style: const TextStyle(fontSize: 14, color: L.soft),
                            ),
                          )
                        else
                          ...workouts.take(5).map((w) => _workoutTile(w)),
                      ],
                    ] else ...[
                      const Divider(color: L.line, height: 1),
                      const SizedBox(height: 18),
                      if (isPrivate)
                        _blockedCard(
                          icon: Icons.lock_outline_rounded,
                          title: tr('Este perfil é privado', 'This profile is private', 'Este perfil es privado'),
                          subtitle: tr(
                            'As informações de treino ficam visíveis apenas para o dono da conta.',
                            'Workout information is visible only to the account owner.',
                            'La información de entrenamiento solo es visible para el dueño de la cuenta.',
                          ),
                        )
                      else
                        _blockedCard(
                          icon: Icons.info_outline_rounded,
                          title: tr('Perfil público', 'Public profile', 'Perfil público'),
                          subtitle: tr(
                            'Nome, bio e foto são exibidos aqui. Estatísticas detalhadas e histórico ficam disponíveis no próprio app da pessoa, conforme as configurações de privacidade dela.',
                            'Name, bio, and photo are shown here. Detailed stats and history are available in the person\'s own app, according to their privacy settings.',
                            'El nombre, la bio y la foto se muestran aquí. Las estadísticas detalladas y el historial están disponibles en la propia app de la persona, según su configuración de privacidad.',
                          ),
                        ),
                      if (viewingOther) ...[
                        const SizedBox(height: 18),
                        _friendAction(context, p),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _friendAction(BuildContext context, FriendProfile p) {
    final status = store.friendshipLabelFor(p.userId);
    final f = store.friendshipWith(p.userId);
    String label;
    VoidCallback? onTap;
    switch (status) {
      case 'friends':
        label = tr('Remover amigo', 'Remove friend', 'Eliminar amigo');
        onTap = f == null
            ? null
            : () async {
                await store.removeFriendshipId(f.id);
                if (context.mounted) Navigator.pop(context);
              };
        break;
      case 'outgoing':
        label = tr('Cancelar solicitação', 'Cancel request', 'Cancelar solicitud');
        onTap = f == null ? null : () => store.removeFriendshipId(f.id);
        break;
      case 'incoming':
        label = tr('Aceitar solicitação', 'Accept request', 'Aceptar solicitud');
        onTap = f == null ? null : () => store.acceptFriendRequestId(f.id);
        break;
      default:
        label = tr('Adicionar amigo', 'Add friend', 'Agregar amigo');
        onTap = () async {
          try {
            await store.sendFriendRequestTo(p.userId);
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(tr('Solicitação enviada.', 'Request sent.', 'Solicitud enviada.'))));
            }
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(tr('Não foi possível enviar.', 'Could not send.', 'No se pudo enviar.'))));
            }
          }
        };
    }
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: status == 'friends' ? L.surfaceHigh : L.ink,
          foregroundColor: status == 'friends' ? L.ink : L.bg,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _stat(String value, String label) => Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12.5, color: L.soft)),
        ],
      );

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 14.5, color: L.soft))),
            Text(value, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
          ],
        ),
      );

  Widget _blockedCard({required IconData icon, required String title, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: L.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: L.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: L.soft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 13, color: L.soft, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _workoutTile(Workout w) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  w.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -0.2),
                ),
              ),
              Text(longDate(w.date), style: const TextStyle(fontSize: 12.5, color: L.soft)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${w.minutes} min  ·  ${w.totalSets} ${tr('séries', 'sets', 'series')}  ·  ${store.volumeText(w.volume)}',
            style: const TextStyle(fontSize: 13, color: L.soft),
          ),
          const SizedBox(height: 10),
          const Divider(color: L.line, height: 1),
        ],
      ),
    );
  }
}
