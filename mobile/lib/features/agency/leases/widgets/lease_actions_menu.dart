import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/lease_action_args.dart';
import '../models/lease_detail.dart';

class const LeaseMenuEntry({
  required final String title,
  final LeaseActionKind? kind,
}) {}

List<LeaseMenuEntry> leaseMenuEntries(Lease lease) => [
  if (lease.canEditLight) const LeaseMenuEntry(title: 'Modifier le bail'),
  if (lease.canSign)
    const LeaseMenuEntry(title: 'Signer le bail', kind: LeaseActionKind.sign),
  if (lease.canOperate) ...[
    const LeaseMenuEntry(
      title: 'Réviser le loyer',
      kind: LeaseActionKind.revision,
    ),
    const LeaseMenuEntry(title: 'Avenant', kind: LeaseActionKind.amendment),
    const LeaseMenuEntry(
      title: 'Enregistrer un préavis',
      kind: LeaseActionKind.notice,
    ),
    const LeaseMenuEntry(
      title: 'Résilier le bail',
      kind: LeaseActionKind.terminate,
    ),
  ],
  if (lease.canRenew)
    const LeaseMenuEntry(
      title: 'Renouveler le bail',
      kind: LeaseActionKind.renew,
    ),
  if (lease.canDuplicate)
    const LeaseMenuEntry(
      title: 'Dupliquer le bail',
      kind: LeaseActionKind.duplicate,
    ),
  if (lease.canCancel)
    const LeaseMenuEntry(
      title: 'Annuler le brouillon',
      kind: LeaseActionKind.cancel,
    ),
  if (lease.canArchive)
    const LeaseMenuEntry(
      title: 'Archiver le bail',
      kind: LeaseActionKind.archive,
    ),
  if (lease.canRestore)
    const LeaseMenuEntry(
      title: 'Restaurer le bail',
      kind: LeaseActionKind.restore,
    ),
];

Future<LeaseMenuEntry?> showLeaseActionsMenu(
  BuildContext context,
  List<LeaseMenuEntry> entries,
) => showAppSheet<LeaseMenuEntry>(
  context,
  builder: (sheetContext) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(
          'Actions sur le bail',
          style: Theme.of(sheetContext).textTheme.titleLarge,
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      RuledGroup(
        children: [
          for (final entry in entries)
            CompactRow(
              title: entry.title,
              onTap: () => Navigator.of(sheetContext).pop(entry),
            ),
        ],
      ),
    ],
  ),
);
