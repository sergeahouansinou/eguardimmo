import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../models/privacy_request.dart';
import '../../utils/account_dates.dart';

/// Ligne `.rq` de « Mes demandes » : type, date de réception, statut, ce qui
/// reste à attendre ou à récupérer.
class const PrivacyRequestRow({
  super.key,
  required final PrivacyRequest request,
  required final bool busy,
  required final VoidCallback onDownload,
}) extends StatelessWidget {
  static const kindLabels = {
    'portability': 'Portabilité',
    'access': 'Accès',
    'erasure': 'Suppression',
    'restriction': 'Restriction',
    'objection': 'Opposition',
    'rectification': 'Rectification',
  };

  static const refusalReasons = {
    'manifestly_unfounded': 'demande manifestement infondée.',
    'excessive': 'demande excessive.',
    'identity_unverified': 'identité non vérifiée.',
    'legal_obligation':
        'obligation légale de conservation des quittances et factures.',
  };

  static const _statusLabels = {
    PrivacyStatus.received: 'Reçue',
    PrivacyStatus.inProgress: 'En cours',
    PrivacyStatus.completed: 'Terminée',
    PrivacyStatus.refused: 'Refusée',
  };

  static const _statusTones = {
    PrivacyStatus.received: PlancheTone.info,
    PrivacyStatus.inProgress: PlancheTone.warning,
    PrivacyStatus.completed: PlancheTone.ok,
    PrivacyStatus.refused: PlancheTone.danger,
  };

  String? get _detail {
    final expires = request.export?.expiresAt;
    switch (request.status) {
      case PrivacyStatus.completed:
        return request.exportAvailable && expires != null
            ? 'Archive disponible jusqu’au ${AccountDates.day(expires)}'
            : null;
      case PrivacyStatus.refused:
        final reason = request.refusalReason;
        if (reason == null) return 'Demande refusée.';
        return 'Refusée : ${refusalReasons[reason] ?? reason}';
      case PrivacyStatus.received || PrivacyStatus.inProgress:
        return 'Réponse avant le ${AccountDates.day(request.deadline)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kindLabels[request.rawKind] ?? request.rawKind,
                      style: PlancheText.t1,
                    ),
                    Text(
                      'Reçue le ${AccountDates.day(request.receivedAt)}',
                      style: PlancheText.t3,
                    ),
                  ],
                ),
              ),
              PlancheBadge(
                label: _statusLabels[request.status] ?? 'Reçue',
                tone: _statusTones[request.status] ?? PlancheTone.info,
              ),
            ],
          ),
          if (detail != null) Text(detail, style: PlancheText.t2),
          if (request.exportAvailable)
            PlancheGhostButton(
              label: 'Télécharger l’archive',
              icon: PlancheIcons.arrowDownDoc,
              underline: false,
              expanded: true,
              onPressed: busy ? null : onDownload,
            ),
        ],
      ),
    );
  }
}
