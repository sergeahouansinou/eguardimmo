import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import '../../forms/number_input.dart';
import '../../shared/lookup_models.dart';
import 'lease_availability.dart';
import 'lease_draft.dart';
import 'lease_enums.dart';
import 'lease_regime.dart';
import 'lease_regime_text.dart';

final _shortDate = DateFormat('d MMM yyyy', Formatters.locale);

String formatLeaseDay(DateTime day) => _shortDate.format(day);

enum CheckState() {
  ok,
  ko,
  pending,
}

class const CreationCheck(
  final String label,
  final CheckState state, {
  final String? detail,
}) {}

extension UnitOptionText on UnitOption {
  String get name {
    final type = typeLabel;
    return type == null || type.isEmpty ? reference : '$type $reference';
  }
}

/// Saisie de l'assistant de création : le serveur reste l'autorité, ces
/// contrôles évitent seulement un aller-retour inutile.
class LeaseCreateForm() {
  static const defaultDueDay = '5';
  static const unitMissing =
      'Veuillez sélectionner le logement concerné par ce bail.';
  static const regimeMissing = 'Veuillez choisir le type de bail.';
  static const tenantMissing = 'Veuillez sélectionner un locataire.';
  static const rentMissing = 'Veuillez renseigner le montant du loyer.';
  static const durationMissing = 'Veuillez renseigner la durée du bail.';
  static const guaranteeMissing =
      'Veuillez renseigner le plafond de garantie du garant.';
  static const dueDayMessage = 'Le jour d’échéance doit être entre 1 et 28.';
  static const checksFailed =
      'Corrigez les contrôles en erreur avant de créer le contrat.';

  UnitOption? unit;
  Regime? regime;
  PartyOption? tenant;
  List<PartyOption> coTenants = [];
  PartyOption? guarantor;
  String guaranteeLimit = '';
  DateTime? startsOn;
  String duration = '';
  String rent = '';
  String charges = '';
  String deposit = '';
  String dueDay = defaultDueDay;
  BillingTiming billing = BillingTiming.advance;
  Periodicity periodicity = Periodicity.monthly;
  PaymentMethod? payment = PaymentMethod.directDebit;
  bool tacit = true;
  String note = '';
  bool details = false;
  Map<String, Object?> customFields = {};

  LeaseCreateForm copy() => LeaseCreateForm()
    ..unit = unit
    ..regime = regime
    ..tenant = tenant
    ..coTenants = [...coTenants]
    ..guarantor = guarantor
    ..guaranteeLimit = guaranteeLimit
    ..startsOn = startsOn
    ..duration = duration
    ..rent = rent
    ..charges = charges
    ..deposit = deposit
    ..dueDay = dueDay
    ..billing = billing
    ..periodicity = periodicity
    ..payment = payment
    ..tacit = tacit
    ..note = note
    ..details = details
    ..customFields = {...customFields};

  void restore(LeaseCreateForm other) {
    regime = other.regime;
    tenant = other.tenant;
    coTenants = [...other.coTenants];
    guarantor = other.guarantor;
    guaranteeLimit = other.guaranteeLimit;
    startsOn = other.startsOn;
    duration = other.duration;
    rent = other.rent;
    charges = other.charges;
    deposit = other.deposit;
    dueDay = other.dueDay;
    billing = other.billing;
    periodicity = other.periodicity;
    payment = other.payment;
    tacit = other.tacit;
    note = other.note;
    details = other.details;
    customFields = {...other.customFields};
  }

  String get currency => regime?.currency ?? 'EUR';

  int get decimals => Formatters.decimalsFor(currency);

  int? minor(String text) => NumberInput.minor(text, decimals: decimals);

  int get rentMinor => minor(rent) ?? 0;

  int get chargesMinor => minor(charges) ?? 0;

  int get depositMinor => minor(deposit) ?? 0;

  int? get durationMonths => NumberInput.integer(duration);

  int? get dueDayNumber => NumberInput.integer(dueDay);

  String money(int minor) => Formatters.money(minor, currency: currency);

  bool get tacitLocked => regime != null && !regime!.allowsTacitRenewal;

  String? get depositCapText {
    final cap = regime?.defaults.depositCapMonths;
    if (regime == null) return null;
    if (cap == null) return 'Aucun plafond légal';
    if (cap == 0) return 'Dépôt interdit pour ce régime';
    return 'Plafond : ${money(cap * rentMinor)}';
  }

  String? get depositError {
    final cap = regime?.defaults.depositCapMonths;
    if (cap == null || depositMinor <= 0) return null;
    if (cap == 0) {
      return 'Aucun dépôt autorisé pour ${regime!.definite}.';
    }
    if (depositMinor > cap * rentMinor) {
      return 'Dépôt maximal : $cap mois de loyer hors charges '
          '(${money(cap * rentMinor)}).';
    }
    return null;
  }

  bool get dueDayValid {
    final day = dueDayNumber;
    return day != null && day >= 1 && day <= 28;
  }

  bool get dueDayOutOfRange => dueDay.isNotEmpty && !dueDayValid;

