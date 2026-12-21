import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_enums.dart';

/// Actions proposées selon le statut lu sur le serveur ; le serveur reste
/// l'autorité et refuse (409) toute transition qui ne convient plus.
class const MandateActionButtons({
  super.key,
  required final MandateDetail detail,
  required final bool busy,
  required final VoidCallback onActivate,
  required final VoidCallback onEdit,
  required final VoidCallback onSuspend,
  required final VoidCallback onResume,
  required final VoidCallback onRenew,
  required final VoidCallback onTerminate,
  required final VoidCallback onArchive,
  required final VoidCallback onRestore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mandate = detail.summary;
    final danger = context.palette.onDangerSoft;
    Widget primary(String label, VoidCallback onPressed) => AppButton(
      label: label,
      expanded: true,
      loading: busy,
      onPressed: busy ? null : onPressed,
    );
    Widget link(String label, VoidCallback onPressed, {bool risky = false}) =>
        TextButton(
          style: risky ? TextButton.styleFrom(foregroundColor: danger) : null,
          onPressed: busy ? null : onPressed,
          child: Text(label),
        );
    final (main, others) = mandate.isArchived
        ? (primary('Restaurer le mandat', onRestore), <Widget>[])
        : switch (mandate.status) {
            MandateStatus.draft => (
              primary('Activer le mandat', onActivate),
              [
                link('Modifier le brouillon', onEdit),
                link('Archiver le brouillon', onArchive),
              ],
            ),
            MandateStatus.active => (
              null,
              [
                link('Renouveler', onRenew),
                link('Modifier la note et le renouvellement', onEdit),
                link('Suspendre', onSuspend),
                link('Mettre fin au mandat', onTerminate, risky: true),
              ],
            ),
            MandateStatus.suspended => (
              primary('Reprendre le mandat', onResume),
              [
                link('Renouveler', onRenew),
                link('Mettre fin au mandat', onTerminate, risky: true),
              ],
            ),
            MandateStatus.terminated || MandateStatus.expired => (
              null,
              [link('Archiver le mandat', onArchive)],
            ),
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        ?main,
        if (others.isNotEmpty) ActionRow(children: others),
      ],
    );
  }
}
