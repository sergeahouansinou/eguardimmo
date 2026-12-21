import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/event_detail.dart';
import '../models/planning_event.dart';
import '../models/planning_member.dart';
import '../services/planning_lookup_service.dart';
import '../services/planning_service.dart';

class EventViewModel(
  final PlanningService _service,
  final PlanningLookupService _lookup,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<EventDetail> with IdempotentWrites<EventDetail> {
  @override
  Future<EventDetail> fetch() async {
    final event = await _service.event(organization, id);
    final (memberNames, contactNames, property, unit) = await (
      _memberNames(event),
      _contactNames(event),
      _optional('bien', () async {
        final id = event.propertyId;
        return id == null
            ? null
            : (await _lookup.property(organization, id)).name;
      }),
      _optional('lot', () async {
        final id = event.unitId;
        return id == null
            ? null
            : (await _lookup.unit(organization, id)).reference;
      }),
    ).wait;
    return EventDetail(
      event: event,
      attendees: [
        for (final attendee in event.attendees)
          AttendeeLabel(
            attendee: attendee,
            name: attendee.userId == null
                ? contactNames[attendee.partyId]
                : memberNames[attendee.userId],
          ),
      ],
      propertyName: property,
      unitReference: unit,
    );
  }

  Future<WriteResult> cancel() async {
    final result = await write('cancel', (_) async {
      await _service.cancelEvent(organization, id);
    });
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }

  Future<Map<String, String>> _memberNames(PlanningEvent event) async {
    if (!event.attendees.any((a) => a.userId != null)) return const {};
    final members =
        await _optional<List<PlanningMember>>(
          'membres',
          () => _lookup.members(organization),
        ) ??
        const [];
    return {for (final member in members) ?member.userId: member.name};
  }

  Future<Map<String, String>> _contactNames(PlanningEvent event) async {
    final names = <String, String>{};
    await Future.wait([
      for (final attendee in event.attendees)
        if (attendee.partyId case final partyId?)
          _optional<void>('contact', () async {
            names[partyId] = (await _lookup.contact(
              organization,
              partyId,
            )).name;
          }),
    ]);
    return names;
  }

  Future<T?> _optional<T>(String what, Future<T?> Function() read) async {
    try {
      return await read();
    } on Exception catch (error) {
      logger.warning('Lecture facultative impossible : $what', error: error);
      return null;
    }
  }
}
