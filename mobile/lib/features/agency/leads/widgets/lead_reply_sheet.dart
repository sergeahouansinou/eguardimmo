import 'package:flutter/material.dart';

import '../../kit/kit_overlays.dart';
import '../models/agency_lead.dart';
import 'lead_icons.dart';

enum LeadReply() {
  mail,
  call,
  plan,
  openVisit,
}

Future<LeadReply?> showLeadReplySheet(BuildContext context, AgencyLead lead) =>
    showKitSheet<LeadReply>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitSheetTitle('Répondre au prospect'),
          if (lead.email != null)
            KitSheetOption(
              label: 'Écrire un e-mail',
              icon: LeadIcons.mail,
              detail: lead.email,
              onTap: () => Navigator.of(sheet).pop(LeadReply.mail),
            ),
          if (lead.phone != null)
            KitSheetOption(
              label: 'Appeler',
              icon: LeadIcons.phone,
              detail: lead.phone,
              onTap: () => Navigator.of(sheet).pop(LeadReply.call),
            ),
          if (lead.eventId != null)
            KitSheetOption(
              label: 'Voir la visite planifiée',
              icon: LeadIcons.calendar,
              onTap: () => Navigator.of(sheet).pop(LeadReply.openVisit),
            )
          else
            KitSheetOption(
              label: 'Planifier une visite',
              icon: LeadIcons.calendar,
              detail: 'Le lead passe à Répondu une fois la visite créée.',
              onTap: () => Navigator.of(sheet).pop(LeadReply.plan),
            ),
          KitSheetOption(
            label: 'Annuler',
            icon: LeadIcons.cancel,
            onTap: () => Navigator.of(sheet).pop(),
          ),
        ],
      ),
    );
