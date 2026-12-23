import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/ownership_transfer.dart';

/// Pied de l'écran : accepter ou refuser tant que le transfert attend le
/// compte ; ouvrir l'agence une fois reprise. Rien dans les autres cas.
PlancheDock? transferDock(
  OwnershipTransfer transfer, {
  required VoidCallback onAccept,
  required VoidCallback onRefuse,
  required VoidCallback onOpen,
}) {
  if (transfer.canRespond) {
    return PlancheDock(
      primary: PlancheButton(
        label: 'Accepter',
        icon: PlancheIcons.checkmark,
        onPressed: onAccept,
      ),
      trailing: [
        PlancheGhostButton(
          label: 'Refuser',
          tone: PlancheGhostTone.danger,
          onPressed: onRefuse,
        ),
      ],
    );
  }
  if (transfer.status == TransferStatus.accepted &&
      transfer.viewer == TransferViewer.recipient) {
    return PlancheDock(
      primary: PlancheButton(label: 'Ouvrir l’agence', onPressed: onOpen),
    );
  }
  return null;
}
