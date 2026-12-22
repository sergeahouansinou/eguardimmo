import 'package:flutter/material.dart';

import '../../../kit/kit_rows.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_enums.dart';
import '../../models/lease_summary.dart';
import 'lease_thumb.dart';

abstract final class LeaseListLabels() {
  static String status(LeasePhase phase) => switch (phase) {
    LeasePhase.notice => 'Préavis',
    LeasePhase.draft => 'Brouillon',
    LeasePhase.ended => 'Terminé',
    _ => phase.label,
  };

  static KitTone tone(LeasePhase phase) => switch (phase) {
    LeasePhase.running => KitTone.ok,
    LeasePhase.notice => KitTone.warning,
    LeasePhase.upcoming => KitTone.info,
    LeasePhase.draft || LeasePhase.ended => KitTone.neutral,
  };
}

/// Ligne du registre des contrats (.rows .li) : vignette, bien, locataire,
/// lot et statut.
class const LeaseRegisterRow({
  super.key,
  required final LeaseSummary lease,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unit = lease.mainUnit;
    final title = unit?.propertyName ?? lease.reference;
    final status = LeaseListLabels.status(lease.phase);
    final tone = LeaseListLabels.tone(lease.phase);
    return Semantics(
      button: true,
      label: [
        title,
        lease.tenantNames,
        ?unit?.reference,
        lease.reference,
        status,
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              const LeaseThumb(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KitText.title.copyWith(
                        fontSize: 13,
                        height: 20 / 13,
                      ),
                    ),
                    Text(
                      lease.tenantNames,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KitText.sub.copyWith(color: KitColors.text2),
                    ),
                    if (unit?.reference case final reference?)
                      Text(
                        reference,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.tiny.copyWith(
                          fontWeight: FontWeight.w600,
                          color: KitColors.accentDark,
                        ),
                      ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 70, maxWidth: 96),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    status,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w600,
                      color: tone.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
