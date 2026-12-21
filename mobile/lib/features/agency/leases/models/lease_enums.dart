import '../../../../core/widgets/status_pill.dart';

T _parse<T>(
  List<T> values,
  String Function(T value) key,
  String text,
  String what,
) {
  for (final value in values) {
    if (key(value) == text) return value;
  }
  throw FormatException('$what inconnu : $text');
}

enum LeaseStatus(final String key) {
  draft('draft'),
  signed('signed'),
  terminated('terminated'),
  cancelled('cancelled');

  static LeaseStatus parse(String text) =>
      _parse(values, (e) => e.key, text, 'Statut de bail');
}

enum LeasePhase(final String key, final String label, final PillTone tone) {
  draft('draft', 'Brouillon', PillTone.neutral),
  upcoming('upcoming', 'À venir', PillTone.info),
  running('running', 'En cours', PillTone.success),
  notice('notice', 'Congé donné', PillTone.warning),
  ended('ended', 'Terminé', PillTone.neutral);

  static LeasePhase parse(String text) =>
      _parse(values, (e) => e.key, text, 'Phase de bail');
}

enum Periodicity(final String key, final String label) {
  monthly('monthly', 'Mensuelle'),
  quarterly('quarterly', 'Trimestrielle'),
  semiannual('semiannual', 'Semestrielle'),
  annual('annual', 'Annuelle');

  static Periodicity parse(String text) =>
      _parse(values, (e) => e.key, text, 'Périodicité');
}

enum BillingTiming(final String key, final String label) {
  advance('advance', 'À échoir (payé d’avance)'),
  arrears('arrears', 'Échu (payé en fin de période)');

  static BillingTiming parse(String text) =>
      _parse(values, (e) => e.key, text, 'Terme de paiement');
}

enum PaymentMethod(final String key, final String label) {
  transfer('transfer', 'Virement'),
  directDebit('direct_debit', 'Prélèvement'),
  card('card', 'Carte bancaire'),
  cheque('cheque', 'Chèque'),
  cash('cash', 'Espèces');

  static PaymentMethod parse(String text) =>
      _parse(values, (e) => e.key, text, 'Mode de paiement');
}

enum PartyRole(final String key, final String label, final String plural) {
  tenant('tenant', 'Locataire', 'Locataires'),
  guarantor('guarantor', 'Garant', 'Garants'),
  occupant('occupant', 'Occupant', 'Occupants');

  static PartyRole parse(String text) =>
      _parse(values, (e) => e.key, text, 'Rôle');
}

enum TermReason(final String key, final String label) {
  initial('initial', 'Montant initial'),
  revision('revision', 'Révision du loyer'),
  amendment('amendment', 'Avenant'),
  renewal('renewal', 'Renouvellement'),
  correction('correction', 'Correction');

  static TermReason parse(String text) =>
      _parse(values, (e) => e.key, text, 'Motif de changement');
}

enum NoticeGivenBy(final String key, final String label) {
  tenant('tenant', 'Le locataire'),
  landlord('landlord', 'Le bailleur');

  static NoticeGivenBy parse(String text) =>
      _parse(values, (e) => e.key, text, 'Auteur du congé');
}

enum DocumentKind(final String key, final String label) {
  amendment('amendment', 'Avenant'),
  diagnostic('diagnostic', 'Diagnostic'),
  letter('letter', 'Courrier'),
  attestation('attestation', 'Attestation'),
  other('other', 'Autre pièce');

  static DocumentKind parse(String text) =>
      _parse(values, (e) => e.key, text, 'Type de pièce');
}

enum NoticeRequestStatus(
  final String key,
  final String label,
  final PillTone tone,
) {
  submitted('submitted', 'À traiter', PillTone.warning),
  acknowledged('acknowledged', 'Réception accusée', PillTone.info),
  withdrawn('withdrawn', 'Retirée', PillTone.neutral),
  closed('closed', 'Clôturée', PillTone.neutral);

  static NoticeRequestStatus parse(String text) =>
      _parse(values, (e) => e.key, text, 'Statut de demande de congé');
}

enum InsuranceStatus(
  final String key,
  final String label,
  final PillTone tone,
) {
  pending('pending', 'À examiner', PillTone.warning),
  accepted('accepted', 'Acceptée', PillTone.success),
  rejected('rejected', 'Refusée', PillTone.danger),
  withdrawn('withdrawn', 'Retirée', PillTone.neutral);

  static InsuranceStatus parse(String text) =>
      _parse(values, (e) => e.key, text, 'Statut d’attestation');
}

enum InsuranceRejection(final String key, final String label) {
  unreadable('unreadable', 'Document illisible'),
  wrongPerson('wrong_person', 'Établie pour une autre personne'),
  wrongAddress('wrong_address', 'Établie pour une autre adresse'),
  expired('expired', 'Attestation échue'),
  missingRentalRisks('missing_rental_risks', 'Risques locatifs non couverts'),
  other('other', 'Autre motif');

  static InsuranceRejection parse(String text) =>
      _parse(values, (e) => e.key, text, 'Motif de refus');
}

enum CoverageState(final String key, final String label, final PillTone tone) {
  valid('valid', 'Couverture valide', PillTone.success),
  expiring('expiring', 'Couverture bientôt échue', PillTone.warning),
  missing('missing', 'Aucune couverture', PillTone.danger);

  static CoverageState parse(String text) =>
      _parse(values, (e) => e.key, text, 'État de couverture');
}

abstract final class NoticeReasons() {
  static const labels = {
    'standard': 'Préavis standard',
    'first_employment': 'Premier emploi',
    'transfer': 'Mutation professionnelle',
    'job_loss': 'Perte d’emploi',
    'new_job_after_loss': 'Nouvel emploi après une perte d’emploi',
    'health': 'Raison de santé',
    'minimum_income': 'Bénéficiaire du RSA ou de minima sociaux',
    'social_housing': 'Attribution d’un logement social',
  };

  static String label(String key) => labels[key] ?? key;
}
