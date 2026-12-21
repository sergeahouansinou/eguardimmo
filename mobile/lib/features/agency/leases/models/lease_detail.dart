import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'lease_enums.dart';
import 'lease_refs.dart';
import 'lease_summary.dart';

DateTime _today(DateTime now) => DateTime(now.year, now.month, now.day);

class const LeaseUnitLine({
  required final String id,
  required final UnitRef unit,
  required final bool isMain,
  required final DateTime validFrom,
  final DateTime? endDate,
}) {
  factory LeaseUnitLine.fromJson(Map<String, Object?> json) => LeaseUnitLine(
    id: Json.string(json, 'id'),
    unit: UnitRef.fromJson(Json.child(json, 'unit')),
    isMain: Json.boolean(json, 'is_main'),
    validFrom: Json.day(json, 'valid_from'),
    endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
  );

  bool isClosed(DateTime now) =>
      endDate != null && endDate!.isBefore(_today(now));

  bool get isOpen => endDate == null;
}

class const Guarantee({required final Money limit, final DateTime? endsOn}) {
  factory Guarantee.fromJson(Map<String, Object?> json) => Guarantee(
    limit: Money.fromJson(json, 'limit'),
    endsOn: json['ends_on'] == null ? null : Json.day(json, 'ends_on'),
  );
}

class const LeasePartyLine({
  required final String id,
  required final PartyRef party,
  required final PartyRole role,
  required final bool jointLiability,
  required final DateTime validFrom,
  final String? guaranteesPartyId,
  final Guarantee? guarantee,
  final DateTime? endDate,
}) {
  factory LeasePartyLine.fromJson(Map<String, Object?> json) {
    final guarantee = Json.childOrNull(json, 'guarantee');
    return LeasePartyLine(
      id: Json.string(json, 'id'),
      party: PartyRef.fromJson(Json.child(json, 'party')),
      role: PartyRole.parse(Json.string(json, 'role')),
      jointLiability: Json.boolean(json, 'joint_liability'),
      guaranteesPartyId: Json.stringOrNull(json, 'guarantees_party_id'),
      guarantee: guarantee == null ? null : Guarantee.fromJson(guarantee),
      validFrom: Json.day(json, 'valid_from'),
      endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
    );
  }

  bool isClosed(DateTime now) =>
      endDate != null && endDate!.isBefore(_today(now));

  bool get isOpen => endDate == null;
}

class const LeaseTerm({
  required final String id,
  required final ComponentRef component,
  required final Money amount,
  required final int vatBp,
  required final bool indexed,
  required final DateTime validFrom,
  required final bool inForce,
  required final TermReason reason,
  final DateTime? endDate,
  final String? replacesId,
}) {
  factory LeaseTerm.fromJson(Map<String, Object?> json) => LeaseTerm(
    id: Json.string(json, 'id'),
    component: ComponentRef.fromJson(Json.child(json, 'component')),
    amount: Money.fromJson(json, 'amount'),
    vatBp: Json.integer(json, 'vat_bp'),
    indexed: Json.boolean(json, 'indexed'),
    validFrom: Json.day(json, 'valid_from'),
    endDate: json['end_date'] == null ? null : Json.day(json, 'end_date'),
    inForce: Json.boolean(json, 'in_force'),
    reason: TermReason.parse(Json.string(json, 'reason')),
    replacesId: Json.stringOrNull(json, 'replaces_id'),
  );

  static List<LeaseTerm> list(Object? raw, String where) => [
    for (final entry in Json.list(raw, where))
      LeaseTerm.fromJson(Json.object(entry, where)),
  ];
}

class const LeaseNotice({
  required final DateTime receivedOn,
  final NoticeGivenBy? givenBy,
  final DateTime? departureOn,
  final String? reason,
}) {
  factory LeaseNotice.fromJson(Map<String, Object?> json) => LeaseNotice(
    receivedOn: Json.day(json, 'received_on'),
    givenBy: json['given_by'] == null
        ? null
        : NoticeGivenBy.parse(Json.string(json, 'given_by')),
    departureOn: json['departure_on'] == null
        ? null
        : Json.day(json, 'departure_on'),
    reason: Json.stringOrNull(json, 'reason'),
  );

  DateTime? get lastDay => departureOn?.subtract(const Duration(days: 1));
}

