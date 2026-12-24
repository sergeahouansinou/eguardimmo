import 'package:flutter/material.dart';

import '../../properties/models/property.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_extra_icons.dart';
import '../../units/widgets/ag_status_text.dart';
import '../models/place_models.dart';

class const PlaceRowTile({
  super.key,
  required final PropertySummary place,
  required final VoidCallback onTap,
  required final VoidCallback onMap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final address = place.address;
    final archived = place.isArchived;
    return Opacity(
      opacity: archived ? .65 : 1,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: SizedBox(
                width: 24,
                height: 24,
                child: Icon(
                  AgExtraIcons.mapPin,
                  size: 20,
                  color: AgColors.accentDark,
                ),
              ),
            ),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Voir ${place.name}',
                excludeSemantics: true,
                child: InkWell(
                  onTap: onTap,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: 6,
                        children: [
                          Expanded(
                            child: Text(
                              place.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AgText.row,
                            ),
                          ),
                          Text(address.countryName, style: AgText.tiny),
                        ],
                      ),
                      Text(addressLine(address), style: AgText.small),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: AgStatusText(
                          items: [
                            (place.type.siteLabel, AgTone.neutral),
                            (unitsCountText(place.activeUnitsCount), AgTone.ok),
                            if (archived) ('Archivé', AgTone.error),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Voir ${place.name} sur la carte',
              excludeSemantics: true,
              child: InkResponse(
                onTap: onMap,
                radius: 20,
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    AgIcons.compass,
                    size: 18,
                    color: AgColors.accent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
