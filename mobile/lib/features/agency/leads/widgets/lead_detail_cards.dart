import 'package:flutter/material.dart';

import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../models/agency_lead.dart';
import '../models/lead_time.dart';
import 'lead_atoms.dart';
import 'lead_icons.dart';

class const LeadHeaderCard({super.key, required final AgencyLead lead})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      spacing: 12,
      children: [
        LeadAvatar(initials: lead.initials, status: lead.status),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Semantics(
                header: true,
                child: Text(
                  lead.requesterName,
                  style: KitText.title.copyWith(fontSize: 16, height: 22 / 16),
                ),
              ),
              LeadBadges(
                items: [
                  (lead.status.label, leadStatusColor(lead.status)),
                  (lead.listing.state.label, KitColors.muted),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class const LeadCardTitle({
  super.key,
  required final IconData icon,
  required final String text,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      ExcludeSemantics(child: Icon(icon, size: 20, color: KitColors.okDark)),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(text, style: KitText.section),
        ),
      ),
    ],
  );
}

class const LeadSmallButton({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback onPressed,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.accentDark;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: KitColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: KitColors.border),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    ),
  );
}

class const _ContactRow({
  required final IconData icon,
  required final String label,
  required final String value,
  final List<Widget> actions = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: KitColors.line)),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          spacing: 10,
          children: [
            ExcludeSemantics(
              child: Icon(icon, size: 20, color: KitColors.muted),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: KitText.tiny),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KitText.title.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    ),
  );
}

class const LeadContactCard({
  super.key,
  required final AgencyLead lead,
  required final void Function(String value) onCopy,
  required final void Function(String phone) onCall,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final email = lead.email;
    final phone = lead.phone;
    return KitCard(
      gap: 2,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 4),
          child: LeadCardTitle(icon: LeadIcons.person, text: 'Contact'),
        ),
        if (email != null)
          _ContactRow(
            icon: LeadIcons.mail,
            label: 'E-mail',
            value: email,
            actions: [
              LeadSmallButton(
                icon: LeadIcons.copy,
                tooltip: 'Copier l’e-mail',
                onPressed: () => onCopy(email),
              ),
            ],
          ),
        if (phone != null)
          _ContactRow(
            icon: LeadIcons.phone,
            label: 'Téléphone',
            value: phone,
            actions: [
              LeadSmallButton(
                icon: LeadIcons.phone,
                tooltip: 'Appeler',
                color: KitColors.okDark,
                onPressed: () => onCall(phone),
              ),
              LeadSmallButton(
                icon: LeadIcons.copy,
                tooltip: 'Copier le téléphone',
                onPressed: () => onCopy(phone),
              ),
            ],
          ),
        _ContactRow(
          icon: LeadIcons.received,
          label: 'Reçu le',
          value: LeadTime.received(lead.createdAt),
        ),
        _ContactRow(
          icon: LeadIcons.person,
          label: 'Source',
          value: lead.source.label,
        ),
      ],
    );
  }
}

class const LeadVisitCard({super.key, required final String slot})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitCard(
    children: [
      const LeadCardTitle(icon: LeadIcons.calendar, text: 'Visite souhaitée'),
      Text(slot, style: KitText.title),
    ],
  );
}

class const LeadMessageCard({super.key, required final String? message})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KitCard(
    children: [
      const LeadCardTitle(icon: LeadIcons.message, text: 'Message'),
      Text(
        message ?? 'Aucun message.',
        style: TextStyle(
          fontSize: 13,
          height: 19 / 13,
          color: message == null ? KitColors.muted : KitColors.text,
        ),
      ),
    ],
  );
}

class const LeadListingCard({
  super.key,
  required final LeadListing listing,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final line = [?listing.city, ?listing.priceLine].join(' · ');
    return Semantics(
      button: true,
      label: 'Annonce ${listing.name}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: KitColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: KitColors.border),
          ),
          child: Row(
            spacing: 10,
            children: [
              const LeadThumb(size: 56),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KitText.title.copyWith(fontSize: 13),
                    ),
                    if (line.isNotEmpty)
                      Text(
                        line,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.sub,
                      ),
                    Text('Réf. ${listing.publicRef}', style: KitText.tiny),
                  ],
                ),
              ),
              Icon(LeadIcons.chevron, size: 16, color: KitColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
