import '../../models/intervention_detail.dart';

class const JournalDetail({
  required final InterventionDetail detail,
  required final String natureLabel,
}) {}

enum JournalAction(final String label, final String message) {
  start('Démarrer l’intervention', 'Démarrer cette intervention ?'),
  complete(
    'Marquer comme terminée',
    'Marquer cette intervention comme terminée ?',
  ),
  close('Clôturer l’intervention', 'Clôturer cette intervention ?'),
  reopen('Rouvrir l’intervention', 'Rouvrir cette intervention ?'),
  cancel('Annuler l’intervention', 'Annuler cette intervention ?'),
}
