import 'package:flutter/material.dart';

import '../../../core/state/load_state.dart';
import '../../../core/widgets/app_button.dart';
import '../models/agency_access.dart';
import '../models/unpaid_item.dart';

/// Pied d'une carte d'impayé : selon le rôle, ouvrir un dossier de
/// recouvrement, ou relancer et ouvrir le dossier déjà rattaché.
class const ReminderFooter({
  super.key,
  required final UnpaidItem item,
  required final LoadState<AgencyAccess> access,
  required final bool busy,
  required final VoidCallback onRemind,
  required final VoidCallback onOpenCase,
  final VoidCallback? onViewCase,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    final rights = access.dataOrNull;
    if (rights == null) {
      return switch (access) {
        Failed<AgencyAccess>() => Text(
          'Droits indisponibles : tirez pour actualiser.',
          style: style,
        ),
        _ => const SizedBox.shrink(),
      };
    }
    if (!rights.recoveryWrite) {
      return Text(
        'Lecture seule : votre rôle ne permet pas de relancer.',
        style: style,
      );
    }
    if (item.caseId == null) {
      return item.partyId == null
          ? Text(
              'Locataire non renseigné : le dossier ne peut pas être ouvert.',
              style: style,
            )
          : AppButton(
              label: 'Ouvrir un dossier de recouvrement',
              expanded: true,
              onPressed: onOpenCase,
            );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          label: 'Relancer',
          style: AppButtonStyle.outline,
          expanded: true,
          loading: busy,
          onPressed: onRemind,
        ),
        if (onViewCase != null)
          AppButton(
            label: 'Voir le dossier ${item.caseNumber ?? ''}'.trim(),
            style: AppButtonStyle.ghost,
            expanded: true,
            onPressed: onViewCase,
          ),
      ],
    );
  }
}
