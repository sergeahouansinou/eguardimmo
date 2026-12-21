import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../models/detail_commands.dart';
import 'detail_widgets.dart';

String totalText(int minor, String currency) =>
    Formatters.money(minor, currency: currency);

/// Totaux calculés sur l'appareil à titre indicatif : le serveur recalcule et
/// refuse un total différent (`quote_total_mismatch`).
class const TotalsPreview({
  super.key,
  required final String currency,
  required final Listenable listenable,
  required final QuoteTotals Function() compute,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: listenable,
    builder: (context, _) {
      final totals = compute();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MutedText(
            'Total indicatif : HT ${totalText(totals.net, currency)} · TVA ${totalText(totals.tax, currency)}',
          ),
          Text(
            'TTC ${totalText(totals.gross, currency)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      );
    },
  );
}
