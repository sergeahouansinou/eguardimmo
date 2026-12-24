import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/termination_preview.dart';
import '../viewmodels/mandants_viewmodels.dart';

/// Ce que la fin du mandat entraîne, calculé par le serveur ; rien n'est
/// envoyé tant que l'utilisateur n'a pas confirmé.
Future<bool> showTerminationPreview(
  BuildContext context, {
  required TerminationPreviewViewModel viewModel,
}) async {
  final confirmed = await showKitSheet<bool>(
    context,
    builder: (sheetContext) => ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final preview = viewModel.state.dataOrNull;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KitSheetTitle('Clôture du mandat'),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: preview != null
                    ? _Content(preview: preview)
                    : switch (viewModel.state) {
                        Failed<TerminationPreview>(:final message) => Column(
                          spacing: 8,
                          children: [
                            Text(message, style: KitText.error),
                            KitTextButton(
                              label: 'Réessayer',
                              onPressed: viewModel.load,
                            ),
                          ],
                        ),
                        _ => const SizedBox(
                          height: 160,
                          child: Skeleton(
                            kind: SkeletonKind.compact,
                            bare: true,
                          ),
                        ),
                      },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Center(
                      child: KitTextButton(
                        label: 'Retour',
                        onPressed: () => Navigator.of(sheetContext).pop(false),
                      ),
                    ),
                  ),
                  Expanded(
                    child: KitButton(
                      label: 'Confirmer la fin',
                      danger: true,
                      expanded: true,
                      onPressed: preview == null
                          ? null
                          : () => Navigator.of(sheetContext).pop(true),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
  return confirmed ?? false;
}

class const _Content({required final TerminationPreview preview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final early = preview.effectiveOn.isBefore(preview.earliestEffectiveOn);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (early)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KitNote(
              text:
                  'Le préavis de ${preview.noticeMonths} mois permet une fin au plus tôt le ${MandateText.day(preview.earliestEffectiveOn)}.',
              color: KitColors.night,
            ),
          ),
        KitFacts(
          rows: [
            ('Préavis donné le', MandateText.day(preview.noticeGivenOn)),
            ('Fin effective le', MandateText.day(preview.effectiveOn)),
            ('Honoraires dus jusqu’au', MandateText.day(preview.effectiveOn)),
            if (preview.finalPayoutOn case final payout?)
              ('Dernier reversement', MandateText.day(payout)),
            if (preview.payable case final payable?)
              ('Montant à reverser', payable.text),
            ('Reversements en attente', '${preview.pendingPayouts}'),
            ('Impayés des locataires', preview.overdue.text),
            ('Dépôts de garantie détenus', preview.depositsHeld.text),
            for (final lease in preview.leases)
              (
                '${lease.reference} · ${lease.tenants.join(', ')}',
                lease.overdue.isZero
                    ? 'À jour'
                    : 'Impayé ${lease.overdue.text}',
              ),
          ],
        ),
      ],
    );
  }
}
