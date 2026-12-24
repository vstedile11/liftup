import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../models.dart';
import '../settings.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/pickers.dart';
import 'settings_common.dart';

/// Medidas corporais: peso, gordura corporal e circunferências (cm).
class MeasurementsScreen extends StatelessWidget {
  const MeasurementsScreen({super.key, required this.store});
  final AppStore store;

  void _add(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _MeasurementFormSheet(store: store),
    );
  }

  Future<void> _remove(BuildContext context, BodyMeasurement m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: L.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          tr('Remover medida?', 'Remove measurement?', '¿Eliminar medida?'),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          formatDateBr(m.date),
          style: const TextStyle(color: L.soft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancelar', 'Cancel', 'Cancelar'), style: const TextStyle(color: L.soft)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr('Remover', 'Remove', 'Eliminar'),
              style: const TextStyle(color: L.danger, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await store.removeMeasurement(m.id);
  }

  String _cm(double? v) => v == null ? '' : '${kg(v)} cm';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final list = store.measurementsRecent;
        final weightDelta = _weightDelta(list);
        return SettingsScaffold(
          title: tr('Medidas', 'Measurements', 'Medidas'),
          subtitle: tr(
            'Acompanhe peso, gordura corporal e circunferências ao longo do tempo.',
            'Track weight, body fat and circumferences over time.',
            'Sigue peso, grasa corporal y circunferencias a lo largo del tiempo.',
          ),
          children: [
            SettingsActionButton(
              label: tr('Adicionar medida', 'Add measurement', 'Añadir medida'),
              icon: Icons.add_rounded,
              onPressed: () => _add(context),
            ),
            if (weightDelta != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: L.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: L.line.withValues(alpha: 0.7)),
                ),
                child: Row(
                  children: [
                    Icon(
                      weightDelta > 0
                          ? Icons.trending_up_rounded
                          : (weightDelta < 0 ? Icons.trending_down_rounded : Icons.trending_flat_rounded),
                      size: 20,
                      color: L.soft,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr(
                          'Variação de peso: ${weightDelta > 0 ? '+' : ''}${store.weightText(weightDelta)}',
                          'Weight change: ${weightDelta > 0 ? '+' : ''}${store.weightText(weightDelta)}',
                          'Cambio de peso: ${weightDelta > 0 ? '+' : ''}${store.weightText(weightDelta)}',
                        ),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: L.soft),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 12),
                child: Column(
                  children: [
                    const Icon(Icons.straighten_rounded, size: 34, color: L.faint),
                    const SizedBox(height: 10),
                    Text(
                      tr(
                        'Nenhuma medida registrada ainda.\nToque em “Adicionar medida” para começar.',
                        'No measurements recorded yet.\nTap “Add measurement” to start.',
                        'Aún no hay medidas registradas.\nToca “Añadir medida” para empezar.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: L.soft, height: 1.4),
                    ),
                  ],
                ),
              )
            else
              ...list.map((m) => _card(context, m)),
          ],
        );
      },
    );
  }

  double? _weightDelta(List<BodyMeasurement> list) {
    final withWeight = list.where((m) => m.weightKg != null).toList();
    if (withWeight.length < 2) return null;
    // list está em ordem decrescente: first = mais recente, last = mais antiga.
    return withWeight.first.weightKg! - withWeight.last.weightKg!;
  }

  Widget _card(BuildContext context, BodyMeasurement m) {
    final chips = <(String, String)>[
      if (m.bodyFat != null) (tr('Gordura', 'Body fat', 'Grasa'), '${kg(m.bodyFat!)}%'),
      if (m.chest != null) (tr('Peito', 'Chest', 'Pecho'), _cm(m.chest)),
      if (m.waist != null) (tr('Cintura', 'Waist', 'Cintura'), _cm(m.waist)),
      if (m.hip != null) (tr('Quadril', 'Hips', 'Cadera'), _cm(m.hip)),
      if (m.arm != null) (tr('Braço', 'Arm', 'Brazo'), _cm(m.arm)),
      if (m.thigh != null) (tr('Coxa', 'Thigh', 'Muslo'), _cm(m.thigh)),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
      decoration: BoxDecoration(
        color: L.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: L.line.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 15, color: L.soft),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  formatDateBr(m.date),
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: L.soft),
                ),
              ),
              IconButton(
                onPressed: () => _remove(context, m),
                tooltip: tr('Remover medida', 'Remove measurement', 'Eliminar medida'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: L.faint),
              ),
            ],
          ),
          if (m.weightKg != null) ...[
            const SizedBox(height: 2),
            Text(
              store.weightText(m.weightKg!),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.7),
            ),
          ],
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: chips
                    .map((c) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: L.surfaceHigh,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${c.$1}: ${c.$2}',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: L.ink),
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],
          if (m.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                m.notes.trim(),
                style: const TextStyle(fontSize: 13, color: L.soft, height: 1.35),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MeasurementFormSheet extends StatefulWidget {
  const _MeasurementFormSheet({required this.store});
  final AppStore store;

  @override
  State<_MeasurementFormSheet> createState() => _MeasurementFormSheetState();
}

class _MeasurementFormSheetState extends State<_MeasurementFormSheet> {
  DateTime _date = DateTime.now();
  final _weight = TextEditingController();
  final _fat = TextEditingController();
  final _chest = TextEditingController();
  final _waist = TextEditingController();
  final _hip = TextEditingController();
  final _arm = TextEditingController();
  final _thigh = TextEditingController();
  final _notes = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _weight.dispose();
    _fat.dispose();
    _chest.dispose();
    _waist.dispose();
    _hip.dispose();
    _arm.dispose();
    _thigh.dispose();
    _notes.dispose();
    super.dispose();
  }

  double? _parse(TextEditingController c, String label, {double? min, double? max}) {
    final raw = c.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw);
    if (v == null || v < 0 || (min != null && v < min) || (max != null && v > max)) {
      throw FormatException(label);
    }
    return v;
  }

  Future<void> _pickDate() async {
    final picked = await showLiftDatePicker(
      context,
      initial: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      title: tr('Data da medida', 'Measurement date', 'Fecha de la medida'),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    final settings = widget.store.settings;
    try {
      final weightInUnit = _parse(_weight, tr('peso', 'weight', 'peso'), min: 0.1, max: 1500);
      final fat = _parse(_fat, tr('gordura corporal', 'body fat', 'grasa corporal'), max: 80);
      final chest = _parse(_chest, tr('peito', 'chest', 'pecho'), max: 300);
      final waist = _parse(_waist, tr('cintura', 'waist', 'cintura'), max: 300);
      final hip = _parse(_hip, tr('quadril', 'hips', 'cadera'), max: 300);
      final arm = _parse(_arm, tr('braço', 'arm', 'brazo'), max: 150);
      final thigh = _parse(_thigh, tr('coxa', 'thigh', 'muslo'), max: 200);

      if (weightInUnit == null &&
          fat == null &&
          chest == null &&
          waist == null &&
          hip == null &&
          arm == null &&
          thigh == null) {
        setState(() => _error = tr(
              'Preencha pelo menos uma medida.',
              'Fill in at least one measurement.',
              'Completa al menos una medida.',
            ));
        return;
      }

      setState(() {
        _saving = true;
        _error = null;
      });

      final measurement = BodyMeasurement(
        id: 'm${DateTime.now().microsecondsSinceEpoch}',
        date: DateTime(_date.year, _date.month, _date.day),
        weightKg: weightInUnit == null ? null : settings.kgFromDisplay(weightInUnit),
        bodyFat: fat,
        chest: chest,
        waist: waist,
        hip: hip,
        arm: arm,
        thigh: thigh,
        notes: _notes.text.trim(),
      );
      await widget.store.addMeasurement(measurement);
      if (!mounted) return;
      Navigator.pop(context);
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = tr(
          'Valor inválido em “${e.message}”.',
          'Invalid value in “${e.message}”.',
          'Valor inválido en “${e.message}”.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final insets = MediaQuery.of(context).viewInsets.bottom;
    final unit = widget.store.settings.weightUnitLabel;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('Nova medida', 'New measurement', 'Nueva medida'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3),
              ),
              const SizedBox(height: 3),
              Text(
                tr(
                  'Preencha apenas o que quiser registrar.',
                  'Fill in only what you want to record.',
                  'Completa solo lo que quieras registrar.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, color: L.soft),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(color: L.surfaceHigh, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 17, color: L.soft),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tr('Data', 'Date', 'Fecha'),
                          style: const TextStyle(fontSize: 14.5, color: L.soft, fontWeight: FontWeight.w500),
                        ),
                      ),
                      Text(
                        formatDateBr(_date),
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down_rounded, size: 19, color: L.soft),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _field(tr('Peso ($unit)', 'Weight ($unit)', 'Peso ($unit)'), _weight, suffix: unit),
              const SizedBox(height: 10),
              _field(tr('Gordura corporal (%)', 'Body fat (%)', 'Grasa corporal (%)'), _fat, suffix: '%'),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _field(tr('Peito (cm)', 'Chest (cm)', 'Pecho (cm)'), _chest, suffix: 'cm')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(tr('Cintura (cm)', 'Waist (cm)', 'Cintura (cm)'), _waist, suffix: 'cm')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(tr('Quadril (cm)', 'Hips (cm)', 'Cadera (cm)'), _hip, suffix: 'cm')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(tr('Braço (cm)', 'Arm (cm)', 'Brazo (cm)'), _arm, suffix: 'cm')),
                ],
              ),
              const SizedBox(height: 10),
              _field(tr('Coxa (cm)', 'Thigh (cm)', 'Muslo (cm)'), _thigh, suffix: 'cm'),
              const SizedBox(height: 10),
              TextField(
                controller: _notes,
                maxLines: 2,
                maxLength: 200,
                decoration: InputDecoration(
                  hintText: tr('Observações (opcional)', 'Notes (optional)', 'Notas (opcional)'),
                  hintStyle: const TextStyle(color: L.faint),
                  filled: true,
                  fillColor: L.surfaceHigh,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 4),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: L.danger, fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(tr('Salvar medida', 'Save measurement', 'Guardar medida')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller, {String? suffix}) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 13, color: L.soft),
        suffixText: suffix,
        suffixStyle: const TextStyle(color: L.soft, fontSize: 13),
        filled: true,
        fillColor: L.surfaceHigh,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: L.blue, width: 1.4),
        ),
      ),
    );
  }
}
