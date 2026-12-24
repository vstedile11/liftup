import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../fmt.dart';
import '../i18n.dart';
import '../settings.dart';
import '../theme.dart';

/// Bottom sheet genérico de escolha única (configurações, descanso, séries...).
Future<V?> showLiftChoiceSheet<V>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<(V value, String label, String? detail)> options,
  V? selected,
}) {
  return showModalBottomSheet<V>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final bottom = MediaQuery.of(ctx).padding.bottom;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.82),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Column(
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                    ),
                    if (subtitle != null && subtitle.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13.5, color: L.soft),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(color: L.surface, borderRadius: BorderRadius.circular(16)),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < options.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, thickness: 0.6, indent: 16, endIndent: 16, color: L.line),
                      InkWell(
                        onTap: () => Navigator.pop(ctx, options[i].$1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      options[i].$2,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: selected == options[i].$1 ? FontWeight.w700 : FontWeight.w500,
                                        color: L.ink,
                                      ),
                                    ),
                                    if (options[i].$3 != null && options[i].$3!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        options[i].$3!,
                                        style: const TextStyle(fontSize: 12.5, color: L.soft, height: 1.3),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Icon(
                                selected == options[i].$1
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 21,
                                color: selected == options[i].$1 ? L.blue : L.faint,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<DateTime?> showLiftDatePicker(
  BuildContext context, {
  required DateTime initial,
  DateTime? firstDate,
  DateTime? lastDate,
  String? title,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _LiftDateSheet(
      initial: initial,
      firstDate: firstDate ?? DateTime(1900),
      lastDate: lastDate ?? DateTime(2100),
      title: title ?? tr('Selecionar data', 'Select date', 'Seleccionar fecha'),
    ),
  );
}

class _LiftDateSheet extends StatefulWidget {
  const _LiftDateSheet({required this.initial, required this.firstDate, required this.lastDate, required this.title});
  final DateTime initial;
  final DateTime firstDate;
  final DateTime lastDate;
  final String title;

  @override
  State<_LiftDateSheet> createState() => _LiftDateSheetState();
}

class _LiftDateSheetState extends State<_LiftDateSheet> {
  late int _day;
  late int _month;
  late int _year;

  @override
  void initState() {
    super.initState();
    var d = widget.initial;
    if (d.isBefore(widget.firstDate)) d = widget.firstDate;
    if (d.isAfter(widget.lastDate)) d = widget.lastDate;
    _day = d.day;
    _month = d.month;
    _year = d.year;
  }

  int get _daysInMonth => DateTime(_year, _month + 1, 0).day;

  void _clampDay() {
    final maxDay = _daysInMonth;
    if (_day > maxDay) _day = maxDay;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final years = [for (var y = widget.lastDate.year; y >= widget.firstDate.year; y--) y];
    final months = [for (var m = 1; m <= 12; m++) m];
    final days = [for (var d = 1; d <= _daysInMonth; d++) d];
    final firstMonth = _year == widget.firstDate.year ? widget.firstDate.month : 1;
    final lastMonth = _year == widget.lastDate.year ? widget.lastDate.month : 12;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: _dropdown<int>(
                  label: tr('Dia', 'Day', 'Día'),
                  value: _day,
                  values: days,
                  text: (v) => '$v',
                  onChanged: (v) => setState(() {
                    _day = v;
                    _clampDay();
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 6,
                child: _dropdown<int>(
                  label: tr('Mês', 'Month', 'Mes'),
                  value: _month.clamp(firstMonth, lastMonth),
                  values: months.where((m) => m >= firstMonth && m <= lastMonth).toList(),
                  text: (m) {
                    final name = monthName(m);
                    return name[0].toUpperCase() + name.substring(1);
                  },
                  onChanged: (v) => setState(() {
                    _month = v;
                    _clampDay();
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: _dropdown<int>(
                  label: tr('Ano', 'Year', 'Año'),
                  value: _year,
                  values: years,
                  text: (y) => '$y',
                  onChanged: (v) => setState(() {
                    _year = v;
                    final fm = _year == widget.firstDate.year ? widget.firstDate.month : 1;
                    final lm = _year == widget.lastDate.year ? widget.lastDate.month : 12;
                    _month = _month.clamp(fm, lm);
                    _clampDay();
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, DateTime(_year, _month, _day)),
              child: Text(tr('Confirmar', 'Confirm', 'Confirmar')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdown<V>({
    required String label,
    required V value,
    required List<V> values,
    required String Function(V) text,
    required ValueChanged<V> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, color: L.soft, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: L.surfaceHigh, borderRadius: BorderRadius.circular(12)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<V>(
              value: values.contains(value) ? value : values.first,
              isExpanded: true,
              dropdownColor: L.surfaceHigh,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 19, color: L.soft),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: L.ink),
              items: values
                  .map((v) => DropdownMenuItem<V>(
                        value: v,
                        child: Text(text(v), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}

Future<(int, int)?> showLiftTimePicker(
  BuildContext context, {
  required int hour,
  required int minute,
  String? title,
}) {
  return showModalBottomSheet<(int, int)>(
    context: context,
    showDragHandle: true,
    builder: (_) => _LiftTimeSheet(
      hour: hour.clamp(0, 23),
      minute: minute.clamp(0, 59),
      title: title ?? tr('Escolher horário', 'Choose time', 'Elegir hora'),
    ),
  );
}

class _LiftTimeSheet extends StatefulWidget {
  const _LiftTimeSheet({required this.hour, required this.minute, required this.title});
  final int hour;
  final int minute;
  final String title;

  @override
  State<_LiftTimeSheet> createState() => _LiftTimeSheetState();
}

class _LiftTimeSheetState extends State<_LiftTimeSheet> {
  late int _hour = widget.hour;
  late int _minute = widget.minute;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
          const SizedBox(height: 6),
          Text(
            formatTimeHm(_hour, _minute),
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _dropdown<int>(
                  label: tr('Hora', 'Hour', 'Hora'),
                  value: _hour,
                  values: List.generate(24, (i) => i),
                  onChanged: (v) => setState(() => _hour = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _dropdown<int>(
                  label: tr('Minuto', 'Minute', 'Minuto'),
                  value: _minute,
                  values: List.generate(60, (i) => i),
                  onChanged: (v) => setState(() => _minute = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, (_hour, _minute)),
              child: Text(tr('Confirmar', 'Confirm', 'Confirmar')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdown<V>({
    required String label,
    required V value,
    required List<V> values,
    required ValueChanged<V> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, color: L.soft, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: L.surfaceHigh, borderRadius: BorderRadius.circular(12)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<V>(
              value: value,
              isExpanded: true,
              menuMaxHeight: 300,
              dropdownColor: L.surfaceHigh,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 19, color: L.soft),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: L.ink,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              items: values
                  .map((v) => DropdownMenuItem<V>(
                        value: v,
                        child: Text(v.toString().padLeft(2, '0')),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}

Future<double?> showLiftNumberInput(
  BuildContext context, {
  required String title,
  String? subtitle,
  String initial = '',
  String? hint,
  String? suffix,
  bool allowDecimal = true,
  double? min,
  double? max,
}) {
  return showModalBottomSheet<double>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _LiftNumberSheet(
      title: title,
      subtitle: subtitle,
      initial: initial,
      hint: hint,
      suffix: suffix,
      allowDecimal: allowDecimal,
      min: min,
      max: max,
    ),
  );
}

class _LiftNumberSheet extends StatefulWidget {
  const _LiftNumberSheet({
    required this.title,
    this.subtitle,
    required this.initial,
    this.hint,
    this.suffix,
    required this.allowDecimal,
    this.min,
    this.max,
  });

  final String title;
  final String? subtitle;
  final String initial;
  final String? hint;
  final String? suffix;
  final bool allowDecimal;
  final double? min;
  final double? max;

  @override
  State<_LiftNumberSheet> createState() => _LiftNumberSheetState();
}

class _LiftNumberSheetState extends State<_LiftNumberSheet> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final raw = _controller.text.trim().replaceAll(',', '.');
    final value = double.tryParse(raw);
    if (raw.isEmpty || value == null) {
      setState(() => _error = tr('Informe um número válido.', 'Enter a valid number.', 'Ingresa un número válido.'));
      return;
    }
    if ((widget.min != null && value < widget.min!) || (widget.max != null && value > widget.max!)) {
      setState(() => _error = tr(
            'Valor fora do intervalo permitido.',
            'Value out of the allowed range.',
            'Valor fuera del rango permitido.',
          ));
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final insets = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3),
            ),
            if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                widget.subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, color: L.soft),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.numberWithOptions(decimal: widget.allowDecimal),
              inputFormatters: [
                widget.allowDecimal
                    ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                    : FilteringTextInputFormatter.digitsOnly,
              ],
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              onSubmitted: (_) => _save(),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: const TextStyle(color: L.faint),
                suffixText: widget.suffix,
                errorText: _error,
                filled: true,
                fillColor: L.surfaceHigh,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: L.blue, width: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              child: Text(tr('Salvar', 'Save', 'Guardar')),
            ),
          ],
        ),
      ),
    );
  }
}
