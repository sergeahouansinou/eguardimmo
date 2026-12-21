import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../viewmodels/document_slot.dart';
import 'detail_widgets.dart';

/// Pièce PDF d'un devis ou d'une facture : le nom du fichier choisi, ou le
/// bouton pour en choisir un ; le refus (taille, type) s'affiche dessous.
class const DocumentField({
  super.key,
  required final DocumentSlot slot,
  required final String label,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: slot,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          if (slot.label case final name?)
            Row(
              children: [
                const Icon(
                  Icons.picture_as_pdf_outlined,
                  size: AppSpacing.icon,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(name, style: theme.textTheme.bodyMedium)),
              ],
            )
          else
            const MutedText('Aucun PDF choisi (10 Mo au plus).'),
          AppButton(
            label: slot.hasDocument ? 'Changer le PDF' : 'Choisir un PDF',
            style: AppButtonStyle.outline,
            onPressed: slot.pick,
          ),
          if (slot.error ?? error case final message?)
            Text(message, style: TextStyle(color: theme.colorScheme.error)),
        ],
      ),
    );
  }
}
