import 'package:material_ui/material_ui.dart';

import '../cloud.dart';
import '../i18n.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import 'settings_common.dart';

/// Conta na nuvem: login/cadastro via Supabase Auth e sincronização dos dados.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final TextEditingController _email;
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _creating = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.store.accountEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final creating = _creating;
    final email = _email.text.trim();
    final pass = _password.text;
    if (!email.contains('@') ||
        email.length < 5 ||
        email.startsWith('@') ||
        email.endsWith('@')) {
      _toast(tr('Informe um e-mail válido.', 'Enter a valid email.', 'Ingresa un correo válido.'));
      return;
    }
    if (pass.length < 6) {
      _toast(tr(
        'A senha precisa ter ao menos 6 caracteres.',
        'Password must be at least 6 characters.',
        'La contraseña debe tener al menos 6 caracteres.',
      ));
      return;
    }
    if (creating && pass != _confirm.text) {
      _toast(tr('As senhas não conferem.', 'Passwords do not match.', 'Las contraseñas no coinciden.'));
      return;
    }
    setState(() => _busy = true);
    try {
      if (creating) {
        final needsConfirm = await widget.store.signUp(email, pass);
        if (!mounted) return;
        _password.clear();
        _confirm.clear();
        if (needsConfirm) {
          final next = widget.store.settings.copy()..accountEmail = email;
          await widget.store.saveSettings(next);
          if (!mounted) return;
          setState(() => _creating = false);
          _toast(tr(
            'Conta criada! Confirme seu e-mail e depois faça login.',
            'Account created! Confirm your email and then sign in.',
            '¡Cuenta creada! Confirma tu correo y luego inicia sesión.',
          ));
        } else {
          _toast(tr(
            'Conta criada. Seus dados estão sendo sincronizados com a nuvem.',
            'Account created. Your data is being synced to the cloud.',
            'Cuenta creada. Tus datos se están sincronizando con la nube.',
          ));
        }
      } else {
        await widget.store.signIn(email, pass);
        if (!mounted) return;
        _password.clear();
        _confirm.clear();
        _toast(tr(
          'Login realizado. Seus dados estão sendo sincronizados.',
          'Signed in. Your data is being synced.',
          'Sesión iniciada. Tus datos se están sincronizando.',
        ));
      }
    } on CloudException catch (e) {
      if (mounted) _toast(_errorMessage(e));
    } catch (_) {
      if (mounted) {
        _toast(tr(
          'Não foi possível concluir. Tente novamente.',
          'Could not complete. Please try again.',
          'No se pudo completar. Inténtalo de nuevo.',
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr('Alterar senha', 'Change password', 'Cambiar contraseña'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dialogField(current, tr('Senha atual', 'Current password', 'Contraseña actual')),
              const SizedBox(height: 10),
              _dialogField(next, tr('Nova senha', 'New password', 'Nueva contraseña')),
              const SizedBox(height: 10),
              _dialogField(confirm, tr('Confirmar nova senha', 'Confirm new password', 'Confirmar nueva contraseña')),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancelar', 'Cancel', 'Cancelar'), style: const TextStyle(color: L.soft)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Salvar', 'Save', 'Guardar'), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    final curText = current.text;
    final newText = next.text;
    final confirmText = confirm.text;
    current.dispose();
    next.dispose();
    confirm.dispose();
    if (saved != true || !mounted) return;
    if (curText.isEmpty) {
      _toast(tr('Informe a senha atual.', 'Enter your current password.', 'Ingresa la contraseña actual.'));
      return;
    }
    if (newText.length < 6) {
      _toast(tr(
        'A nova senha precisa ter ao menos 6 caracteres.',
        'New password must be at least 6 characters.',
        'La nueva contraseña debe tener al menos 6 caracteres.',
      ));
      return;
    }
    if (newText != confirmText) {
      _toast(tr('As senhas não conferem.', 'Passwords do not match.', 'Las contraseñas no coinciden.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.store.changePassword(curText, newText);
      if (!mounted) return;
      _toast(tr('Senha atualizada.', 'Password updated.', 'Contraseña actualizada.'));
    } on CloudException catch (e) {
      if (mounted) _toast(_errorMessage(e));
    } catch (_) {
      if (mounted) {
        _toast(tr(
          'Não foi possível alterar a senha. Tente novamente.',
          'Could not change the password. Please try again.',
          'No se pudo cambiar la contraseña. Inténtalo de nuevo.',
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    final store = widget.store;
    final pending = store.hasPendingChanges ||
        store.syncStatus == CloudSyncStatus.pending ||
        store.syncStatus == CloudSyncStatus.offline;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr('Sair da conta?', 'Sign out?', '¿Cerrar sesión?'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          pending
              ? tr(
                  'Ainda há alterações que não foram enviadas para a nuvem. Se sair agora, elas podem ser perdidas neste aparelho.',
                  'There are changes not yet uploaded to the cloud. If you sign out now, they may be lost on this device.',
                  'Aún hay cambios que no se enviaron a la nube. Si cierras sesión ahora, pueden perderse en este dispositivo.',
                )
              : tr(
                  'Seus dados ficam salvos na nuvem. Ao entrar de novo, eles voltam para este aparelho.',
                  'Your data stays saved in the cloud. Sign in again to restore it on this device.',
                  'Tus datos quedan guardados en la nube. Al iniciar sesión de nuevo, vuelven a este dispositivo.',
                ),
          style: const TextStyle(color: L.soft, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Voltar', 'Back', 'Volver'), style: const TextStyle(color: L.soft)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr('Sair', 'Sign out', 'Salir'),
              style: const TextStyle(color: L.danger, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.store.signOut();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    _email.text = widget.store.accountEmail;
    _toast(tr('Você saiu da conta.', 'You signed out.', 'Cerraste sesión.'));
  }

  Future<void> _syncNow() async {
    final ok = await widget.store.syncNow();
    if (!mounted) return;
    if (ok) {
      _toast(tr('Dados sincronizados.', 'Data synced.', 'Datos sincronizados.'));
    } else if (widget.store.syncError != null) {
      _toast(widget.store.syncError!);
    }
  }

  String _errorMessage(CloudException e) {
    if (e.statusCode == 429) {
      return tr(
        'Muitas tentativas. Aguarde alguns minutos e tente novamente.',
        'Too many attempts. Wait a few minutes and try again.',
        'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.',
      );
    }
    switch (e.code) {
      case 'invalid_credentials':
      case 'invalid_grant':
        return tr('E-mail ou senha inválidos.', 'Invalid email or password.', 'Correo o contraseña inválidos.');
      case 'email_not_confirmed':
        return tr(
          'Confirme seu e-mail antes de entrar. Verifique sua caixa de entrada.',
          'Confirm your email before signing in. Check your inbox.',
          'Confirma tu correo antes de iniciar sesión. Revisa tu bandeja de entrada.',
        );
      case 'user_already_exists':
      case 'email_exists':
        return tr(
          'Este e-mail já está cadastrado. Faça login.',
          'This email is already registered. Sign in.',
          'Este correo ya está registrado. Inicia sesión.',
        );
      case 'weak_password':
        return tr(
          'A senha é muito fraca. Use pelo menos 6 caracteres.',
          'Password is too weak. Use at least 6 characters.',
          'La contraseña es muy débil. Usa al menos 6 caracteres.',
        );
      case 'over_request_rate_limit':
      case 'rate_limit_exceeded':
        return tr(
          'Muitas tentativas. Aguarde alguns minutos e tente novamente.',
          'Too many attempts. Wait a few minutes and try again.',
          'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.',
        );
      case 'network':
      case 'timeout':
        return tr(
          'Sem conexão com a internet. Verifique sua rede e tente novamente.',
          'No internet connection. Check your network and try again.',
          'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.',
        );
      case 'signup_disabled':
        return tr(
          'O cadastro está desativado no momento.',
          'Sign up is disabled right now.',
          'El registro está desactivado en este momento.',
        );
      case 'table_missing':
        return tr(
          'O banco de dados ainda não foi configurado.',
          'The database is not configured yet.',
          'La base de datos aún no está configurada.',
        );
      case 'session_expired':
      case 'not_authenticated':
        return tr(
          'Sua sessão expirou. Entre novamente.',
          'Your session expired. Sign in again.',
          'Tu sesión expiró. Inicia sesión de nuevo.',
        );
      default:
        return tr(
          'Não foi possível concluir. Tente novamente.',
          'Could not complete. Please try again.',
          'No se pudo completar. Inténtalo de nuevo.',
        );
    }
  }

  (IconData, Color, String) _syncVisual(CloudSyncStatus status) {
    return switch (status) {
      CloudSyncStatus.syncing => (
          Icons.sync_rounded,
          L.blue,
          tr('Sincronizando...', 'Syncing...', 'Sincronizando...'),
        ),
      CloudSyncStatus.synced => (
          Icons.cloud_done_rounded,
          L.positive,
          tr('Tudo sincronizado', 'All synced', 'Todo sincronizado'),
        ),
      CloudSyncStatus.pending => (
          Icons.cloud_upload_outlined,
          L.soft,
          tr('Alterações pendentes', 'Pending changes', 'Cambios pendientes'),
        ),
      CloudSyncStatus.offline => (
          Icons.cloud_off_rounded,
          L.soft,
          tr('Sem conexão — salvando no aparelho', 'Offline — saving on device', 'Sin conexión — guardando en el dispositivo'),
        ),
      CloudSyncStatus.error => (
          Icons.error_outline_rounded,
          L.danger,
          tr('Erro ao sincronizar', 'Sync error', 'Error al sincronizar'),
        ),
      CloudSyncStatus.local => (
          Icons.cloud_off_rounded,
          L.soft,
          tr('Conta não conectada', 'Account not connected', 'Cuenta no conectada'),
        ),
    };
  }

  Widget _dialogField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: L.surfaceHigh,
        border: const OutlineInputBorder(borderSide: BorderSide.none),
      ),
    );
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<Widget> _signedOutChildren() {
    return [
      SettingsSection(
        _creating
            ? tr('Criar conta na nuvem', 'Create cloud account', 'Crear cuenta en la nube')
            : tr('Entrar na conta', 'Sign in', 'Iniciar sesión'),
        top: 4,
      ),
      SettingsCard(
        padding: const EdgeInsets.all(14),
        children: [
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            enabled: !_busy,
            decoration: InputDecoration(
              labelText: tr('E-mail', 'Email', 'Correo'),
              filled: true,
              fillColor: L.surfaceHigh,
              border: const OutlineInputBorder(borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _password,
            obscureText: _obscurePassword,
            enabled: !_busy,
            textInputAction: _creating ? TextInputAction.next : TextInputAction.done,
            onSubmitted: _creating ? null : (_) => _busy ? null : _submit(),
            decoration: InputDecoration(
              labelText: tr('Senha', 'Password', 'Contraseña'),
              filled: true,
              fillColor: L.surfaceHigh,
              border: const OutlineInputBorder(borderSide: BorderSide.none),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 20,
                  color: L.soft,
                ),
              ),
            ),
          ),
          if (_creating) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _confirm,
              obscureText: _obscurePassword,
              enabled: !_busy,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _busy ? null : _submit(),
              decoration: InputDecoration(
                labelText: tr('Confirmar senha', 'Confirm password', 'Confirmar contraseña'),
                filled: true,
                fillColor: L.surfaceHigh,
                border: const OutlineInputBorder(borderSide: BorderSide.none),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: L.blue,
                foregroundColor: Colors.white,
              ),
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(_creating
                      ? tr('Criar conta', 'Create account', 'Crear cuenta')
                      : tr('Entrar', 'Sign in', 'Iniciar sesión')),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      TextButton(
        onPressed: _busy
            ? null
            : () => setState(() {
                  _creating = !_creating;
                  _confirm.clear();
                }),
        child: Text(_creating
            ? tr('Já tenho conta — entrar', 'I already have an account — sign in', 'Ya tengo cuenta — iniciar sesión')
            : tr('Não tenho conta — criar conta', 'No account yet — create one', 'No tengo cuenta — crear una')),
      ),
      const SizedBox(height: 16),
      SettingsInfoBox(
        text: _creating
            ? tr(
                'Ao criar a conta, os dados deste aparelho são enviados para a nuvem. Depois você pode acessá-los em outros aparelhos com o mesmo login.',
                'When you create the account, this device\'s data is uploaded to the cloud. Then you can access it on other devices with the same login.',
                'Al crear la cuenta, los datos de este dispositivo se envían a la nube. Luego puedes acceder a ellos en otros dispositivos con el mismo inicio de sesión.',
              )
            : tr(
                'Ao entrar, os dados salvos na sua conta são baixados para este aparelho. Sem internet, o app continua funcionando com os dados locais e sincroniza depois.',
                'When you sign in, the data saved in your account is downloaded to this device. Offline, the app keeps working with local data and syncs later.',
                'Al iniciar sesión, los datos guardados en tu cuenta se descargan a este dispositivo. Sin internet, la app sigue funcionando con los datos locales y sincroniza después.',
              ),
      ),
      const SizedBox(height: 14),
      SettingsInfoBox(
        icon: Icons.lock_outline_rounded,
        text: tr(
          'Sua senha é protegida pelo Supabase Auth e nunca fica salva em texto puro no aparelho.',
          'Your password is protected by Supabase Auth and is never stored in plain text on the device.',
          'Tu contraseña está protegida por Supabase Auth y nunca se guarda en texto plano en el dispositivo.',
        ),
      ),
    ];
  }

  List<Widget> _signedInChildren(AppStore store) {
    final visual = _syncVisual(store.syncStatus);
    final last = store.lastSyncAt;
    final displayName = store.profile.name.trim().isEmpty
        ? tr('Atleta', 'Athlete', 'Atleta')
        : store.profile.name.trim();
    return [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: L.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 26,
              backgroundColor: L.surfaceHigh,
              child: Icon(Icons.person_rounded, size: 28, color: L.ink),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(displayName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(store.accountEmail, style: const TextStyle(fontSize: 13.5, color: L.soft)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: L.surfaceHigh, borderRadius: BorderRadius.circular(999)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_done_rounded, size: 13, color: L.soft),
                        const SizedBox(width: 4),
                        Text(
                          tr('Conta na nuvem', 'Cloud account', 'Cuenta en la nube'),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: L.soft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      SettingsSection(tr('Sincronização', 'Sync', 'Sincronización')),
      SettingsCard(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Icon(visual.$1, size: 22, color: visual.$2),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  visual.$3,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (last != null) ...[
            const SizedBox(height: 8),
            Text(
              '${tr('Última sincronização', 'Last sync', 'Última sincronización')}: '
              '${formatDateBr(last)} ${formatTimeHm(last.hour, last.minute)}',
              style: const TextStyle(fontSize: 12.5, color: L.soft),
            ),
          ],
          if (store.syncError != null && store.syncError!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              store.syncError!,
              style: const TextStyle(fontSize: 12.5, color: L.soft, height: 1.35),
            ),
          ] else if (store.syncStatus == CloudSyncStatus.pending) ...[
            const SizedBox(height: 8),
            Text(
              tr(
                'Suas alterações serão enviadas automaticamente quando houver internet.',
                'Your changes will be uploaded automatically when you are online.',
                'Tus cambios se enviarán automáticamente cuando tengas internet.',
              ),
              style: const TextStyle(fontSize: 12.5, color: L.soft, height: 1.35),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: store.syncStatus == CloudSyncStatus.syncing ? null : _syncNow,
              icon: store.syncStatus == CloudSyncStatus.syncing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded, size: 19),
              label: Text(tr('Sincronizar agora', 'Sync now', 'Sincronizar ahora')),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      SettingsInfoBox(
        text: tr(
          'Seus dados ficam salvos neste aparelho e são enviados para o banco na nuvem quando há internet. Sem conexão, você continua treinando normalmente e a sincronização acontece depois.',
          'Your data stays saved on this device and is uploaded to the cloud database when online. Offline, you keep training normally and sync happens later.',
          'Tus datos quedan guardados en este dispositivo y se envían a la base de datos en la nube cuando hay internet. Sin conexión, sigues entrenando normalmente y la sincronización ocurre después.',
        ),
      ),
      const SizedBox(height: 22),
      SettingsSection(tr('Segurança', 'Security', 'Seguridad')),
      SettingsActionButton(
        label: tr('Alterar senha', 'Change password', 'Cambiar contraseña'),
        icon: Icons.lock_reset_rounded,
        filled: false,
        onPressed: _busy ? null : _changePassword,
      ),
      const SizedBox(height: 12),
      SettingsActionButton(
        label: tr('Sair da conta', 'Sign out', 'Cerrar sesión'),
        icon: Icons.logout_rounded,
        danger: true,
        filled: false,
        onPressed: _busy ? null : _signOut,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final signedIn = store.signedIn;
        return SettingsScaffold(
          title: tr('Conta', 'Account', 'Cuenta'),
          subtitle: signedIn
              ? tr(
                  'Sua conta e seus dados ficam salvos na nuvem e também neste aparelho.',
                  'Your account and data are saved in the cloud and on this device.',
                  'Tu cuenta y tus datos quedan guardados en la nube y también en este dispositivo.',
                )
              : tr(
                  'Entre ou crie sua conta para ter os dados salvos na nuvem e acessar em qualquer aparelho.',
                  'Sign in or create your account to keep your data in the cloud and access it on any device.',
                  'Inicia sesión o crea tu cuenta para guardar tus datos en la nube y acceder desde cualquier dispositivo.',
                ),
          children: signedIn ? _signedInChildren(store) : _signedOutChildren(),
        );
      },
    );
  }
}
