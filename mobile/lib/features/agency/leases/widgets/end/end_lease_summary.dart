import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import '../list/lease_register_row.dart';
import '../list/lease_thumb.dart';

/// Bloc de rappel en tête des écrans de fin de bail : vignette, bien,
/// locataire, lot et statut.
class const EndLeaseSummary({super.key, required final Lease lease})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = lease.summary;
    final unit = summary.mainUnit;
    final tone = LeaseListLabels.tone(lease.phase);
    return Semantics(
      container: true,
      child: Row(
        spacing: 10,
        children: [
          const LeaseThumb(size: 48),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unit?.propertyName ?? lease.reference,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KitText.title,
                ),
                Text(
                  '${summary.tenantNames} · ${lease.reference}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KitText.sub,
                ),
                if (unit?.reference case final reference?)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: KitColors.accent.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        child: Text(
                          reference,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KitText.tiny.copyWith(
                            fontWeight: FontWeight.w600,
                            color: KitColors.accentDark,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                LeaseListLabels.status(lease.phase),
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
    );
  }
}

/// Période du bail sous la forme « 1 mars 2026 → 28 févr. 2029 ».
String leasePeriodText(Lease lease) {
  final end = lease.summary.endDate;
  final start = Formatters.dateLong(lease.summary.startsOn);
  return end == null
      ? 'Depuis le $start'
      : '$start → ${Formatters.dateLong(end)}';
}

/// Lignes clé-valeur du bail : un seul bloc à plat.
class const EndFacts({
  super.key,
  required final List<(String, String, Color?)> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < rows.length; i++)
        KitKeyValue(
          label: rows[i].$1,
          value: rows[i].$2,
          valueColor: rows[i].$3,
          last: i == rows.length - 1,
        ),
    ],
  );
}

/// Bailleur ou locataire : libellé de l'auteur d'un congé.
String givenByLabel(NoticeGivenBy by) =>
    by == NoticeGivenBy.tenant ? 'Locataire' : 'Bailleur';
