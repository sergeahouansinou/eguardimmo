import '../../../core/models/money.dart';
import '../../../core/utils/json_reader.dart';
import '../maintenance/detail/models/detail_extras.dart';
import '../maintenance/detail/models/invoice.dart';
import '../maintenance/detail/models/visit.dart';
import 'agency_intervention.dart';
import 'intervention_parts.dart';

export '../maintenance/detail/models/detail_extras.dart';
export '../maintenance/detail/models/invoice.dart';
export '../maintenance/detail/models/visit.dart';

enum Responsibility(final String label, final String key) {
  owner('Propriétaire', 'owner'),
  tenant('Locataire', 'tenant'),
  shared('Partagée', 'shared'),
  undetermined('À déterminer', 'undetermined');

  static Responsibility parse(String value) => values.firstWhere(
    (responsibility) => responsibility.key == value,
    orElse: () => throw FormatException('Responsabilité inconnue : $value'),
  );
}

class const InterventionDetail({
  required final AgencyIntervention summary,
  required final String description,
  required final Responsibility responsibility,
  required final int lockVersion,
  required final Money committed,
  required final List<InterventionEvent> events,
  required final List<InterventionQuote> quotes,
  required final List<InterventionApproval> approvals,
  required final List<InterventionFile> files,
  final String? reporterName,
  final String? supplierPartyId,
  final Money? ceiling,
  final DateTime? dueOn,
  final String? declineNote,
  final String? room,
  final String? availability,
  final String? reportedUrgency,
  final String? emergencyReason,
  final String? approvalBasis,
  final String? completionNote,
  final DateTime? completedOn,
  final DateTime? closedAt,
  final DateTime? startedOn,
  final InterventionEquipment? equipment,
  final List<ChecklistItem> checklist = const [],
  final InterventionPlace? place,
  final String? mandateReference,
  final SupplierContact? supplierContact,
  final List<DetailTenant> tenants = const [],
  final List<InterventionVisit> visits = const [],
  final List<InterventionInvoice> invoices = const [],
}) {
  factory InterventionDetail.fromJson(Map<String, Object?> json) {
    final reporter = Json.childOrNull(json, 'reporter');
    final supplier = Json.childOrNull(json, 'supplier');
    final mandate = Json.childOrNull(json, 'mandate');
    final contact = Json.childOrNull(json, 'supplier_contact');
    return InterventionDetail(
      summary: AgencyIntervention.fromJson(json),
      description: Json.string(json, 'description'),
      responsibility: Responsibility.parse(Json.string(json, 'responsibility')),
      lockVersion: Json.integer(json, 'lock_version'),
      committed: _committed(json),
      room: Json.stringOrNull(json, 'room'),
      availability: Json.stringOrNull(json, 'availability'),
      reportedUrgency: Json.stringOrNull(json, 'reported_urgency'),
      emergencyReason: Json.stringOrNull(json, 'emergency_reason'),
      approvalBasis: Json.stringOrNull(json, 'approval_basis'),
      completionNote: Json.stringOrNull(json, 'completion_note'),
      completedOn: json['completed_on'] == null
          ? null
          : Json.day(json, 'completed_on'),
      closedAt: Json.dateOrNull(json, 'closed_at'),
      startedOn: json['started_on'] == null
          ? null
          : Json.day(json, 'started_on'),
      equipment: InterventionEquipment.fromJsonOrNull(json, 'equipment'),
      checklist: _all(json, 'checklist', ChecklistItem.fromJson),
      place: InterventionPlace.fromJsonOrNull(json, 'address'),
      mandateReference: mandate == null
          ? null
          : Json.string(mandate, 'reference'),
      supplierContact: contact == null
          ? null
          : SupplierContact.fromJson(contact),
      tenants: _all(json, 'tenants', DetailTenant.fromJson),
      visits: _all(json, 'visits', InterventionVisit.fromJson),
      invoices: _all(json, 'invoices', InterventionInvoice.fromJson),
      reporterName: reporter == null
          ? null
          : Json.stringOrNull(reporter, 'name'),
      supplierPartyId: supplier == null ? null : Json.string(supplier, 'id'),
      ceiling: Money.fromJsonOrNull(json, 'ceiling_amount'),
      dueOn: json['due_on'] == null ? null : Json.day(json, 'due_on'),
      declineNote: Json.stringOrNull(json, 'decline_note'),
      events: _all(json, 'events', InterventionEvent.fromJson),
      quotes: _all(json, 'quotes', InterventionQuote.fromJson),
      approvals: _all(json, 'approvals', InterventionApproval.fromJson),
      files: _all(json, 'files', InterventionFile.fromJson),
    );
  }

  static List<T> _all<T>(
    Map<String, Object?> json,
    String key,
    T Function(Map<String, Object?> entry) read,
  ) => json[key] == null
      ? <T>[]
      : [
          for (final entry in Json.list(json[key], key))
            read(Json.object(entry, key)),
        ];

  /// Le serveur renvoie `amount: null` tant qu'aucun devis n'est accepté et
  /// qu'aucune estimation n'existe : rien d'engagé.
  static Money _committed(Map<String, Object?> json) {
    final money = Json.child(json, 'committed_amount');
    return Money(
      Json.integerOrNull(money, 'amount') ?? 0,
      Json.string(money, 'currency'),
    );
  }

  String get id => summary.id;

  InterventionStatus get status => summary.status;

  InterventionPriority get priority => summary.priority;

  String get currency => committed.currency;

  bool get hasLiveInvoice => invoices.any((invoice) => !invoice.isCancelled);

  InterventionVisit? get openVisit {
    for (final visit in visits) {
      if (visit.status.isOpen) return visit;
    }
    return null;
  }

  /// Pièces écrites déjà rattachées à une décision : le serveur refuse de les
  /// réutiliser pour une autre.
  List<InterventionFile> get availableProofs {
    final used = {for (final approval in approvals) ?approval.proofFileId};
    return [
      for (final file in files)
        if (file.isProof && !used.contains(file.id)) file,
    ];
  }
}

class const Supplier({
  required final String partyId,
  required final String name,
  required final bool preferred,
}) {
  factory Supplier.fromJson(Map<String, Object?> json) {
    final party = Json.child(json, 'party');
    return Supplier(
      partyId: Json.string(party, 'id'),
      name: Json.stringOrNull(party, 'name') ?? 'Prestataire sans nom',
      preferred: Json.boolean(json, 'preferred'),
    );
  }
}
