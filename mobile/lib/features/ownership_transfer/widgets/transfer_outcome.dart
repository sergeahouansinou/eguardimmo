import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/ownership_transfer.dart';

/// Résultat `.res` d'un transfert déjà traité, vu par le destinataire ou par
/// l'ancien titulaire.
class const TransferOutcome({
  super.key,
  required final OwnershipTransfer transfer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final recipient = transfer.viewer == TransferViewer.recipient;
    final (text, positive) = switch (transfer.status) {
      TransferStatus.accepted when recipient => (
        'L’agence vous appartient désormais. ${transfer.from.name} a été notifié.',
        true,
      ),
      TransferStatus.accepted => (
        '${transfer.to.name} est désormais propriétaire de l’agence.',
        true,
      ),
      TransferStatus.refused when recipient => (
        'Transfert refusé. Le propriétaire actuel a été notifié.',
        false,
      ),
      TransferStatus.refused => (
        '${transfer.to.name} a refusé le transfert.',
        false,
      ),
      TransferStatus.expired => (
        'Ce transfert a expiré sans réponse. Le propriétaire actuel reste titulaire.',
        false,
      ),
      TransferStatus.cancelled => (
        'Ce transfert a été annulé par le propriétaire.',
        false,
      ),
      TransferStatus.pending => ('', true),
    };
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: positive ? PlancheColors.white : PlancheColors.errorTint,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: positive
                ? const Color(0x00000000)
                : PlancheColors.errorBorder,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            ExcludeSemantics(
              child: Icon(
                positive
                    ? PlancheIcons.checkmarkCircleFill
                    : PlancheIcons.xmarkCircleFill,
                size: 18,
                color: positive ? PlancheColors.okDark : PlancheColors.error,
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: PlancheText.t2.copyWith(
                  fontSize: 13,
                  height: 18 / 13,
                  color: PlancheColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
