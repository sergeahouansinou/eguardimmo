import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/planning_drafts.dart';
import '../models/planning_event.dart';
import '../models/planning_lookups.dart';
import '../models/planning_member.dart';
import '../models/planning_parts.dart';
import '../services/planning_lookup_service.dart';
import '../services/planning_service.dart';

class EventFormViewModel(
  final PlanningService _service,
  final PlanningLookupService _lookup,
  final String organization, {
  final PlanningEvent? initial,
  super.logger,
}) extends AsyncViewModel<PlanningLookups>
    with IdempotentWrites<PlanningLookups> {
  final Map<String, String> _contactNames = {};

  Map<String, String> get contactNames => Map.unmodifiable(_contactNames);

  @override
  Future<PlanningLookups> fetch() async {
    late final List<PlanningMember> members;
    late final List<NamedRef> properties;
    await Future.wait([
      _lookup.members(organization).then((value) => members = value),
      _lookup.properties(organization).then((value) => properties = value),
      _loadInitialContacts(),
    ]);
    return PlanningLookups(members: members, properties: properties);
  }

  Future<List<PlanningContact>> searchContacts(String query) =>
      _lookup.contacts(organization, query: query);

  Future<List<PlanningUnit>> unitsOf(String propertyId) =>
      _lookup.units(organization, propertyId);

  void rememberContact(PlanningContact contact) =>
      _contactNames[contact.id] = contact.name;

  Future<WriteResult> save(EventDraft draft) {
    final current = initial;
    return write(
      '${current?.id}|${current?.lockVersion}|${draft.fingerprint}',
      (_) async {
        if (current == null) {
          await _service.createEvent(organization, draft);
        } else {
          await _service.updateEvent(
            organization,
            current.id,
            draft,
            lockVersion: current.lockVersion,
          );
        }
      },
    );
  }

  Future<void> _loadInitialContacts() async {
    final parties = <String>[
      for (final attendee in initial?.attendees ?? const <EventAttendee>[])
        ?attendee.partyId,
    ];
    final contacts = await Future.wait([
      for (final id in parties) _lookup.contact(organization, id),
    ]);
    contacts.forEach(rememberContact);
  }
}
