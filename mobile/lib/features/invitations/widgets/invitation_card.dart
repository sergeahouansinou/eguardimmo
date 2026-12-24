import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../../account/widgets/history/history_thumb.dart';
import '../models/received_invitation.dart';
import '../utils/invitation_dates.dart';

/// Article `.iv` : organisation, invitant, sorte et rôle, accès, validité,
/// mot de l'invitant, puis Refuser / Accepter ou, une fois expirée, Masquer.
class const InvitationCard({
  super.key,
  required final ReceivedInvitation invitation,
  required final DateTime now,
  required final bool busy,
  required final VoidCallback onAccept,
  required final VoidCallback onRefuse,
  required final VoidCallback onDismiss,
}) extends StatelessWidget {
  static PlancheTone _kindTone(InvitationKind kind) => switch (kind) {
    InvitationKind.team => PlancheTone.info,
    InvitationKind.owner => PlancheTone.warning,
    InvitationKind.tenant => PlancheTone.neutral,
  };

  @override
  Widget build(BuildContext context) {
    final inviter = invitation.inviterName;
    final message = invitation.message;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              const HistoryThumb(width: 44, height: 44),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invitation.organizationName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t1,
                    ),
                    if (inviter != null)
                      Text(
                        'par $inviter',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PlancheText.t2,
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          PlancheBadge(
                            label: invitation.kind.label,
                            tone: _kindTone(invitation.kind),
                          ),
                          PlancheBadge(
                            label: invitation.roleLabel,
                            tone: PlancheTone.ok,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PlancheKeyValue(label: 'Accès', value: invitation.scope),
              PlancheKeyValue(
                label: 'Validité',
                value: InvitationDates.validity(
                  invitation.expiresAt,
                  expired: invitation.expired,
                  now: now,
                ),
                tone: invitation.expired ? PlancheTone.danger : null,
              ),
            ],
          ),
          if (message != null)
            DecoratedBox(
              decoration: BoxDecoration(
                color: PlancheColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Text(
                  '« $message »',
                  style: PlancheText.t2.copyWith(color: PlancheColors.text2),
                ),
              ),
            ),
          if (invitation.live)
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: PlancheGhostButton(
                    label: 'Refuser',
                    tone: PlancheGhostTone.danger,
                    underline: false,
                    expanded: true,
                    onPressed: busy ? null : onRefuse,
                  ),
                ),
                Expanded(
                  child: PlancheButton(
                    label: 'Accepter',
                    icon: PlancheIcons.checkmark,
                    loading: busy,
                    expanded: true,
                    onPressed: busy ? null : onAccept,
                  ),
                ),
              ],
            )
          else ...[
            const Text(
              'Cette invitation a expiré. Demandez à l’agence de la renvoyer.',
              style: PlancheText.error,
            ),
            PlancheGhostButton(
              label: 'Masquer',
              expanded: true,
              onPressed: busy ? null : onDismiss,
            ),
          ],
        ],
      ),
    );
  }
}
