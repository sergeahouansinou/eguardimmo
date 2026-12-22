import 'package:flutter/material.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_rows.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import '../detail/lease_detail_atoms.dart';
import '../detail/lease_detail_context.dart';

/// Onglet Locataire : locataire principal, co-titulaires, garant et lot loué.
List<Widget> leaseTenantTab(LeaseDetailContext c) {
  final lease = c.lease;
  final main = lease.openTenants.firstOrNull;
  final others = [
    for (final line in lease.parties)
      if (line.isOpen && line != main) line,
  ];
  final unit = lease.summary.mainUnit ?? lease.openUnits.firstOrNull?.unit;
  final surface = c.tenancy?.surfaceHundredths;
  return [
    if (main != null)
      _MainTenant(
        line: main,
        onOpen: () => c.open(
          RouteName.agencyTenant,
          arguments: ResourceArgs(main.party.id),
        ),
      )
    else
      const Text('Aucun locataire renseigné.', style: KitText.sub),
    if (others.isNotEmpty) ...[
      const LeaseSectionTitle('Co-titulaires et garant'),
      KitRegister(children: [for (final line in others) _PartyRow(line: line)]),
    ],
    if (unit != null) ...[
      const LeaseSectionTitle('Unité louée'),
      KitRegister(
        children: [
          if (unit.propertyName case final name?)
            LeaseKeyRow(label: 'Logement', value: name),
          if (unit.reference case final reference?)
            LeaseKeyRow(label: 'Référence', value: reference),
          if (surface != null)
            LeaseKeyRow(
              label: 'Superficie',
              value: Formatters.surface(surface),
            ),
        ],
      ),
    ],
  ];
}

class const _PartyRow({required final LeasePartyLine line})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = line.party.label;
    if (line.role == PartyRole.guarantor) {
      final guarantee = line.guarantee;
      return LeaseKeyRow(
        label: '$name (garant)',
        value: guarantee?.limit.text ?? 'Sans plafond',
        badge: guarantee?.endsOn == null
            ? null
            : 'Jusqu’au ${Formatters.dateLong(guarantee!.endsOn!)}',
        badgeTone: KitTone.neutral,
      );
    }
    return LeaseKeyRow(
      label: name,
      value: line.role == PartyRole.tenant ? 'Co-titulaire' : line.role.label,
      badge: line.jointLiability ? 'Solidaire' : null,
    );
  }
}

class const _MainTenant({
  required final LeasePartyLine line,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = line.party.label;
    return Row(
      spacing: 10,
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: KitColors.accentTint,
            shape: BoxShape.circle,
          ),
          child: Text(
            kitInitials(name),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: KitColors.accentDark,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KitText.title,
              ),
              const LeaseBadge('Locataire principal', tone: KitTone.ok),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: 'Fiche de $name',
          excludeSemantics: true,
          child: Tooltip(
            message: 'Fiche de $name',
            child: Material(
              color: KitColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: KitColors.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onOpen,
                child: const SizedBox.square(
                  dimension: 36,
                  child: Center(
                    child: Icon(
                      LeaseIcons.tenantCard,
                      size: 16,
                      color: KitColors.accentDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
