enum EventKind(final String key, final String label) {
  reported('reported', 'Intervention signalée'),
  updated('updated', 'Fiche mise à jour'),
  qualified('qualified', 'Intervention qualifiée'),
  declined('declined', 'Demande refusée'),
  cancelled('cancelled', 'Intervention annulée'),
  comment('comment', 'Commentaire'),
  supplierAssigned('supplier_assigned', 'Prestataire assigné'),
  visitProposed('visit_proposed', 'Visite proposée'),
  visitConfirmed('visit_confirmed', 'Visite confirmée'),
  visitRescheduleRequested('visit_reschedule_requested', 'Report demandé'),
  visitDone('visit_done', 'Visite effectuée'),
  visitCancelled('visit_cancelled', 'Visite annulée'),
  visitNoShow('visit_no_show', 'Prestataire absent'),
  quoteRecorded('quote_recorded', 'Devis reçu'),
  quoteSubmitted('quote_submitted', 'Devis soumis au propriétaire'),
  quoteAccepted('quote_accepted', 'Devis accepté'),
  quoteRefused('quote_refused', 'Devis refusé'),
  approvalRequested('approval_requested', 'Accord demandé'),
  approvalDecided('approval_decided', 'Accord enregistré'),
  approvalExpired('approval_expired', 'Accord expiré'),
  approvalWithdrawn('approval_withdrawn', 'Accord retiré'),
  approved('approved', 'Travaux approuvés'),
  emergencyEngaged('emergency_engaged', 'Engagement en urgence'),
  started('started', 'Travaux démarrés'),
  completed('completed', 'Travaux terminés'),
  reopened('reopened', 'Intervention rouverte'),
  invoiced('invoiced', 'Facture enregistrée'),
  closed('closed', 'Intervention clôturée'),
  fileAdded('file_added', 'Pièce ajoutée'),
  fileShared('file_shared', 'Pièce partagée');

  static EventKind parse(String value) => values.firstWhere(
    (kind) => kind.key == value,
    orElse: () =>
        throw FormatException('Évènement d’intervention inconnu : $value'),
  );
}
