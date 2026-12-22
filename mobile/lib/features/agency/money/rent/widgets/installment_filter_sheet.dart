import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../models/installment_query.dart';
import 'reg/reg_controls.dart';
import 'reg/reg_fields.dart';
import 'reg/reg_parts.dart';
import 'reg/reg_style.dart';

Future<InstallmentFilters?> showInstallmentFilters(
  BuildContext context,
  InstallmentFilters current,
) => showAppSheet<InstallmentFilters>(
  context,
  builder: (_) => _InstallmentFilterSheet(initial: current),
);

class const _InstallmentFilterSheet({required final InstallmentFilters initial})
    extends StatefulWidget {
  @override
  State<_InstallmentFilterSheet> createState() =>
      _InstallmentFilterSheetState();
}

class _InstallmentFilterSheetState() extends State<_InstallmentFilterSheet> {
  late InstallmentFilters _filters = widget.initial;

  @override
  Widget build(BuildContext context) {
    final invalid = _filters.invalidRange;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Filtrer les quittances',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        RegFieldGroup(
          children: [
            RegStackedField(
              label: 'Type d’échéance',
              child: RegSegment(
                labels: [for (final k in InstallmentKind.values) k.label],
                selected: _filters.kind.index,
                onChanged: (i) => setState(
                  () => _filters = _filters.copyWith(
                    kind: InstallmentKind.values[i],
                  ),
                ),
              ),
            ),
            RegStackedField(
              label: 'Échéance',
              error: invalid
                  ? 'La date de début doit être antérieure à la date de fin.'
                  : null,
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: _DateBox(
                      label: 'Échéance du',
                      value: _filters.from,
                      invalid: invalid,
                      onChanged: (d) =>
                          setState(() => _filters = _filters.copyWith(from: d)),
                      onClear: () => setState(
                        () => _filters = _filters.copyWith(clearFrom: true),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _DateBox(
                      label: 'au',
                      value: _filters.to,
                      invalid: invalid,
                      onChanged: (d) =>
                          setState(() => _filters = _filters.copyWith(to: d)),
                      onClear: () => setState(
                        () => _filters = _filters.copyWith(clearTo: true),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            RegStackedField(
              label: 'Trier par',
              child: RegSegment(
                labels: [for (final s in InstallmentSort.values) s.label],
                selected: _filters.sort.index,
                onChanged: (i) => setState(
                  () => _filters = _filters.copyWith(
                    sort: InstallmentSort.values[i],
                  ),
                ),
              ),
            ),
          ],
        ),
        RegButton(
          label: _filters.descending ? 'Ordre décroissant' : 'Ordre croissant',
          icon: _filters.descending ? RentIcons.sortDesc : RentIcons.sortAsc,
          onPressed: () => setState(
            () =>
                _filters = _filters.copyWith(descending: !_filters.descending),
          ),
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: RegButton(
                label: 'Réinitialiser',
                onPressed: () =>
                    setState(() => _filters = InstallmentFilters.defaults),
              ),
            ),
            Expanded(
              child: RegButton(
                label: 'Appliquer',
                kind: RegButtonKind.primary,
                onPressed: invalid
                    ? null
                    : () => Navigator.of(context).pop(_filters),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class const _DateBox({
  required final String label,
  required final DateTime? value,
  required final bool invalid,
  required final ValueChanged<DateTime> onChanged,
  required final VoidCallback onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(text: label),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: invalid ? p.onDangerSoft : p.border),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const SizedBox(width: 10),
              Expanded(
                child: RegDateInput(
                  value: value,
                  semanticLabel: label,
                  invalid: invalid,
                  placeholder: 'jj/mm/aaaa',
                  lastDate: DateTime(2100),
                  onChanged: onChanged,
                ),
              ),
              if (value != null)
                QuickIcon(
                  icon: RentIcons.close,
                  tooltip: 'Effacer $label',
                  size: 16,
                  onPressed: onClear,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
