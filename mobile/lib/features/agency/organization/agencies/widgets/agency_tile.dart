import 'package:flutter/material.dart';

import '../../../org_ui/ag_badge.dart';
import '../../../org_ui/ag_buttons.dart';
import '../../../org_ui/ag_style.dart';
import '../../models/agency_entry.dart';
import '../../models/agency_kind.dart';
import 'agency_thumb.dart';

const _pin = IconData(0xf706, fontFamily: 'AuthIcons');

/// Une agence de la liste (`.ag`) : vignette, nom, statuts, rôle, adresse ;
/// le corps rend l'agence active, le crayon la modifie, l'œil règle sa
/// visibilité publique.
class const AgencyTile({
  super.key,
  required final AgencyEntry agency,
  required final bool active,
  required final VoidCallback onActivate,
  required final VoidCallback onEdit,
  required final VoidCallback onVisibility,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final individual = agency.kind == AgencyKind.individual;
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Rendre active l’agence ${agency.name}',
              excludeSemantics: true,
              child: InkWell(
                onTap: onActivate,
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    AgencyThumb(
                      name: agency.name,
                      organization: agency.id,
                      logoVersion: agency.logoVersion,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            agency.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AgText.title,
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 3, bottom: 4),
                            child: AgBadges(
                              badges: [
                                if (active)
                                  const AgBadge(
                                    label: 'Active',
                                    tone: AgTone.ok,
                                  ),
                                if (individual)
                                  const AgBadge(label: 'Bailleur individuel'),
                              ],
                            ),
                          ),
                          Text(
                            agency.role.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AgText.caption,
                          ),
                          Row(
                            spacing: 4,
                            children: [
                              const Icon(_pin, size: 12, color: AgC.muted),
                              Expanded(
                                child: Text(
                                  agency.address ?? 'Adresse non renseignée',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AgText.caption,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Column(
            children: [
              if (agency.canEdit)
                AgIconButton(
                  icon: AgIcons.edit,
                  label: 'Modifier ${agency.name}',
                  onPressed: onEdit,
                ),
              if (agency.canEdit && agency.kind == AgencyKind.agency)
                AgIconButton(
                  icon: AgIcons.eye,
                  label: 'Visibilité publique de ${agency.name}',
                  onPressed: onVisibility,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
