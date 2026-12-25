import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_rows.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/mandate.dart';
import 'mandate_avatar.dart';
import 'mandate_icons.dart';

typedef MandateStat = ({String value, String label});

/// Trois chiffres clés (.stg) : un cadre, des cases séparées par un filet.
class const MandateStats({super.key, required final List<MandateStat> stats})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: KitColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: KitColors.border),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0)
              VerticalDivider(width: 1, thickness: 1, color: KitColors.line),
            Expanded(
              child: Semantics(
                container: true,
                label: '${stats[i].label} : ${stats[i].value}',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stats[i].value,
                        style: TextStyle(
                          fontSize: 18,
                          height: 24 / 18,
                          fontWeight: FontWeight.w600,
                          color: KitColors.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        stats[i].label,
                        style: TextStyle(
                          fontSize: 11,
                          height: 13 / 11,
                          color: KitColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Ligne du registre des mandats (.mv) : statut et référence, propriétaire et
/// logements, période et honoraires, alerte éventuelle.
class const MandateListRow({
  super.key,
  required final Mandate mandate,
  required final DateTime today,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final alert = MandateText.alert(mandate, today);
    final status = MandateText.statusLabel(mandate);
    final units = MandateText.unitsLine(mandate);
    final period = MandateText.period(mandate);
    final fee = MandateText.listFee(mandate.terms);
    return Semantics(
      button: true,
      label:
          '${mandate.mandant.displayName}, $status, ${mandate.reference}, $units, $period, $fee${alert == null ? '' : ', $alert'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    Row(
                      spacing: 6,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              height: 16 / 12,
                              fontWeight: FontWeight.w600,
                              color: MandateText.statusColor(mandate),
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            mandate.reference,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.tiny,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      spacing: 8,
                      children: [
                        MandateAvatar(
                          initials: kitInitials(mandate.mandant.displayName),
                          size: 32,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mandate.mandant.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KitText.title,
                              ),
                              Text(
                                units,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KitText.tiny,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      spacing: 4,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            MandateIcons.calendar,
                            size: 14,
                            color: KitColors.muted,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            period,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.sub,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * .4,
                          ),
                          child: Text(
                            fee,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: KitText.title.copyWith(
                              fontSize: 13,
                              height: 20 / 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (alert != null)
                      Row(
                        spacing: 6,
                        children: [
                          Icon(
                            MandateIcons.alert,
                            size: 13,
                            color: KitColors.accentDark,
                          ),
                          Expanded(
                            child: Text(
                              alert,
                              style: TextStyle(
                                fontSize: 11,
                                height: 14 / 11,
                                fontWeight: FontWeight.w600,
                                color: KitColors.accentDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 34,
              child: Center(
                child: Icon(
                  MandateIcons.chevron,
                  size: 15,
                  color: EgBrightness.pick(
                    const Color(0xFF9AAAAE),
                    EgTokens.darkTextSubtle,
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
