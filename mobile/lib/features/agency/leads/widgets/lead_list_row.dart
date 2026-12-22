import 'package:flutter/material.dart';

import '../../kit/kit_style.dart';
import '../models/agency_lead.dart';
import '../models/lead_time.dart';
import 'lead_atoms.dart';
import 'lead_icons.dart';

class const LeadListRow({
  super.key,
  required final AgencyLead lead,
  required final DateTime now,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final contact = lead.email ?? lead.source.label;
    return Semantics(
      button: true,
      label:
          '${lead.requesterName}, ${lead.status.label}, ${lead.listing.nameAndCity}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              LeadAvatar(initials: lead.initials, status: lead.status),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Text(
                            lead.requesterName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.title,
                          ),
                        ),
                        Text(
                          lead.status.label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w600,
                            color: leadStatusColor(lead.status),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      contact,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KitText.sub,
                    ),
                    const SizedBox(height: 4),
                    _Meta(
                      icon: LeadIcons.calendar,
                      text: 'Visite souhaitée : ${lead.requestedSlot}',
                    ),
                    _Meta(icon: LeadIcons.home, text: lead.listing.nameAndCity),
                    const SizedBox(height: 2),
                    Text(
                      'Reçu ${LeadTime.ago(lead.createdAt, now)}',
                      style: KitText.tiny,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Meta({required final IconData icon, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 5,
    children: [
      Icon(icon, size: 13, color: KitColors.muted),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: KitText.sub.copyWith(color: KitColors.text2),
        ),
      ),
    ],
  );
}
