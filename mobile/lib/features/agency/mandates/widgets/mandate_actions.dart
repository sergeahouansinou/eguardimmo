import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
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
    AppButton button(
      String label,
      VoidCallback onPressed, {
      AppButtonStyle style = AppButtonStyle.outline,
    }) => AppButton(
      label: label,
      style: style,
      expanded: true,
      loading: busy,
      onPressed: busy ? null : onPressed,
    );
    final buttons = <Widget>[
      if (mandate.isArchived)
        button('Restaurer le mandat', onRestore, style: AppButtonStyle.primary)
      else
        ...switch (mandate.status) {
          MandateStatus.draft => [
            button(
              'Activer le mandat',
              onActivate,
              style: AppButtonStyle.primary,
            ),
            button('Modifier le brouillon', onEdit),
            button('Archiver le brouillon', onArchive),
          ],
          MandateStatus.active => [
            button('Renouveler', onRenew),
            button('Modifier la note et le renouvellement', onEdit),
            button('Suspendre', onSuspend),
            button(
              'Mettre fin au mandat',
              onTerminate,
              style: AppButtonStyle.dangerOutline,
            ),
          ],
          MandateStatus.suspended => [
            button(
              'Reprendre le mandat',
              onResume,
              style: AppButtonStyle.primary,
            ),
            button('Renouveler', onRenew),
            button(
              'Mettre fin au mandat',
              onTerminate,
              style: AppButtonStyle.dangerOutline,
            ),
          ],
          MandateStatus.terminated ||
          MandateStatus.expired => [button('Archiver le mandat', onArchive)],
        },
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: buttons,
    );
  }
}
