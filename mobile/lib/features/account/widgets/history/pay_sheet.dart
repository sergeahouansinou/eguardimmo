import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../../sebook/models/booking.dart';
import 'booking_row.dart';

/// Moyens de paiement proposés par la planche 52 ; l'API de réservation ne
/// déclare pas encore de passerelle, le choix reste informatif.
const _methods = [
  ('Carte bancaire', 'Visa, Mastercard, CB', 0xf616),
  ('Prélèvement SEPA', 'Débit sous 2 jours ouvrés', 0xf8ed),
];

/// Feuille « Paiement sécurisé ». Le bouton « Payer » reste inactif : aucun
/// paiement de réservation n'existe côté serveur, la feuille le dit.
Future<void> showPaySheet(BuildContext context, Booking booking) =>
    showPlancheSheet<void>(
      context,
      title: 'Paiement sécurisé',
      builder: (sheet) => _PayPanel(booking: booking),
    );

class const _PayPanel({required final Booking booking}) extends StatefulWidget {
  @override
  State<_PayPanel> createState() => _PayPanelState();
}

class _PayPanelState() extends State<_PayPanel> {
  int _method = 0;

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    return PlancheSheetPanel(
      children: [
        PlancheKeyValue(
          label: bookingTitle(booking),
          value: booking.total.text,
        ),
        const Text('Mode de paiement', style: PlancheText.label),
        Semantics(
          container: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              for (final (index, method) in _methods.indexed)
                _MethodOption(
                  label: method.$1,
                  detail: method.$2,
                  icon: PlancheIcons.of(method.$3),
                  selected: _method == index,
                  onTap: () => setState(() => _method = index),
                ),
            ],
          ),
        ),
        const PlancheNote(
          text: 'Le paiement en ligne de cette réservation n’est pas disponible pour le moment.',
          icon: PlancheIcons.lockFill,
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: PlancheGhostButton(
                label: 'Annuler',
                tone: PlancheGhostTone.neutral,
                expanded: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              flex: 2,
              child: PlancheButton(
                label: 'Payer ${booking.total.text}',
                expanded: true,
                onPressed: null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class const _MethodOption({
  required final String label,
  required final String detail,
  required final IconData icon,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: PlancheTappable(
        onTap: onTap,
        fill: true,
        minHeight: 52,
        semanticLabel: '$label, $detail',
        builder: (context, pressed) => DecoratedBox(
          decoration: BoxDecoration(
            color: pressed ? PlancheColors.pressed : PlancheColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? PlancheColors.accent : PlancheColors.box,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              spacing: 10,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? PlancheColors.accent
                            : PlancheColors.control,
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: PlancheColors.accent,
                            ),
                          )
                        : null,
                  ),
                ),
                ExcludeSemantics(
                  child: Icon(icon, size: 22, color: PlancheTone.ok.color),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: PlancheText.t1.copyWith(
                          fontSize: 13,
                          height: 18 / 13,
                        ),
                      ),
                      Text(detail, style: PlancheText.t3),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