class const Lease({
  required final LeaseSummary summary,
  required final BillingTiming billingTiming,
  required final int dueDay,
  required final Map<String, Object?> jurisdictionData,
  required final Map<String, Object?> customFields,
  required final List<LeaseUnitLine> units,
  required final List<LeasePartyLine> parties,
  required final List<LeaseTerm> terms,
  final PaymentMethod? paymentMethod,
  final DateTime? signedOn,
  final String? signedFileId,
  final LeaseNotice? notice,
  final String? note,
}) {
  factory Lease.fromJson(Map<String, Object?> json) {
    final notice = Json.childOrNull(json, 'notice');
    return Lease(
      summary: LeaseSummary.fromJson(json),
      billingTiming: BillingTiming.parse(Json.string(json, 'billing_timing')),
      dueDay: Json.integer(json, 'due_day'),
      paymentMethod: json['payment_method'] == null
          ? null
          : PaymentMethod.parse(Json.string(json, 'payment_method')),
      signedOn: json['signed_on'] == null ? null : Json.day(json, 'signed_on'),
      signedFileId: Json.stringOrNull(json, 'signed_file_id'),
      notice: notice == null ? null : LeaseNotice.fromJson(notice),
      jurisdictionData: Json.child(json, 'jurisdiction_data'),
      customFields: Json.child(json, 'custom_fields'),
      note: Json.stringOrNull(json, 'note'),
      units: [
        for (final line in Json.list(json['units'], 'units'))
          LeaseUnitLine.fromJson(Json.object(line, 'lot')),
      ],
      parties: [
        for (final line in Json.list(json['parties'], 'parties'))
          LeasePartyLine.fromJson(Json.object(line, 'partie')),
      ],
      terms: LeaseTerm.list(json['terms'], 'terms'),
    );
  }

  String get id => summary.id;
  String get reference => summary.reference;
  LeaseStatus get status => summary.status;
  LeasePhase get phase => summary.phase;
  int get lockVersion => summary.lockVersion;
  String get currency => summary.currency;
  bool get isArchived => summary.isArchived;

  bool get isDraft => status == LeaseStatus.draft;
  bool get isSigned => status == LeaseStatus.signed;
  bool get isFrozen =>
      status == LeaseStatus.terminated || status == LeaseStatus.cancelled;

  bool get canEditAll => isDraft && !isArchived;
  bool get canEditLight => (isDraft || isSigned) && !isArchived;
  bool get canSign => isDraft && !isArchived;
  bool get canCancel => isDraft && !isArchived;
  bool get canOperate => isSigned && !isArchived && phase != LeasePhase.ended;
  bool get canRenew => canOperate && summary.endDate != null && notice == null;
  bool get canDocuments => isSigned || status == LeaseStatus.terminated;
  bool get canDuplicate => !isArchived;
  bool get canRestore => isArchived;
  bool get canArchive =>
      !isArchived &&
      (isDraft || status == LeaseStatus.cancelled || phase == LeasePhase.ended);

  List<LeaseUnitLine> get openUnits => [
    for (final line in units)
      if (line.isOpen) line,
  ];

  List<LeasePartyLine> get openTenants => [
    for (final line in parties)
      if (line.isOpen && line.role == PartyRole.tenant) line,
  ];

  List<LeaseTerm> get revisableTerms => [
    for (final term in terms)
      if (!term.component.isDeposit) term,
  ];

  LeaseTerm? get deposit => terms
      .where((term) => term.component.isDeposit)
      .cast<LeaseTerm?>()
      .firstOrNull;

  Money? get rent => terms
      .where((term) => term.component.isRent)
      .map((term) => term.amount)
      .cast<Money?>()
      .firstOrNull;
}

class const LeaseView({
  required final Lease lease,
  required final List<LeaseTerm> history,
}) {
  DateTime get nextRevisionOn {
    var reference = lease.summary.startsOn;
    for (final term in history) {
      if (term.reason == TermReason.revision &&
          term.validFrom.isAfter(reference)) {
        reference = term.validFrom;
      }
    }
    return DateTime(reference.year + 1, reference.month, reference.day);
  }
}
