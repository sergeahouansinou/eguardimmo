enum LedgerRole(final String key, final String label) {
  bank('bank', 'Compte de l’agence'),
  trustBank('trust_bank', 'Compte de tiers');

  static LedgerRole parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('Rôle de compte inconnu : $key'),
  );
}

enum IdentifierKind(final String key, final String label) {
  iban('iban', 'IBAN'),
  other('other', 'Autre identifiant');

  static IdentifierKind parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('Identifiant inconnu : $key'),
  );
}

enum LineState(final String key, final String label) {
  unmatched('unmatched', 'À pointer'),
  matched('matched', 'Pointée'),
  ignored('ignored', 'Ignorée');

  static LineState parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('État de ligne inconnu : $key'),
  );
}

enum Direction(final String key, final String label) {
  credit('credit', 'Encaissement'),
  debit('debit', 'Décaissement');

  static Direction parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('Sens inconnu : $key'),
  );

  int get sign => this == credit ? 1 : -1;
}

enum IgnoreReason(final String key, final String label) {
  outOfScope('out_of_scope', 'Hors périmètre'),
  internalTransfer('internal_transfer', 'Virement interne'),
  bankError('bank_error', 'Erreur bancaire'),
  other('other', 'Autre');

  static IgnoreReason parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('Motif inconnu : $key'),
  );
}

enum Confidence(final String key, final String label) {
  exact('exact', 'Suggestion exacte'),
  strong('strong', 'Suggestion forte'),
  weak('weak', 'Suggestion faible');

  String get shortLabel => switch (this) {
    exact => 'Exacte',
    strong => 'Forte',
    weak => 'Faible',
  };

  static Confidence parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('Confiance inconnue : $key'),
  );
}

enum SuggestionAction(final String key, final String label) {
  match('match', 'Associer à une écriture'),
  settleLease('settle_lease', 'Régler un loyer'),
  settleInvoice('settle_invoice', 'Régler une facture'),
  bankCharges('bank_charges', 'Frais bancaires'),
  ignore('ignore', 'Ignorer');

  static SuggestionAction parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('Action inconnue : $key'),
  );
}

enum ReconciliationStatus(final String key, final String label) {
  draft('draft', 'Brouillon'),
  validated('validated', 'Validé'),
  superseded('superseded', 'Remplacé');

  static ReconciliationStatus parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('État de rapprochement inconnu : $key'),
  );
}

enum RuleAction(final String key, final String label) {
  suggestLease('suggest_lease', 'Proposer un bail'),
  suggestBankCharges('suggest_bank_charges', 'Proposer des frais bancaires'),
  suggestIgnore('suggest_ignore', 'Proposer d’ignorer');

  static RuleAction parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('Action de règle inconnue : $key'),
  );
}

enum StatementFormat(final String key, final String label) {
  csv('csv', 'CSV'),
  camt053('camt053', 'camt.053 (XML)'),
}
