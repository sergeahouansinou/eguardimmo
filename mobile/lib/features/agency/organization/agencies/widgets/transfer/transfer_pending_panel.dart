import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/services/app_clock.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../org_ui/ag_style.dart';
import '../../models/ownership_transfer.dart';

const _sent = IconData(0xf3ff, fontFamily: 'AuthIcons');
const _waiting = IconData(0xf6c7, fontFamily: 'AuthIcons');
const _next = IconData(0xf401, fontFamily: 'AuthIcons');

/// Planche 180, état « Transfert en cours » : invitation envoyée et les trois
/// étapes jusqu'au changement de titulaire.
class const TransferPendingPanel({
  super.key,
  required final PendingTransfer transfer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final now = context.read<AppClock>().now();
    final left = transfer.expiresOn.difference(now).inDays;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 4),
          child: Text(
            'Transfert en cours',
            style: TextStyle(
              fontSize: 11,
              height: 16 / 11,
              fontWeight: FontWeight.w600,
              color: AgC.muted,
            ),
          ),
        ),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text:
                    'Invitation envoyée le ${Formatters.dateLong(transfer.sentOn)} à ',
              ),
              TextSpan(
                text: transfer.email,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AgC.text,
                ),
              ),
              TextSpan(
                text:
                    '. Elle expire le ${Formatters.dateLong(transfer.expiresOn)} à 23:59.',
              ),
            ],
          ),
          style: AgText.caption,
        ),
        _Step(
          icon: _sent,
          color: AgC.ok,
          title: 'Invitation envoyée',
          caption: Formatters.dateLong(transfer.sentOn),
        ),
        _Step(
          icon: _waiting,
          color: AgC.warn,
          title: 'Acceptation par le nouveau propriétaire',
          caption: left > 0
              ? 'En attente, $left jour${left > 1 ? 's' : ''} restant${left > 1 ? 's' : ''}'
              : 'En attente, expire aujourd’hui',
        ),
        const _Step(
          icon: _next,
          color: AgC.muted,
          title: 'Vous devenez administrateur',
          caption: 'Après acceptation',
        ),
      ],
    );
  }
}

class const _Step({
  required final IconData icon,
  required final Color color,
  required final String title,
  required final String caption,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Icon(icon, size: 22, color: color),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 20 / 14,
                    fontWeight: FontWeight.w600,
                    color: AgC.text,
                  ),
                ),
                Text(caption, style: AgText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
