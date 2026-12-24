import '../../../../../core/widgets/status_pill.dart';

/// Nature d'une écriture du grand livre, déduite du journal et du sens : le
/// relevé du serveur ne porte ni le type de pièce ni la contre-passation.
enum LedgerKind(final String label, final String origin, final PillTone tone) {
  call('Appel', 'Échéance de loyer', PillTone.info),
  payment('Paiement', 'Paiement', PillTone.success),
  reversal('Extourne', 'Rectification', PillTone.warning),
  charge('Charge', 'Dépense', PillTone.neutral),
  fee('Frais', 'Frais de recouvrement', PillTone.danger);

  static LedgerKind of({required String journal, required bool debit}) =>
      switch (journal) {
        'recovery' => fee,
        'purchases' => charge,
        'bank' => payment,
        'adjustments' => reversal,
        _ => debit ? call : reversal,
      };
}
