import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_sheet.dart';
import '../models/payment_query.dart';
import '../models/rent_enums.dart';
import 'reg/reg_controls.dart';
import 'reg/reg_fields.dart';
import 'reg/reg_parts.dart';
import 'reg/reg_style.dart';

Future<PaymentFilters?> showPaymentFilters(
  BuildContext context,
  PaymentFilters current, {
  bool withTenant = true,
}) => showAppSheet<PaymentFilters>(
  context,
  builder: (_) => _PaymentFilterSheet(initial: current, withTenant: withTenant),
);

class const _PaymentFilterSheet({
  required final PaymentFilters initial,
  required final bool withTenant,
}) extends StatefulWidget {
  @override
  State<_PaymentFilterSheet> createState() => _PaymentFilterSheetState();
}

class _PaymentFilterSheetState() extends State<_PaymentFilterSheet> {
  late PaymentFilters _filters = widget.initial;
  late final _tenant = TextEditingController(text: widget.initial.tenant);

  @override
  void dispose() {
    _tenant.dispose();
    super.dispose();
  }

  void _set(PaymentFilters next) => setState(() => _filters = next);

  @override
  Widget build(BuildContext context) {
    final invalid = _filters.invalidRange;
    final methods = widget.withTenant
        ? PaymentMethod.values
        : [PaymentMethod.transfer, PaymentMethod.cheque, PaymentMethod.cash];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Filtrer les paiements',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        RegFieldGroup(
          children: [
            RegStackedField(
              label: 'Statut',
              child: RegSegment(
                labels: [for (final s in PaymentStatusFilter.values) s.label],
                selected: _filters.status.index,
                onChanged: (i) => _set(
                  _filters.copyWith(status: PaymentStatusFilter.values[i]),
                ),
              ),
            ),
            RegStackedField(
              label: 'Moyen de paiement',
              child: RegChips(
                children: [
                  RegChip(
                    label: 'Tous',
                    selected: _filters.method == null,
                    onPressed: () => _set(_filters.copyWith(clearMethod: true)),
                  ),
                  for (final method in methods)
                    RegChip(
                      label: method.label,
                      selected: _filters.method == method,
                      onPressed: () => _set(_filters.copyWith(method: method)),
                    ),
                ],
              ),
            ),
            if (widget.withTenant)
              RegStackedField(
                label: 'Locataire',
                child: RegBoxedInput(
                  controller: _tenant,
                  hint: 'Nom ou prénom…',
                  semanticLabel: 'Locataire',
                  maxLines: 1,
                  onChanged: (value) => _set(_filters.copyWith(tenant: value)),
                ),
              ),
            if (widget.withTenant)
              RegStackedField(
                label: 'Reçu',
                error: invalid
                    ? 'La date de début doit être antérieure à la date de fin.'
                    : null,
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: _PaymentDate(
                        label: 'Reçu du',
                        value: _filters.from,
                        invalid: invalid,
                        onChanged: (d) => _set(_filters.copyWith(from: d)),
                        onClear: () => _set(_filters.copyWith(clearFrom: true)),
                      ),
                    ),
                    Expanded(
                      child: _PaymentDate(
                        label: 'au',
                        value: _filters.to,
                        invalid: invalid,
                        onChanged: (d) => _set(_filters.copyWith(to: d)),
                        onClear: () => _set(_filters.copyWith(clearTo: true)),
                      ),
                    ),
                  ],
                ),
              ),
            if (widget.withTenant)
              RegStackedField(
                label: 'Trier par',
                child: RegSegment(
                  labels: [for (final s in PaymentSort.values) s.label],
                  selected: _filters.sort.index,
                  onChanged: (i) =>
                      _set(_filters.copyWith(sort: PaymentSort.values[i])),
                ),
              ),
          ],
        ),
        if (widget.withTenant)
          RegButton(
            label: _filters.descending
                ? 'Ordre décroissant'
                : 'Ordre croissant',
            icon: _filters.descending ? RentIcons.sortDesc : RentIcons.sortAsc,
            onPressed: () =>
                _set(_filters.copyWith(descending: !_filters.descending)),
          ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: RegButton(
                label: 'Réinitialiser',
                onPressed: () {
                  _tenant.clear();
                  _set(PaymentFilters.defaults);
                },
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

class const _PaymentDate({
  required final String label,
  required final DateTime? value,
  required final bool invalid,
  required final ValueChanged<DateTime> onChanged,
  required final VoidCallback onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FieldLabel(text: label),
      Row(
        children: [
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
    ],
  );
}
