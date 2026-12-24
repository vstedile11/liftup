import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import '../widgets/pickers.dart';

/// Editar perfil — avatar, dados públicos (Nome/Bio/Link) e privados
/// (Sexo/Data de nascimento/Altura).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _link;
  late ProfileData _data;

  @override
  void initState() {
    super.initState();
    _data = ProfileData.fromJson(widget.store.profile.toJson());
    _name = TextEditingController(text: _data.name);
    _bio = TextEditingController(text: _data.bio);
    _link = TextEditingController(text: _data.link);
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _link.dispose();
    super.dispose();
  }

  String _sexDisplay(String raw) => switch (raw) {
        'Masculino' => tr('Masculino', 'Male', 'Masculino'),
        'Feminino' => tr('Feminino', 'Female', 'Femenino'),
        'Outro' => tr('Outro', 'Other', 'Otro'),
        'Prefiro não informar' => tr('Prefiro não informar', 'Prefer not to say', 'Prefiero no decirlo'),
        _ => raw,
      };

  DateTime? _parseBirth(String raw) {
    final parts = raw.split('/');
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    final date = DateTime(y, m, d);
    return (date.day == d && date.month == m && date.year == y) ? date : null;
  }

  Future<void> _pickAvatar() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final bottom = MediaQuery.of(ctx).padding.bottom;
        return StatefulBuilder(builder: (ctx, setSheet) {
          Future<void> pickImage(ImageSource source) async {
            try {
              final picker = ImagePicker();
              final x = await picker.pickImage(source: source, maxWidth: 512, maxHeight: 512, imageQuality: 80);
              if (x == null) return;
              final bytes = await File(x.path).readAsBytes();
              final b64 = base64Encode(bytes);
              if (!mounted) return;
              setState(() {
                _data.photoPath = x.path;
                _data.photoB64 = b64;
              });
              if (ctx.mounted) Navigator.pop(ctx);
            } catch (_) {
              if (!ctx.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Não foi possível abrir a foto.', 'Could not open photo.', 'No se pudo abrir la foto.'))));
            }
          }
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Text(tr('Foto de perfil', 'Profile photo', 'Foto de perfil'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3))),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _photoAction(icon: Icons.photo_library_rounded, label: tr('Galeria', 'Gallery', 'Galería'), onTap: () => pickImage(ImageSource.gallery))),
                  const SizedBox(width: 10),
                  Expanded(child: _photoAction(icon: Icons.photo_camera_rounded, label: tr('Câmera', 'Camera', 'Cámara'), onTap: () => pickImage(ImageSource.camera))),
                ]),
                if (_data.photoPath.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () { setState(() { _data.photoPath = ''; _data.photoB64 = ''; }); Navigator.pop(ctx); },
                      style: OutlinedButton.styleFrom(foregroundColor: L.danger, side: const BorderSide(color: L.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: Text(tr('Remover foto', 'Remove photo', 'Quitar foto')),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Text(tr('Ou escolha um avatar', 'Or choose an avatar', 'O elige un avatar'), style: const TextStyle(fontSize: 13.5, color: L.soft, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: avatarPresetCount,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 12, crossAxisSpacing: 12),
                  itemBuilder: (_, i) {
                    final selected = _data.photoPath.trim().isEmpty && i == _data.avatarPreset;
                    return InkWell(
                      onTap: () { setState(() { _data.avatarPreset = i; _data.photoPath = ''; _data.photoB64 = ''; }); Navigator.pop(ctx); },
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: selected ? L.blue : Colors.transparent, width: 2)),
                        child: Stack(alignment: Alignment.center, children: [
                          Center(child: AvatarCircle(size: 58, preset: i)),
                          if (selected)
                            Positioned(right: 0, bottom: 0, child: Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(color: L.blue, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, size: 13, color: Colors.white))),
                        ]),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Widget _photoAction({required IconData icon, required String label, required VoidCallback onTap}) {
    return Material(
      color: L.surfaceHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(children: [
            Icon(icon, color: L.ink, size: 24),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  Future<void> _pickSex() async {
    const values = ['Masculino', 'Feminino', 'Outro', 'Prefiro não informar'];
    final picked = await showLiftChoiceSheet<String>(
      context,
      title: tr('Sexo', 'Sex', 'Sexo'),
      selected: _data.sex,
      options: values.map((v) => (v, _sexDisplay(v), null)).toList(),
    );
    if (picked == null || !mounted) return;
    setState(() => _data.sex = picked);
  }

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final initial = _parseBirth(_data.birth) ?? DateTime(now.year - 25, now.month, now.day);
    final picked = await showLiftDatePicker(
      context,
      initial: initial,
      firstDate: DateTime(1900),
      lastDate: now,
      title: tr('Data de nascimento', 'Date of birth', 'Fecha de nacimiento'),
    );
    if (picked == null || !mounted) return;
    setState(() => _data.birth = formatDateBr(picked));
  }

  Future<void> _pickHeight() async {
    final digits = _data.height.replaceAll(RegExp(r'[^0-9]'), '');
    final picked = await showLiftNumberInput(
      context,
      title: tr('Altura', 'Height', 'Altura'),
      subtitle: tr('Em centímetros (cm)', 'In centimeters (cm)', 'En centímetros (cm)'),
      initial: digits,
      hint: '175',
      suffix: 'cm',
      allowDecimal: false,
      min: 80,
      max: 250,
    );
    if (picked == null || !mounted) return;
    setState(() => _data.height = '${picked.round()} cm');
  }

  @override
  Widget build(BuildContext context) {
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
                      tr('Editar perfil', 'Edit profile', 'Editar perfil'),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: tr('Concluído', 'Done', 'Listo'),
                    child: GestureDetector(
                      onTap: _save,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                        decoration: BoxDecoration(color: L.surfaceHigh, borderRadius: BorderRadius.circular(12)),
                        child: Text(
                          tr('Concluído', 'Done', 'Listo'),
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                children: [
                  Center(child: AvatarCircle(size: 92, ring: true, preset: _data.avatarPreset, photoPath: _data.photoPath)),
                  const SizedBox(height: 12),
                  Center(
                    child: GestureDetector(
                      onTap: _pickAvatar,
                      child: Text(
                        tr('Alterar foto', 'Change photo', 'Cambiar foto'),
                        style: const TextStyle(fontSize: 15, color: L.blue, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    tr('Dados de perfil público', 'Public profile details', 'Datos del perfil público'),
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                  ),
                  const SizedBox(height: 6),
                  _field(
                    tr('Nome', 'Name', 'Nombre'),
                    _name,
                    hint: tr('Seu nome completo', 'Your full name', 'Tu nombre completo'),
                  ),
                  _field(
                    'Bio',
                    _bio,
                    hint: tr('Fale sobre você', 'Tell us about yourself', 'Habla sobre ti'),
                    maxLines: 2,
                  ),
                  _field(
                    'Link',
                    _link,
                    hint: 'https://exemplo.com',
                    keyboard: TextInputType.url,
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Text(
                        tr('Dados privados', 'Private details', 'Datos privados'),
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.lock_outline_rounded, size: 16, color: L.faint),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _valueRow(
                    tr('Sexo', 'Sex', 'Sexo'),
                    _sexDisplay(_data.sex),
                    _pickSex,
                  ),
                  _valueRow(
                    tr('Data de nascimento', 'Date of birth', 'Fecha de nacimiento'),
                    _data.birth.isEmpty ? tr('Adicionar', 'Add', 'Añadir') : _data.birth,
                    _pickBirth,
                  ),
                  _valueRow(
                    tr('Altura', 'Height', 'Altura'),
                    _data.height.isEmpty ? tr('Adicionar', 'Add', 'Añadir') : _data.height,
                    _pickHeight,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller, {String? hint, int maxLines = 1, TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 78,
            child: Padding(
              padding: EdgeInsets.only(top: maxLines > 1 ? 2 : 14),
              child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: maxLines,
              keyboardType: keyboard,
              style: const TextStyle(fontSize: 15),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: L.faint),
                filled: true,
                fillColor: L.surface,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: L.blue, width: 1.4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _valueRow(String label, String value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: L.line, width: 0.6))),
        child: Row(
          children: [
            Expanded(flex: 2, child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
            const SizedBox(width: 14),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 14.5, color: L.blue, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    final messenger = ScaffoldMessenger.of(context);
    _data
      ..name = _name.text.trim().isEmpty ? _data.name : _name.text.trim()
      ..bio = _bio.text.trim()
      ..link = _link.text.trim();
    widget.store.saveProfile(_data);
    Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(tr('Perfil atualizado', 'Profile updated', 'Perfil actualizado'))));
  }
}
