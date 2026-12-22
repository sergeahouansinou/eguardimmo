import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';

enum ParkState(final String label) {
  upToDate('loué, à jour'),
  expected('loyer attendu'),
  late('loyer en retard'),
}

class const ParkCell({
  required final String name,
  required final ParkState state,
}) {
  factory ParkCell.fromJson(Map<String, Object?> json) {
    final unit = Json.child(json, 'unit');
    final property = Json.childOrNull(unit, 'property');
    final reference = Json.string(unit, 'reference');
    final propertyName = property == null
        ? null
        : Json.stringOrNull(property, 'name');
    return ParkCell(
      name: propertyName == null ? reference : '$propertyName · $reference',
      state: switch (Json.string(json, 'state')) {
        'debt' => ParkState.late,
        'up_to_date' => ParkState.upToDate,
        _ => ParkState.expected,
      },
    );
  }
}

class const ParkHealth({
  required final int units,
  required final int rented,
  required final int vacant,
  required final int underMandate,
  required final int inDebt,
  required final int onNotice,
  required final int mandatesToRenew,
  final List<ParkCell> cells = const [],
}) {
  factory ParkHealth.fromJson(Map<String, Object?> json) {
    final units = Json.child(Json.child(json, 'kpis'), 'units');
    final counts = Json.child(json, 'counts');
    return ParkHealth(
      cells: [
        for (final row in Json.list(json['data'], 'parc'))
          ParkCell.fromJson(Json.object(row, 'bien')),
      ],
      units: Json.integer(units, 'total'),
      rented: Json.integer(units, 'rented'),
      vacant: Json.integer(units, 'vacant'),
      underMandate: Json.integer(units, 'under_mandate'),
      inDebt: Json.integer(counts, 'debt'),
      onNotice: Json.integer(counts, 'notice'),
      mandatesToRenew: Json.integer(counts, 'mandate_renewal'),
    );
  }

  /// Taux d'occupation en dixièmes de point, calculé en entiers.
  String? get occupationText {
    if (units == 0) return null;
    final tenths = (units - vacant) * 1000 ~/ units;
    return '${tenths ~/ 10},${tenths % 10} %';
  }
}

class const LandlordCounters({
  required final int leasesEnding,
  required final int vacantUnits,
  required final int openInterventions,
  required final int certificatesToRenew,
}) {
  factory LandlordCounters.fromJson(Map<String, Object?> json) =>
      LandlordCounters(
        leasesEnding: Json.integer(json, 'leases_ending'),
        vacantUnits: Json.integer(json, 'vacant_units'),
        openInterventions: Json.integer(json, 'open_interventions'),
        certificatesToRenew: Json.integer(json, 'certificates_to_renew'),
      );
}

class const MonthSpend({
  required final Money revenue,
  required final Money expenses,
  required final Money net,
}) {
  factory MonthSpend.fromJson(Map<String, Object?> json) {
    final totals = Json.child(json, 'totals');
    return MonthSpend(
      revenue: Money.fromJson(totals, 'revenue'),
      expenses: Money.fromJson(totals, 'expenses'),
      net: Money.fromJson(totals, 'net_before_financing'),
    );
  }
}

class const WeekEvent({
  required final String eventId,
  required final String kind,
  required final String title,
  required final String day,
  final DateTime? startsAt,
  final String? place,
}) {
  factory WeekEvent.fromJson(Map<String, Object?> json) {
    final property = Json.childOrNull(json, 'property');
    final unit = Json.childOrNull(json, 'unit');
    final place = [
      ?(property == null ? null : Json.stringOrNull(property, 'name')),
      ?(unit == null ? null : Json.stringOrNull(unit, 'reference')),
    ].join(' · ');
    return WeekEvent(
      eventId: Json.string(json, 'event_id'),
      kind: Json.string(json, 'kind'),
      title: Json.string(json, 'title'),
      day: Json.string(json, 'occurrence_on'),
      startsAt: Json.dateOrNull(json, 'starts_at'),
      place: place.isEmpty ? null : place,
    );
  }

  String get kindLabel => switch (kind) {
    'visit' => 'Visite',
    'appointment' => 'Rendez-vous',
    'deadline' => 'Échéance',
    'reminder' => 'Rappel',
    _ => 'Événement',
  };
}

class const LiveEntry({
  required final String id,
  required final String label,
  required final DateTime occurredAt,
  final String? actor,
}) {
  factory LiveEntry.fromJson(Map<String, Object?> json) => LiveEntry(
    id: Json.string(json, 'id'),
    label: Json.string(json, 'label'),
    occurredAt: Json.date(json, 'occurred_at'),
    actor: Json.stringOrNull(Json.childOrNull(json, 'actor') ?? {}, 'name'),
  );
}

class const MessagingUnread({
  required final int internal,
  required final int tenant,
  required final int owner,
}) {
  factory MessagingUnread.fromJson(Map<String, Object?> json) =>
      MessagingUnread(
        internal: Json.integer(json, 'internal'),
        tenant: Json.integer(json, 'tenant'),
        owner: Json.integer(json, 'owner'),
      );

  int get total => internal + tenant + owner;
}
