import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';
import '../viewmodels/lot_bulk_creator.dart';
import 'lot_controls.dart';
import 'lot_dialog.dart';
import 'lot_icons.dart';

/// Dialogue « Créer des lots » : nombre de lots (1 à 50) ; renvoie le nombre
/// choisi, ou null si l'utilisateur annule.
Future<int?> showLotBulkDialog(
  BuildContext context, {
  required Iterable<String> references,
}) async {
  final (prefix, first) = LotBulkCreator.nextReference(references);
  final count = ValueNotifier<int>(3);
  try {
    final confirmed = await showLotDialog(
      context,
      title: 'Créer des lots',
      icon: LotIcons.lots,
      tone: AgColors.successDark,
      message:
          'Combien de lots voulez-vous ajouter à ce site ? Les références sont générées à la suite ($prefix$first, $prefix${first + 1}…).',
      confirmLabel: 'Créer 3 lot(s)',
      confirmLabelOf: () => 'Créer ${count.value} lot(s)',
      repaintOn: count,
      body: ListenableBuilder(
        listenable: count,
        builder: (_, _) => Center(
          child: LotCounter(
            value: count.value,
            gap: 16,
            valueWidth: 32,
            fontSize: 20,
            minusLabel: 'Moins',
            plusLabel: 'Plus',
            onMinus: count.value <= 1 ? null : () => count.value--,
            onPlus: count.value >= LotBulkCreator.maxCount
                ? null
                : () => count.value++,
          ),
        ),
      ),
    );
    return confirmed ? count.value : null;
  } finally {
    count.dispose();
  }
}
