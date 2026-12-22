import 'package:flutter/material.dart';

import '../../sebook/widgets/home/home_sheet.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../viewmodels/report_filters.dart';
import '../viewmodels/report_list_viewmodel.dart';

Future<void> showReportFilters(
  BuildContext context,
  ReportsViewModel viewModel,
) => showHomeSheet<void>(
  context,
  builder: (_) => _ReportFilterSheet(viewModel: viewModel),
);

class const _ReportFilterSheet({required final ReportsViewModel viewModel})
    extends StatefulWidget {
  @override
  State<_ReportFilterSheet> createState() => _ReportFilterSheetState();
}

class _ReportFilterSheetState() extends State<_ReportFilterSheet> {
  late ReportReadFilter _read = widget.viewModel.read;
  late ReportWorksFilter _works = widget.viewModel.works;

  void _reset() {
    setState(() {
      _read = ReportReadFilter.all;
      _works = ReportWorksFilter.all;
    });
    widget.viewModel.resetFilters();
  }

  void _apply() {
    widget.viewModel
      ..setRead(_read)
      ..setWorks(_works);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Semantics(
            header: true,
            child: const Text(
              'Filtrer les relevés',
              style: TextStyle(
                fontSize: 17,
                height: 24 / 17,
                fontWeight: FontWeight.w600,
                color: HomeColors.text,
              ),
            ),
          ),
          _Field(
            label: 'Lecture',
            child: SpSegments<ReportReadFilter>(
              label: 'Lecture',
              selected: _read,
              onSelected: (value) => setState(() => _read = value),
              options: [
                for (final option in ReportReadFilter.values)
                  (option, option.label),
              ],
            ),
          ),
          _Field(
            label: 'Travaux imputés',
            child: SpSegments<ReportWorksFilter>(
              label: 'Travaux imputés',
              selected: _works,
              onSelected: (value) => setState(() => _works = value),
              options: [
                for (final option in ReportWorksFilter.values)
                  (option, option.label),
              ],
            ),
          ),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: SpButton(
                  label: 'Réinitialiser',
                  outline: true,
                  onPressed: _reset,
                ),
              ),
              Expanded(
                child: SpButton(label: 'Appliquer', onPressed: _apply),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class const _Field({required final String label, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w600,
          color: HomeColors.text2,
        ),
      ),
      child,
    ],
  );
}
