import 'package:flutter/material.dart';

import '../../../../org_ui/ag_badge.dart';
import '../../../../org_ui/ag_style.dart';
import '../agency_thumb.dart';

/// Haut de la planche 180 : l'agence, son titulaire actuel et, si un transfert
/// est en cours, le statut « En attente ».
class const TransferAgencyCard({
  super.key,
  required final String organization,
  required final String name,
  required final String? logoVersion,
  required final String ownerName,
  required final String ownerEmail,
  required final bool pending,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        spacing: 12,
        children: [
          AgencyThumb(
            name: name,
            organization: organization,
            logoVersion: logoVersion,
            size: 44,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgText.title,
                ),
                Text(
                  'Propriétaire actuel : $ownerName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgText.caption,
                ),
                Text(
                  ownerEmail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgText.tiny,
                ),
              ],
            ),
          ),
          if (pending) const AgBadge(label: 'En attente', tone: AgTone.warn),
        ],
      ),
    );
  }
}
