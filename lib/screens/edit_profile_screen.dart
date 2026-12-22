import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// Editar perfil — foto, dados públicos (Nome/Bio/Link) e privados
/// (Sexo/Data de nascimento/Altura), no estilo das capturas.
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
    _data = ProfileData()
      ..name = widget.store.profile.name
      ..bio = widget.store.profile.bio
      ..link = widget.store.profile.link
      ..sex = widget.store.profile.sex
      ..birth = widget.store.profile.birth
      ..height = widget.store.profile.height;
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
                    icon: const Icon(Icons.arrow_back_rounded, size: 24),
                  ),
                  const Expanded(
                    child: Text('Editar perfil',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                  ),
                  GestureDetector(
                    onTap: _save,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                      decoration: BoxDecoration(color: L.surfaceHigh, borderRadius: BorderRadius.circular(12)),
                      child: const Text('Concluído', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                children: [
                  Center(child: const AvatarCircle(size: 92, ring: true)),
                  const SizedBox(height: 12),
                  Center(
                    child: GestureDetector(
                      onTap: () => _soon('Alterar foto'),
                      child: const Text('Alterar foto', style: TextStyle(fontSize: 15, color: L.blue, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Text('Dados de perfil público', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                  const SizedBox(height: 6),
                  _field('Nome', _name, hint: 'Seu nome completo'),
                  _field('Bio', _bio, hint: 'Fale sobre você', maxLines: 2),
                  _field('Link', _link, hint: 'https://exemplo.com', keyboard: TextInputType.url),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Text('Dados privados', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                      const SizedBox(width: 8),
                      Icon(Icons.help_outline_rounded, size: 17, color: Colors.white.withValues(alpha: 0.3)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _valueRow('Sexo', _data.sex, () => _soon('Sexo')),
                  _valueRow('Data de nascimento', _data.birth.isEmpty ? 'Adicionar' : _data.birth, () => _soon('Data de nascimento')),
                  _valueRow('Altura', _data.height.isEmpty ? 'Adicionar' : _data.height, () => _soon('Altura')),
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
            width: 86,
            child: Padding(
              padding: EdgeInsets.only(top: maxLines > 1 ? 2 : 14),
              child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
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
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: L.blue, width: 1.4)),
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
    widget.store.saveProfile(_data
      ..name = _name.text.trim().isEmpty ? _data.name : _name.text.trim()
      ..bio = _bio.text.trim()
      ..link = _link.text.trim());
    Navigator.pop(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Perfil atualizado')));
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$what — em breve neste protótipo')));
  }
}