import 'package:flutter/material.dart';

import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/owner_mandate.dart';
import 'owner_icons.dart';
import 'owner_text.dart';

StatusTone mandateTone(String status) => switch (status) {
  'active' => StatusTone.ok,
  'suspended' => StatusTone.warn,
  _ => StatusTone.neutral,
};

/// Mon mandat : agence, référence, statut et conditions du mandat.
class const HomeMandateCard({
  super.key,
  required final OwnerMandate mandate,
  final VoidCallback? onAgencyTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final terms = mandate.terms;
    final tone = mandateTone(mandate.status);
    final head = Row(
      spacing: 10,
      children: [
        const SizedBox.square(
          dimension: 24,
          child: Center(
            child: Icon(
              OwnerIcons.mandate,
              size: 20,
              color: HomeColors.accentDark,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                mandate.agencyName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SpText.strong,
              ),
              Text.rich(
                TextSpan(
                  text: 'Mandat ${mandate.reference} · ',
                  children: [
                    TextSpan(
                      text: mandateStatusLabel(mandate.status),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: tone.color,
                      ),
                    ),
                  ],
                ),
                style: SpText.support,
              ),
            ],
          ),
        ),
        if (onAgencyTap != null)
          const Icon(SpIcons.chevronDown, size: 14, color: HomeColors.muted),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (onAgencyTap == null)
          head
        else
          Semantics(
            button: true,
            label: 'Changer d’agence',
            excludeSemantics: true,
            child: InkWell(onTap: onAgencyTap, child: head),
          ),
        KvTable(
          rows: [
            if (terms != null) ...[
              KvEntry('Honoraires de gestion', feeText(terms)),
              KvEntry('Jour de reversement', payoutDayText(terms.payoutDay)),
            ],
            KvEntry(
              'Fin du mandat',
              mandateEndText(mandate, withNotice: false),
            ),
          ],
        ),
      ],
    );
  }
}

String reportMonthLabel(DateTime start, DateTime end) =>
    start.year == end.year && start.month == end.month
    ? lowerMonthYear(start)
    : '${SpDates.full(start)} au ${SpDates.full(end)}';
