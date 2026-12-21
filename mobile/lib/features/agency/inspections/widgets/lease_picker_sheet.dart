import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../models/portfolio.dart';

/// Sélecteur de bail à recherche (bien, locataire, référence). L'affichage
/// est borné : au-delà, la recherche doit être affinée.
class const LeasePickerSheet({
  super.key,
  required final List<AgencyLease> leases,
}) extends StatefulWidget {
  static const maxShown = 30;

  static String label(AgencyLease lease) => [
    lease.reference,
    if (lease.tenantNames.isNotEmpty) lease.tenantNames.join(', '),
  ].join(' · ');

  @override
  State<LeasePickerSheet> createState() => _LeasePickerSheetState();
}

class _LeasePickerSheetState() extends State<LeasePickerSheet> {
  String _query = '';

  List<AgencyLease> get _matches {
    final terms = ListDisplaySpec.fold(_query.trim())
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList();
    return [
      for (final lease in widget.leases)
        if (terms.every(
          ListDisplaySpec.fold(
            [lease.reference, lease.unitLabel, ...lease.tenantNames].join(' '),
          ).contains,
        ))
          lease,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final matches = _matches;
    final shown = matches.take(LeasePickerSheet.maxShown).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Choisir un bail', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          autofocus: true,
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            hintText: 'Bien, locataire, référence du bail',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              'Aucun bail ne correspond à cette recherche.',
              style: theme.textTheme.bodyMedium,
            ),
          )
        else
          for (final lease in shown)
            CompactRow(
              title: LeasePickerSheet.label(lease),
              subtitle:
                  '${lease.unitLabel ?? 'Lot non précisé'} · ${lease.phase.label}',
              onTap: () => Navigator.of(context).pop(lease),
            ),
        if (matches.length > shown.length)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              '${matches.length - shown.length} autres baux : affinez la recherche.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}
