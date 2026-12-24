import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/lease_signature.dart';

/// Écran de fin d'une signature : « Bail signé », « Signature refusée », ou
/// la raison pour laquelle le document n'est plus à signer.
class const SignatureOutcome({
  super.key,
  required final LeaseSignature signature,
  required final VoidCallback onViewCopy,
  required final VoidCallback onClose,
}) extends StatelessWidget {
  static String signedText(LeaseSignature signature) {
    final at = signature.signedAt;
    final day = at == null ? '' : ' le ${Formatters.dateLong(at.toLocal())}';
    return 'Signé$day par ${signature.signerName}. Vous pouvez relire votre exemplaire à tout moment.';
  }

  static String refusedText(LeaseSignature signature) {
    final reason = signature.refusalReason?.label.toLowerCase();
    final base = '${signature.facts.landlordName} a été informée.';
    return reason == null ? base : '$base Motif : $reason.';
  }

  static String expiredText(LeaseSignature signature) =>
      'Ce document n’est plus à signer : le délai est dépassé depuis le ${Formatters.dateLong(signature.expiresAt.toLocal())}. Demandez à ${signature.facts.landlordName} de vous le renvoyer.';

  @override
  Widget build(BuildContext context) {
    final (title, message, icon, tone, action) = switch (signature.status) {
      SignatureStatus.signed => (
        'Bail signé',
        signedText(signature),
        PlancheIcons.checkmarkCircleFill,
        PlancheTone.info,
        PlancheButton(label: 'Voir mon exemplaire', onPressed: onViewCopy),
      ),
      SignatureStatus.refused => (
        'Signature refusée',
        refusedText(signature),
        PlancheIcons.xmarkCircleFill,
        PlancheTone.danger,
        PlancheGhostButton(label: 'Fermer', onPressed: onClose),
      ),
      SignatureStatus.expired => (
        'Document expiré',
        expiredText(signature),
        PlancheIcons.clock,
        PlancheTone.warning,
        PlancheGhostButton(label: 'Fermer', onPressed: onClose),
      ),
      SignatureStatus.cancelled => (
        'Signature annulée',
        '${signature.facts.landlordName} a annulé cette demande de signature. Elle vous en enverra une nouvelle si besoin.',
        PlancheIcons.xmarkCircle,
        PlancheTone.warning,
        PlancheGhostButton(label: 'Fermer', onPressed: onClose),
      ),
      SignatureStatus.superseded || SignatureStatus.pending => (
        'Bail modifié',
        'Le bail a été modifié depuis son envoi : ce document n’est plus valable. ${signature.facts.landlordName} doit vous envoyer la nouvelle version.',
        PlancheIcons.exclamationmarkCircle,
        PlancheTone.warning,
        PlancheGhostButton(label: 'Fermer', onPressed: onClose),
      ),
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            PlancheEmpty(
              title: title,
              message: message,
              icon: icon,
              tone: tone,
            ),
            action,
          ],
        ),
      ),
    );
  }
}
