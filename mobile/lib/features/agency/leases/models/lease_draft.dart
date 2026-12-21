import '../../../../core/utils/formatters.dart';
import '../../forms/date_field.dart';
import '../../forms/number_input.dart';
import '../../shared/lookup_models.dart';
import 'lease_detail.dart';
import 'lease_enums.dart';
import 'lease_regime.dart';

class DraftUnit({required var UnitOption unit, var bool isMain = false});

class DraftParty({
  required var PartyOption party,
  required var PartyRole role,
  var bool jointLiability = false,
  var String? guaranteesPartyId,
  var String limitText = '',
  var DateTime? guaranteeEndsOn,
});

class DraftTerm({
  required var TermOption term,
  var String amountText = '',
  var int vatBp = 0,
  var bool indexed = false,
  var DateTime? validFrom,
});

typedef DraftErrors = Map<String, List<String>>;

class LeaseDraft() {
  static const maxDurationMonths = 1200;
  static final RegExp _quarter = RegExp(r'^\d{4}-T[1-4]$');

  String? leaseId;
  int? lockVersion;
  bool signed = false;
  Regime? regime;
  List<DraftUnit> units = [];
  List<DraftParty> parties = [];
  List<DraftTerm> terms = [];
  DateTime? startsOn;
  String durationText = '';
  bool tacitRenewal = true;
  String dueDayText = '5';
  Periodicity periodicity = Periodicity.monthly;
  BillingTiming billingTiming = BillingTiming.advance;
  PaymentMethod? paymentMethod;
  Map<String, Object?> jurisdictionData = {};
  Map<String, Object?> customFields = {};
  String note = '';

  bool get isEdit => leaseId != null;

  DraftUnit? get mainUnit => units.where((u) => u.isMain).firstOrNull;

  List<DraftParty> get tenants => [
    for (final party in parties)
      if (party.role == PartyRole.tenant) party,
  ];

  int get decimals => Formatters.decimalsFor(regime?.currency ?? 'EUR');

  static LeaseDraft fromLease(Lease lease) {
    final draft = LeaseDraft()
      ..leaseId = lease.id
      ..lockVersion = lease.lockVersion
      ..signed = lease.isSigned
      ..startsOn = lease.summary.startsOn
      ..durationText = '${lease.summary.durationMonths}'
      ..tacitRenewal = lease.summary.tacitRenewal
      ..dueDayText = '${lease.dueDay}'
      ..periodicity = lease.summary.periodicity
      ..billingTiming = lease.billingTiming
      ..paymentMethod = lease.paymentMethod
      ..jurisdictionData = {...lease.jurisdictionData}
      ..customFields = {...lease.customFields}
      ..note = lease.note ?? '';
    final decimals = Formatters.decimalsFor(lease.currency);
    draft.units = [
      for (final line in lease.openUnits)
        DraftUnit(
          unit: UnitOption(
            id: line.unit.id,
            reference: line.unit.reference ?? '',
            propertyId: line.unit.propertyId ?? '',
            propertyName: line.unit.propertyName ?? '',
          ),
          isMain: line.isMain,
        ),
    ];
    draft.parties = [
      for (final line in lease.parties)
        if (line.isOpen)
          DraftParty(
            party: PartyOption(
              id: line.party.id,
              name: line.party.label,
              kind: line.party.kind,
            ),
            role: line.role,
            jointLiability: line.jointLiability,
            guaranteesPartyId: line.guaranteesPartyId,
            limitText: line.guarantee == null
                ? ''
                : NumberInput.minorToText(
                    line.guarantee!.limit.minor,
                    decimals: decimals,
                  ),
            guaranteeEndsOn: line.guarantee?.endsOn,
          ),
    ];
    draft.terms = [
      for (final term in lease.terms)
        DraftTerm(
          term: TermOption(
            id: term.component.id,
            key: term.component.key ?? '',
            label: term.component.name,
            semanticKey: term.component.semanticKey,
          ),
          amountText: NumberInput.minorToText(
            term.amount.minor,
            decimals: decimals,
          ),
          vatBp: term.vatBp,
          indexed: term.indexed,
          validFrom: term.validFrom,
        ),
    ];
    return draft;
  }

  void chooseRegime(Regime? next) {
    regime = next;
    if (next == null) return;
    final allowed = {for (final field in next.fields) field.key};
    jurisdictionData.removeWhere((key, _) => !allowed.contains(key));
    if (!isEdit) {
      durationText = '${next.defaults.durationMonths}';
      tacitRenewal = next.defaults.tacitRenewal;
    }
  }

  int? get durationMonths => NumberInput.integer(durationText);

  int? get dueDay => NumberInput.integer(dueDayText);

  int? _minor(String text) => NumberInput.minor(text, decimals: decimals);

  Map<String, Object?> _partyBody(DraftParty party) => {
    'party_id': party.party.id,
    'role': party.role.key,
    'joint_liability': party.jointLiability,
    if (party.role == PartyRole.guarantor) ...{
      'guarantees_party_id': party.guaranteesPartyId,
      'guarantee_limit_amount': _minor(party.limitText),
      'guarantee_ends_on': party.guaranteeEndsOn == null
          ? null
          : isoDay(party.guaranteeEndsOn!),
    },
  };

  Map<String, Object?> _termBody(DraftTerm term) => {
    'component_term_id': term.term.id,
    'amount': _minor(term.amountText),
    'vat_bp': term.vatBp,
    'indexed': term.indexed,
    if (term.validFrom != null && term.validFrom != startsOn)
      'valid_from': isoDay(term.validFrom!),
  };

