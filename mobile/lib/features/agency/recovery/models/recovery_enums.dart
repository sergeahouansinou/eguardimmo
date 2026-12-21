enum NextStep(final String label, final String key) {
  firstReminder('Première relance', 'first_reminder'),
  secondReminder('Deuxième relance', 'second_reminder'),
  formalNotice('Mise en demeure', 'formal_notice'),
  transmission('Transmission à l’huissier', 'transmission'),
  followUp('Suivi du dossier', 'follow_up');

  static NextStep parse(String value) => values.firstWhere(
    (step) => step.key == value,
    orElse: () => throw FormatException('Étape inconnue : $value'),
  );
}

enum CaseStatus(final String label, final String key) {
  open('Ouvert', 'open'),
  inPlan('Plan d’apurement', 'in_plan'),
  closed('Clos', 'closed'),
  uncollectible('Irrécouvrable', 'uncollectible');

  bool get isActive => this == open || this == inPlan;

  List<CaseStatus> get transitions => switch (this) {
    open => const [inPlan, closed, uncollectible],
    inPlan => const [open, closed, uncollectible],
    closed || uncollectible => const [],
  };

  static CaseStatus parse(String value) => values.firstWhere(
    (status) => status.key == value,
    orElse: () => throw FormatException('Statut de dossier inconnu : $value'),
  );
}

enum ActType(final String label, final String key, final bool manual) {
  reminder('Relance', 'reminder', true),
  formalNotice('Mise en demeure', 'formal_notice', true),
  call('Appel', 'call', true),
  email('E-mail', 'email', true),
  visit('Visite', 'visit', true),
  paymentPlan('Plan d’apurement', 'payment_plan', true),
  bailiffAction('Action de l’huissier', 'bailiff_action', true),
  note('Note', 'note', true),
  transmission('Transmission du dossier', 'transmission', false),
  revocation('Révocation du lien', 'revocation', false);

  static ActType parse(String value) => values.firstWhere(
    (type) => type.key == value,
    orElse: () => throw FormatException('Type de diligence inconnu : $value'),
  );

  static List<ActType> get manualTypes => [
    for (final type in values)
      if (type.manual) type,
  ];
}

enum DebtTab(final String label, final String key) {
  current('À relancer', 'current'),
  plan('En plan', 'plan'),
  procedure('En procédure', 'procedure'),
  settled('Soldées', 'settled'),
}

enum ReminderOutcome(final String label, final String key, final bool sent) {
  queued('Relance envoyée', 'queued', true),
  alreadyReminded('Déjà relancé aujourd’hui', 'already_reminded', false),
  noAccount(
    'Aucun compte locataire : relance impossible par notification',
    'no_account',
    false,
  ),
  nothingDue('Plus rien à recouvrer', 'nothing_due', false);

  static ReminderOutcome parse(String value) => values.firstWhere(
    (outcome) => outcome.key == value,
    orElse: () => throw FormatException('Résultat de relance inconnu : $value'),
  );
}
