import 'package:flutter/material.dart';

import '../../../../../core/theme/brightness.dart';
import '../../../../../core/theme/tokens.dart';
import '../../../org_ui/ag_badge.dart';
import '../../../org_ui/ag_fields.dart';
import '../../../org_ui/ag_style.dart';

/// Candidat au pointage (`.cd`) : case, titre et montant, détail, confiance
/// et motifs de la proposition.
class const BankCandidateCard({
  super.key,
  required final String title,
  required final String amount,
  required final String subtitle,
  required final String kind,
  required final bool selected,
  required final VoidCallback? onToggle,
  final String? confidence,
  final AgTone confidenceTone = AgTone.neutral,
  final String? reasons,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: false,
      checked: selected,
      label: '$title, $amount',
      excludeSemantics: true,
      onTap: onToggle,
      child: InkWell(
        onTap: onToggle,
        child: Container(
          padding: const EdgeInsets.all(10),
          margin: const EdgeInsets.all(0),
          decoration: BoxDecoration(
            color: selected
                ? EgBrightness.pick(
                    const Color(0xFFF1F6F7),
                    EgTokens.darkBgMuted,
                  )
                : null,
            border: Border.all(
              color: selected ? AgC.accentFill : Colors.transparent,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: AgCheck(checked: selected),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: 6,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 20 / 13,
                              fontWeight: FontWeight.w600,
                              color: AgC.text,
                            ),
                          ),
                        ),
                        Text(amount, style: AgText.title),
                      ],
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgText.caption,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (confidence != null)
                            AgBadge(label: confidence!, tone: confidenceTone),
                          Text(kind, style: AgText.tiny),
                        ],
                      ),
                    ),
                    if (reasons != null && reasons!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          reasons!,
                          style: TextStyle(
                            fontSize: 11,
                            height: 14 / 11,
                            color: AgC.accentDark,
                          ),
                        ),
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
