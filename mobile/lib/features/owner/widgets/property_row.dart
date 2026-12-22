import 'package:flutter/material.dart';

import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../../spaces/widgets/space_thumb.dart';
import '../models/owner_home.dart';
import '../models/property_entry.dart';
import 'owner_icons.dart';

StatusPart unitStatus(UnitState state) => switch (state) {
  UnitState.occupied => StatusPart(state.label, StatusTone.ok),
  UnitState.late => StatusPart(state.label, StatusTone.error),
  UnitState.vacant => StatusPart(state.label, StatusTone.warn),
};

/// Ligne de la liste des biens : vignette, titre, adresse, caractéristiques,
/// statut et loyer, puis le bouton d'actions.
class const PropertyRow({
  super.key,
  required final PropertyEntry entry,
  required final VoidCallback onOpen,
  required final VoidCallback onMenu,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = entry.state;
    final rent = entry.rent;
    final tenant = entry.tenantLine;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Ouvrir ${entry.title}',
              excludeSemantics: true,
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      const SpThumb(),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              entry.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SpText.strong.copyWith(height: 19 / 14),
                            ),
                            if (entry.address.isNotEmpty)
                              Text(
                                entry.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _line(HomeColors.text2),
                              ),
                            Row(
                              spacing: 10,
                              children: [
                                Flexible(
                                  child: Text(
                                    entry.facts,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _line(HomeColors.muted),
                                  ),
                                ),
                                if (tenant != null)
                                  Flexible(
                                    child: Text(
                                      tenant,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _line(HomeColors.muted),
                                    ),
                                  ),
                              ],
                            ),
                            if (state != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: Row(
                                  spacing: 6,
                                  children: [
                                    Flexible(
                                      flex: 2,
                                      child: StatusLine(
                                        parts: [unitStatus(state)],
                                      ),
                                    ),
                                    if (rent != null)
                                      Expanded(
                                        flex: 3,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerRight,
                                          child: Text.rich(
                                            TextSpan(
                                              text: rent.text,
                                              children: const [
                                                TextSpan(
                                                  text: ' /mois',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    height: 14 / 11,
                                                    color: HomeColors.muted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            maxLines: 1,
                                            style: SpText.amount.copyWith(
                                              fontSize: 14,
                                              height: 19 / 14,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Tooltip(
            message: 'Actions pour ${entry.title}',
            child: Semantics(
              button: true,
              label: 'Actions pour ${entry.title}',
              excludeSemantics: true,
              child: InkWell(
                onTap: onMenu,
                child: const SizedBox(
                  width: 40,
                  child: Center(
                    child: Icon(
                      OwnerIcons.menu,
                      size: 18,
                      color: HomeColors.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static TextStyle _line(Color color) =>
      TextStyle(fontSize: 12, height: 17 / 12, color: color);
}
