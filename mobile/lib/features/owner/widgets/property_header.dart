import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/space_style.dart';
import '../../spaces/widgets/space_thumb.dart';
import '../models/property_detail.dart';
import '../models/property_entry.dart';
import 'owner_icons.dart';

/// Tête de la fiche : bandeau illustré, pastilles d'état, identité du bien,
/// loyer et trois repères.
class const PropertyHeader({super.key, required final PropertyDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unit = detail.unit;
    final rent = detail.monthlyRent;
    final tenant = detail.home == null
        ? null
        : (detail.home?.tenantName ?? 'Aucun locataire');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _Hero(detail: detail),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    unit.typeLabel,
                    style: TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w600,
                      color: SpColors.okDark,
                    ),
                  ),
                ),
                Text(
                  unit.reference,
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.accentDark,
                  ),
                ),
              ],
            ),
            Semantics(
              header: true,
              child: Text(
                unit.propertyName,
                style: TextStyle(
                  fontSize: 17,
                  height: 24 / 17,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.text,
                ),
              ),
            ),
            if (unit.address.oneLine.isNotEmpty)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: ExcludeSemantics(
                      child: Icon(
                        OwnerIcons.pin,
                        size: 14,
                        color: HomeColors.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(unit.address.oneLine, style: SpText.support),
                  ),
                ],
              ),
            if (rent != null)
              Text.rich(
                TextSpan(
                  text: rent.text,
                  children: [
                    TextSpan(
                      text: ' / mois',
                      style: TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        fontWeight: FontWeight.w400,
                        color: HomeColors.muted,
                      ),
                    ),
                  ],
                ),
                style: TextStyle(
                  fontSize: 22,
                  height: 26 / 22,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
        _Tiles(
          cells: [
            (
              'Surface',
              unit.surfaceHundredths == null
                  ? '—'
                  : Formatters.surface(unit.surfaceHundredths!),
            ),
            ('Étage', unit.floor == null ? '—' : floorLabel(unit.floor!)),
            ('Locataire', tenant ?? '—'),
          ],
        ),
      ],
    );
  }
}

class const _Hero({required final PropertyDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = detail.state;
    final collected = detail.home?.collected;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 150,
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: const Alignment(-.3, -1),
                      end: const Alignment(.3, 1),
                      colors: [HomeColors.thumbTop, HomeColors.thumbBottom],
                    ),
                  ),
                  child: const SpHouse(size: 56),
                ),
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  if (state != null) _Pill(label: state.label),
                  if (collected != null && collected.minor > 0)
                    const _Pill(label: 'Encaissé ce mois'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Pill({required final String label}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: EgBrightness.pick(
          const Color(0xF2FFFFFF),
          const Color(0xF21F1F1F),
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w600,
          color: HomeColors.text,
        ),
      ),
    );
  }
}

class const _Tiles({required final List<(String, String)> cells})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomeColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HomeColors.control),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cells.length; i++) ...[
                if (i > 0)
                  VerticalDivider(width: 1, thickness: 1, color: SpColors.line),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(cells[i].$1, style: SpText.tiny),
                        Text(
                          cells[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            height: 18 / 14,
                            fontWeight: FontWeight.w700,
                            color: HomeColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
