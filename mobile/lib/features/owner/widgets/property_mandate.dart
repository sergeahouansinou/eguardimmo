import 'package:flutter/material.dart';

import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/owner_mandate.dart';
import 'home_mandate.dart';
import 'owner_icons.dart';
import 'owner_text.dart';

/// Bloc « Mandat » de la fiche : conditions, demande de fin en cours et
/// actions (écrire à l'agence, demander ou annuler la fin du mandat).
class const PropertyMandate({
  super.key,
  required final OwnerMandate mandate,
  required final DateTime coveredSince,
  required final bool canRequestEnd,
  required final bool busy,
  required final VoidCallback onWrite,
  required final VoidCallback onRequestEnd,
  required final VoidCallback onCancelEnd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final terms = mandate.terms;
    final request = mandate.endRequest;
    final pending = request != null && request.pending;
    final tone = pending ? StatusTone.warn : mandateTone(mandate.status);
    final status = pending
        ? 'Fin demandée'
        : mandateStatusLabel(mandate.status);
    return RegGroup(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      mandate.reference,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SpText.strong,
                    ),
                  ),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w600,
                      color: tone.color,
                    ),
                  ),
                ],
              ),
              KvTable(
                rows: [
                  KvEntry('Agence', mandate.agencyName),
                  KvEntry('Bien couvert depuis', SpDates.full(coveredSince)),
                  if (terms != null) ...[
                    KvEntry('Honoraires de gestion', feeText(terms)),
                    KvEntry('Reversement', payoutDayText(terms.payoutDay)),
                  ],
                  KvEntry(
                    'Fin du mandat',
                    mandateEndText(mandate, withNotice: true),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: pending
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    NoteLine(
                      icon: OwnerIcons.alert,
                      text:
                          'Demande de fin de mandat envoyée le ${SpDates.full(request.requestedAt.toLocal())}. L’agence vous répondra.',
                    ),
                    if (canRequestEnd)
                      SpTextButton(
                        label: 'Annuler ma demande',
                        onPressed: busy ? null : onCancelEnd,
                      ),
                  ],
                )
              : Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 4,
                  children: [
                    SpTextButton(
                      label: 'Écrire à l’agence',
                      icon: OwnerIcons.write,
                      onPressed: onWrite,
                    ),
                    if (canRequestEnd)
                      SpTextButton(
                        label: 'Demander la fin du mandat',
                        danger: true,
                        onPressed: busy ? null : onRequestEnd,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
