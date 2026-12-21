T byKey<T>(
  Iterable<T> values,
  String Function(T value) keyOf,
  String key,
  String what,
) {
  for (final value in values) {
    if (keyOf(value) == key) return value;
  }
  throw FormatException('$what inconnu : $key');
}

enum ExpenseKind(final String key, final String label) {
  payment('payment', 'Pièce payée'),
  coOwnershipStatement('co_ownership_statement', 'Relevé annuel du syndic');

  static ExpenseKind parse(String key) =>
      byKey(values, (v) => v.key, key, 'Nature de dépense');
}

enum ExpenseSettlement(
  final String key,
  final String label,
  final String hint, {
  final bool movesThirdPartyFunds = false,
}) {
  bank(
    'bank',
    'Banque',
    'Payée par virement ou carte : écriture au grand livre.',
  ),
  cash('cash', 'Espèces', 'Payée en espèces : écriture au grand livre.'),
  trust(
    'trust',
    'Fonds du mandant',
    'Prélevée sur le solde du mandant : double authentification, validation d’un second membre au-delà du seuil.',
    movesThirdPartyFunds: true,
  ),
  ownFundsAdvance(
    'own_funds_advance',
    'Avance de l’agence',
    'Avancée par l’agence, créance sur le mandant : double authentification.',
    movesThirdPartyFunds: true,
  ),
  paidByOwner(
    'paid_by_owner',
    'Payée par le mandant',
    'Réglée directement par le mandant (taxe foncière, par exemple) : aucune écriture, pièce obligatoire.',
  ),
  none(
    'none',
    'Sans règlement',
    'Relevé du syndic ou dépense sans flux : aucune écriture, pièce obligatoire.',
  );

  static ExpenseSettlement parse(String key) =>
      byKey(values, (v) => v.key, key, 'Mode de règlement');

  bool get needsDocument =>
      this == trust || this == paidByOwner || this == none;
}

enum ExpenseStatus(final String key, final String label) {
  pendingApproval('pending_approval', 'En attente de validation'),
  recorded('recorded', 'Enregistrée'),
  cancelled('cancelled', 'Annulée');

  static ExpenseStatus parse(String key) =>
      byKey(values, (v) => v.key, key, 'Statut de dépense');
}

/// État d'une ligne de la vue d'ensemble, calculé par le serveur.
enum ExpenseState(final String key, final String label) {
  toApprove('to_approve', 'À valider'),
  toPay('to_pay', 'À payer'),
  recorded('recorded', 'Enregistrée'),
  paid('paid', 'Payée');

  static ExpenseState parse(String key) =>
      byKey(values, (v) => v.key, key, 'État de dépense');
}

enum ExerciseStatus(final String key, final String label) {
  draft('draft', 'Brouillon'),
  computed('computed', 'Calculé'),
  issuing('issuing', 'Émission en cours'),
  issued('issued', 'Émis'),
  discarded('discarded', 'Écarté');

  static ExerciseStatus parse(String key) =>
      byKey(values, (v) => v.key, key, 'Statut d’exercice');

  bool get editable => this == draft || this == computed;
}

enum StatementStatus(final String key, final String label) {
  computed('computed', 'Aperçu'),
  issued('issued', 'Émis'),
  failed('failed', 'À reprendre'),
  superseded('superseded', 'Remplacé');

  static StatementStatus parse(String key) =>
      byKey(values, (v) => v.key, key, 'Statut de décompte');
}

enum StatementSettlement(final String key, final String label) {
  nextInstallments('next_installments', 'Ajouté aux prochains avis d’échéance'),
  plan12('plan_12', 'Étalé sur douze mensualités'),
  standaloneInstallment(
    'standalone_installment',
    'Échéance ponctuelle (bail terminé)',
  ),
  credit('credit', 'Crédit repris à l’avis suivant'),
  none('none', 'Aucun règlement');

  static StatementSettlement parse(String key) =>
      byKey(values, (v) => v.key, key, 'Règlement de décompte');
}

enum KeyKind(final String key, final String label, final String hint) {
  tantiemes('tantiemes', 'Tantièmes', 'Un nombre de tantièmes par lot.'),
  surface(
    'surface',
    'Surface',
    'La surface des lots est copiée à la création de la version.',
  ),
  equal('equal', 'Parts égales', 'Chaque lot pèse 1.'),
  consumption(
    'consumption',
    'Consommation',
    'Aucun poids : la quantité de chaque lot se saisit sur le poste.',
  ),
  custom('custom', 'Poids libres', 'Un poids entier par lot.');

  static KeyKind parse(String key) =>
      byKey(values, (v) => v.key, key, 'Type de clé');

  bool get hasWeights => this == tantiemes || this == custom;
}

enum SourceKind(final String key, final String label) {
  expense('expense', 'Dépense'),
  supplierInvoice('supplier_invoice', 'Facture fournisseur');

  static SourceKind parse(String key) =>
      byKey(values, (v) => v.key, key, 'Source de poste');
}

enum PlanBasis(final String key, final String label) {
  lateStatement(
    'late_statement',
    'Décompte tardif : demande de droit du locataire',
  ),
  agreement('agreement', 'Accord avec le locataire');

  static PlanBasis parse(String key) =>
      byKey(values, (v) => v.key, key, 'Fondement d’échéancier');
}
