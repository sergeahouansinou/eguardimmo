import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_row.dart';
import '../models/recovery_case.dart';
import 'recovery_controls.dart';
import 'recovery_icons.dart';
import 'recovery_style.dart';

/// Dossier de pièces d'un dossier : numéro, total, pièces, envois, avec
/// téléchargement et transmission.
class const CaseBundleBlock({
  super.key,
  required final Bundle bundle,
  required final bool canSend,
  required final VoidCallback onDownload,
  required final VoidCallback onTransmit,
  required final ValueChanged<Transmission> onRevoke,
  required final ValueChanged<Transmission> onResend,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final sent = bundle.transmissions.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            ExcludeSemantics(
              child: Icon(RecoveryIcons.document, size: 20, color: p.primary),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${bundle.number} · ${bundle.totalDue.text}',
                    style: RecoveryText.strongSmall(context),
                  ),
                  Text(
                    [
                      'Généré le ${recoveryDay(bundle.generatedOn)}',
                      plural(bundle.pieces.length, 'pièce', 'pièces'),
                      sent == 0
                          ? 'non transmis'
                          : 'transmis ${plural(sent, 'fois', 'fois')}',
                    ].join(' · '),
                    style: RecoveryText.faint(context),
                  ),
                ],
              ),
            ),
          ],
        ),
        ActionRow(
          alignment: WrapAlignment.start,
          children: [
            PillAction(
              label: 'Télécharger',
              icon: RecoveryIcons.download,
              onPressed: onDownload,
            ),
            if (canSend)
              PillAction(
                label: 'Transmettre',
                icon: RecoveryIcons.send,
                onPressed: onTransmit,
              ),
          ],
        ),
        for (final transmission in bundle.transmissions)
          _TransmissionLine(
            transmission: transmission,
            canManage: canSend,
            onRevoke: () => onRevoke(transmission),
            onResend: () => onResend(transmission),
          ),
      ],
    );
  }
}

class const _TransmissionLine({
  required final Transmission transmission,
  required final bool canManage,
  required final VoidCallback onRevoke,
  required final VoidCallback onResend,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = transmission;
    final active = t.state == TransmissionState.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.recipientEmail,
          style: RecoveryText.strongSmall(context)
              .copyWith(fontWeight: FontWeight.w500),
        ),
        Text(
          '${t.state.label} · expire le ${Formatters.dateLong(t.expiresAt)} · '
          '${plural(t.downloadCount, 'téléchargement', 'téléchargements')}',
          style: RecoveryText.faint(context),
        ),
        if (canManage && active)
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              TextAction(label: 'Renvoyer le lien', onPressed: onResend),
              TextAction(label: 'Révoquer', onPressed: onRevoke),
            ],
          ),
      ],
    );
  }
}
