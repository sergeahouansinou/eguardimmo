import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/date_wheel.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../models/report_commands.dart';
import '../models/report_enums.dart';
import 'report_option_switches.dart';

class const ReportContentSheet({
  super.key,
  required final Set<ReportSection> sections,
  required final ReportOptions options,
  required final bool notify,
}) extends StatefulWidget {
  @override
  State<ReportContentSheet> createState() => _ReportContentSheetState();
}

class _ReportContentSheetState() extends State<ReportContentSheet> {
  late final Set<ReportSection> _sections = {...widget.sections};
  late ReportOptions _options = widget.options;
  late bool _notify = widget.notify;

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Contenu du compte rendu',
    submitLabel: 'Enregistrer',
    error: _sections.isEmpty ? 'Gardez au moins une section.' : null,
    onSubmit: () {
      if (_sections.isEmpty) return;
      Navigator.of(context).pop(
        UpdateReportCommand(
          sections: [
            for (final section in ReportSection.values)
              if (_sections.contains(section)) section,
          ],
          options: _options,
          notify: _notify,
        ),
      );
    },
    children: [
      Text('Sections', style: Theme.of(context).textTheme.labelLarge),
      ChoiceWrap(
        children: [
          for (final section in ReportSection.values)
            AppChoiceChip(
              label: section.label,
              selected: _sections.contains(section),
              onSelected: () => setState(() {
                if (!_sections.remove(section)) _sections.add(section);
              }),
            ),
        ],
      ),
      ReportOptionSwitches(
        options: _options,
        notify: _notify,
        onOptions: (value) => setState(() => _options = value),
        onNotify: (value) => setState(() => _notify = value),
      ),
    ],
  );
}

class const ScheduleSheet({super.key, required final DateTime now})
    extends StatefulWidget {
  @override
  State<ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState() extends State<ScheduleSheet> {
  DateTime? _day;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);

  DateTime? get _moment => _day == null
      ? null
      : DateTime(_day!.year, _day!.month, _day!.day, _time.hour, _time.minute);

  String? get _error {
    final moment = _moment;
    if (moment == null) return null;
    return moment.isAfter(widget.now)
        ? null
        : 'Choisissez un moment dans le futur.';
  }

  Future<void> _pickDay() async {
    final today = DateTime(widget.now.year, widget.now.month, widget.now.day);
    final picked = await showWheelDate(
      context: context,
      initialDate: _day ?? today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: DateTime(today.year + 2),
    );
    if (picked != null) setState(() => _day = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showWheelTime(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Programmer la publication',
    error: _error,
    onSubmit: () {
      final moment = _moment;
      if (moment == null) return;
      if (_error != null) return;
      Navigator.of(context).pop(moment);
    },
    children: [
      AppButton(
        label: _day == null
            ? 'Choisir le jour'
            : 'Jour : ${Formatters.dateLong(_day!)}',
        style: AppButtonStyle.outline,
        expanded: true,
        onPressed: _pickDay,
      ),
      AppButton(
        label: 'Heure : ${_time.format(context)}',
        style: AppButtonStyle.outline,
        expanded: true,
        onPressed: _pickTime,
      ),
    ],
  );
}

class const RectifySheet({super.key}) extends StatefulWidget {
  static const minLength = 10;
  static const maxLength = 500;

  @override
  State<RectifySheet> createState() => _RectifySheetState();
}

class _RectifySheetState() extends State<RectifySheet> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Rectifier ce compte rendu',
    error: _error,
    onSubmit: () {
      final reason = _reason.text.trim();
      if (reason.length < RectifySheet.minLength) {
        setState(
          () => _error =
              'Le motif doit faire au moins ${RectifySheet.minLength} caractères.',
        );
        return;
      }
      Navigator.of(context).pop(reason);
    },
    children: [
      AppTextField(
        label: 'Motif de la rectification',
        placeholder: 'Ce qui change et pourquoi',
        controller: _reason,
        maxLines: 4,
        maxLength: RectifySheet.maxLength,
      ),
    ],
  );
}