  Map<String, Object?> _jurisdictionBody() => {
    for (final entry in jurisdictionData.entries)
      if (entry.value != null && entry.value != '') entry.key: entry.value,
  };

  Map<String, Object?> createBody() => {
    'jurisdiction': regime!.jurisdiction,
    'regime_key': regime!.key,
    'starts_on': isoDay(startsOn!),
    'duration_months': ?durationMonths,
    'tacit_renewal': tacitRenewal,
    'due_day': dueDay,
    'periodicity': periodicity.key,
    'billing_timing': billingTiming.key,
    'payment_method': paymentMethod?.key,
    'jurisdiction_data': _jurisdictionBody(),
    'custom_fields': customFields,
    'note': note.trim().isEmpty ? null : note.trim(),
    'units': [
      for (final unit in units)
        {'unit_id': unit.unit.id, 'is_main': unit.isMain},
    ],
    'parties': [for (final party in parties) _partyBody(party)],
    'terms': [for (final term in terms) _termBody(term)],
  };

  Map<String, Object?> updateBody() => {
    ...createBody(),
    'lock_version': lockVersion,
  };

  Map<String, Object?> lightBody() => {
    'lock_version': lockVersion,
    'note': note.trim().isEmpty ? null : note.trim(),
    'payment_method': paymentMethod?.key,
    'custom_fields': customFields,
  };

  DraftErrors validate() {
    final errors = <String, List<String>>{};
    void fail(String key, String message) =>
        errors.putIfAbsent(key, () => []).add(message);
    final regime = this.regime;
    if (units.isEmpty || mainUnit == null) {
      fail('units', 'Choisissez le lot principal du bail.');
    }
    if (regime == null) {
      fail('regime_key', 'Choisissez le régime du bail.');
      return errors;
    }
    _validateConditions(regime, fail);
    _validateParties(fail);
    _validateTerms(regime, fail);
    return errors;
  }

  void _validateConditions(
    Regime regime,
    void Function(String key, String message) fail,
  ) {
    final start = startsOn;
    if (start == null) {
      fail('starts_on', 'Indiquez la date de début.');
    } else if (start.year < 2000 || start.year > 2100) {
      fail(
        'starts_on',
        'La date de début doit être comprise entre 2000 et 2100.',
      );
    }
    final months = durationMonths;
    if (durationText.trim().isNotEmpty) {
      final defaults = regime.defaults;
      final maximum = defaults.maximumDurationMonths ?? maxDurationMonths;
      if (months == null || months < 1) {
        fail('duration_months', 'Indiquez une durée en mois.');
      } else if (months < defaults.minimumDurationMonths || months > maximum) {
        fail(
          'duration_months',
          'Durée admise pour ce régime : de ${defaults.minimumDurationMonths} à $maximum mois.',
        );
      }
    }
    final day = dueDay;
    if (day == null || day < 1 || day > 28) {
      fail('due_day', 'Le jour d’échéance doit être compris entre 1 et 28.');
    }
    final quarter = jurisdictionData['irl_reference_quarter'];
    if (quarter is String &&
        quarter.isNotEmpty &&
        !_quarter.hasMatch(quarter)) {
      fail(
        'jurisdiction_data.irl_reference_quarter',
        'Format attendu : 2025-T4.',
      );
    }
  }

  void _validateParties(void Function(String key, String message) fail) {
    final seen = <String>{};
    final tenantIds = {for (final tenant in tenants) tenant.party.id};
    for (var i = 0; i < parties.length; i++) {
      final party = parties[i];
      if (!seen.add('${party.party.id}|${party.role.key}')) {
        fail('parties.$i.party_id', 'Ce contact est déjà ajouté avec ce rôle.');
      }
      if (party.role != PartyRole.guarantor) continue;
      final guaranteed = party.guaranteesPartyId;
      if (guaranteed == null || !tenantIds.contains(guaranteed)) {
        fail(
          'parties.$i.guarantees_party_id',
          'Choisissez le locataire garanti.',
        );
      }
      final limit = _minor(party.limitText);
      if (limit == null || limit < 1) {
        fail(
          'parties.$i.guarantee_limit_amount',
          'Indiquez le plafond de la garantie.',
        );
      }
      final end = party.guaranteeEndsOn;
      final start = startsOn;
      if (end != null && start != null && !end.isAfter(start)) {
        fail(
          'parties.$i.guarantee_ends_on',
          'La fin de la garantie doit suivre le début du bail.',
        );
      }
    }
  }

  void _validateTerms(
    Regime regime,
    void Function(String key, String message) fail,
  ) {
    int? rent;
    int? deposit;
    for (var i = 0; i < terms.length; i++) {
      final term = terms[i];
      final amount = _minor(term.amountText);
      if (amount == null) {
        fail(
          'terms.$i.amount',
          decimals == 0
              ? 'Saisissez un montant entier.'
              : 'Saisissez un montant (au plus $decimals décimales).',
        );
        continue;
      }
      if (term.term.isRent) rent = (rent ?? 0) + amount;
      if (term.term.isDeposit) deposit = (deposit ?? 0) + amount;
    }
    final cap = regime.defaults.depositCapMonths;
    if (deposit == null || deposit == 0 || cap == null) return;
    final index = terms.indexWhere((t) => t.term.isDeposit);
    if (cap == 0) {
      fail(
        'terms.$index.amount',
        'Le dépôt de garantie est interdit pour ce régime.',
      );
    } else if (rent != null && deposit > rent * cap) {
      fail(
        'terms.$index.amount',
        'Le dépôt ne peut pas dépasser $cap mois de loyer.',
      );
    }
  }
}
