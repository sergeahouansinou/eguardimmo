import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/key_value_row.dart';
import '../models/privacy_request.dart';

class const PrivacyRequestSheet({
  super.key,
  required final PrivacyRequest request,
}) extends StatelessWidget {
  static const refusalReasons = {
    'manifestly_unfounded': 'Demande manifestement infondée',
    'excessive': 'Demande excessive',
    'identity_unverified': 'Identité non vérifiée',
    'legal_obligation': 'Obligation légale de conservation',
  };

  @override
  Widget build(BuildContext context) {
    final export = request.export;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            request.label,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        KeyValueRow(label: 'Statut', value: request.status.label),
        KeyValueRow(
          label: 'Reçue le',
          value: Formatters.dateLong(request.receivedAt),
        ),
        KeyValueRow(
          label: 'Réponse avant le',
          value: Formatters.dateLong(request.deadline),
        ),
        if (request.completedAt case final at?)
          KeyValueRow(label: 'Traitée le', value: Formatters.dateLong(at)),
        if (request.refusalReason case final reason?)
          KeyValueRow(
            label: 'Motif du refus',
            value: refusalReasons[reason] ?? reason,
          ),
        if (export?.expiresAt case final at? when request.exportAvailable)
          KeyValueRow(
            label: 'Export disponible jusqu’au',
            value: Formatters.dateLong(at),
          ),
        if (request.exportAvailable) ...[
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Télécharger mes données',
            expanded: true,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ],
    );
  }
}
