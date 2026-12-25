import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../models/reservation.dart';
import '../models/reservation_status.dart';
import 'reservation_facts.dart';

Future<CancelReason?> showReservationCancelSheet(
  BuildContext context,
  Reservation reservation,
) => showKitSheet<CancelReason>(
  context,
  builder: (sheet) => _CancelSheet(reservation: reservation),
);

class const _CancelSheet({required final Reservation reservation})
    extends StatefulWidget {
  @override
  State<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState() extends State<_CancelSheet> {
  CancelReason _reason = CancelReason.travelerRequest;

  String _rule(CancellationInfo info) {
    final days = info.daysUntilArrival;
    final arrival = days <= 0
        ? 'Arrivée aujourd’hui'
        : 'Arrivée dans $days jour${days > 1 ? 's' : ''}';
    return '$arrival · ${info.refundPercent} %';
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.reservation.cancellation;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitSheetTitle('Annuler la réservation'),
        KitSheetBody(
          children: [
            Semantics(
              label: 'Motif de l’annulation',
              container: true,
              child: KitRegister(
                children: [
                  for (final reason in CancelReason.values)
                    _ReasonRow(
                      label: reason.label,
                      selected: _reason == reason,
                      onTap: () => setState(() => _reason = reason),
                    ),
                ],
              ),
            ),
            if (info != null)
              ReservationFacts(
                rows: [
                  ReservationFact('Règle appliquée', _rule(info)),
                  ReservationFact(
                    'Remboursement voyageur',
                    info.refund.text,
                    bold: true,
                  ),
                ],
              ),
            Text(
              'Les dates sont libérées dans le calendrier. L’annulation ne peut pas être annulée.',
              style: KitText.tiny,
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: KitTextButton(
                    label: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                Expanded(
                  child: _DangerButton(
                    label: 'Annuler le séjour',
                    onPressed: () => Navigator.of(context).pop(_reason),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class const _ReasonRow({
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: selected ? KitColors.accentFill : null,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? KitColors.accent : KitColors.control,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        KitIcons.check,
                        size: 12,
                        color: KitColors.onAccent,
                      )
                    : null,
              ),
              Expanded(
                child: Text(label, style: KitText.title.copyWith(fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class const _DangerButton({
  required final String label,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: KitColors.card,
      shape: StadiumBorder(
        side: BorderSide(
          color: EgBrightness.pick(
            const Color(0xFFE4B8B3),
            EgTokens.darkDangerBorder,
          ),
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: SizedBox(
          height: 40,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w600,
                color: KitColors.error,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