  String? _amountFormat(String text) {
    if (text.trim().isEmpty || minor(text) != null) return null;
    return decimals == 0
        ? 'Saisissez un montant entier.'
        : 'Saisissez un montant valide (au plus $decimals décimales).';
  }

  String? validateUnit() {
    if (unit == null) return unitMissing;
    if (regime == null) return regimeMissing;
    return null;
  }

  String? validateTenant() {
    if (tenant == null) return tenantMissing;
    if (guarantor != null) {
      final limit = minor(guaranteeLimit);
      if (limit == null || limit < 1) return guaranteeMissing;
    }
    return null;
  }

  String? validateTerms() {
    final format = _amountFormat(rent);
    if (format != null) return format;
    if (rentMinor <= 0) return rentMissing;
    final months = durationMonths;
    if (months == null || months < 1) return durationMissing;
    final bounds = regime?.defaults;
    if (bounds != null) {
      final maximum = bounds.maximumDurationMonths;
      if (months < bounds.minimumDurationMonths ||
          (maximum != null && months > maximum)) {
        return maximum == null
            ? 'Durée minimale pour ce type de bail : '
                  '${bounds.minimumDurationMonths} mois.'
            : 'Durée admise pour ce type de bail : de '
                  '${bounds.minimumDurationMonths} à $maximum mois.';
      }
    }
    final amounts = _amountFormat(charges) ?? _amountFormat(deposit);
    if (amounts != null) return amounts;
    final deposited = depositError;
    if (deposited != null) return deposited;
    if (!dueDayValid) return dueDayMessage;
    final start = startsOn;
    if (start == null || start.year < 2000 || start.year > 2100) {
      return 'La date de prise d’effet doit être comprise entre 2000 et 2100.';
    }
    return null;
  }

  String? validateStep(int step) => switch (step) {
    0 => validateUnit(),
    1 => validateTenant(),
    2 => validateTerms(),
    _ => null,
  };

  List<CreationCheck> checks(UnitAvailability availability) => [
    CreationCheck(
      'Logement libre sur toute la période du bail',
      switch (availability.phase) {
        AvailabilityPhase.free => CheckState.ok,
        AvailabilityPhase.busy => CheckState.ko,
        _ => CheckState.pending,
      },
      detail: switch (availability.phase) {
        AvailabilityPhase.busy =>
          'Occupé par ${availability.conflict!.reference}.',
        AvailabilityPhase.unknown => 'Disponibilité non vérifiable : le serveur contrôlera à la signature.',
        _ => null,
      },
    ),
    CreationCheck(
      'Un locataire principal est désigné',
      tenant == null ? CheckState.ko : CheckState.ok,
    ),
    CreationCheck(
      'Un loyer est renseigné',
      rentMinor > 0 ? CheckState.ok : CheckState.ko,
    ),
    CreationCheck(
      'Dépôt de garantie conforme au plafond du régime',
      depositError == null ? CheckState.ok : CheckState.ko,
    ),
    CreationCheck(
      'Échéance entre le 1er et le 28 du mois',
      dueDayValid ? CheckState.ok : CheckState.ko,
    ),
  ];

  List<(String, String)> summary() {
    final start = startsOn;
    final person = tenant == null
        ? '—'
        : '${tenant!.name}${coTenants.isEmpty ? '' : ' + ${coTenants.length}'}';
    return [
      ('Type de bail', regime?.title ?? '—'),
      (
        'Logement',
        unit == null ? '—' : '${unit!.name} · ${unit!.propertyName}',
      ),
      ('Locataire', person),
      ('Prise d’effet', start == null ? '—' : formatLeaseDay(start)),
      ('Durée', '${durationMonths ?? 0} mois'),
      ('Loyer + charges', '${money(rentMinor)} + ${money(chargesMinor)}'),
      ('Dépôt de garantie', money(depositMinor)),
      ('Échéance', 'Le $dueDay · ${periodicity.label.toLowerCase()}'),
    ];
  }

  LeaseDraft toDraft({
    required TermOption rentTerm,
    TermOption? chargesTerm,
    TermOption? depositTerm,
  }) {
    final draft = LeaseDraft()
      ..regime = regime
      ..units = [DraftUnit(unit: unit!, isMain: true)]
      ..startsOn = startsOn
      ..durationText = duration
      ..tacitRenewal = tacit
      ..dueDayText = dueDay
      ..periodicity = periodicity
      ..billingTiming = billing
      ..paymentMethod = payment
      ..customFields = {...customFields}
      ..note = note
      ..parties = [
        for (final person in [tenant!, ...coTenants])
          DraftParty(
            party: person,
            role: PartyRole.tenant,
            jointLiability: true,
          ),
        if (guarantor != null)
          DraftParty(
            party: guarantor!,
            role: PartyRole.guarantor,
            guaranteesPartyId: tenant!.id,
            limitText: guaranteeLimit,
          ),
      ]
      ..terms = [
        DraftTerm(term: rentTerm, amountText: rent),
        if (chargesMinor > 0 && chargesTerm != null)
          DraftTerm(term: chargesTerm, amountText: charges),
        if (depositMinor > 0 && depositTerm != null)
          DraftTerm(term: depositTerm, amountText: deposit),
      ];
    return draft;
  }
}
