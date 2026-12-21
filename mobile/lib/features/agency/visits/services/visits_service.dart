import '../../../../core/services/api_client.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/visit_draft.dart';
import '../models/visit_event.dart';
import '../models/visit_occurrence.dart';
import '../models/visit_status.dart';

class const VisitsService(final ApiClient _api) {
  static const maxWindowDays = 62;
  static const tooWideCode = 'planning_range_too_wide';

  Future<List<VisitOccurrence>> window(
    String organization, {
    required DateTime from,
    required DateTime to,
    String? propertyId,
  }) async {
    try {
      final body = await _api.get(
        '${_planning(organization)}/events',
        query: {
          'from': Formatters.isoDate(from),
          'to': Formatters.isoDate(to),
          'kind': 'visit',
          'property': ?(propertyId == null ? null : PathIds.uuid(propertyId)),
        },
      );
      return [
        for (final entry in Json.dataList(body, 'visites'))
          VisitOccurrence.fromJson(Json.object(entry, 'visite')),
      ];
    } on ApiException catch (error) {
      final days = _daysBetween(from, to);
      if (error.code != tooWideCode || days < 2) rethrow;
      final middle = DateTime(from.year, from.month, from.day + days ~/ 2);
      return [
        ...await window(
          organization,
          from: from,
          to: middle,
          propertyId: propertyId,
        ),
        ...await window(
          organization,
          from: middle,
          to: to,
          propertyId: propertyId,
        ),
      ];
    }
  }

  Future<VisitEvent> event(String organization, String id) async =>
      VisitEvent.fromJson(
        Json.data(await _api.get(_event(organization, id)), 'visite'),
      );

  Future<VisitEvent> create(String organization, VisitDraft draft) async =>
      VisitEvent.fromJson(
        Json.data(
          await _api.post(
            '${_planning(organization)}/events',
            body: draft.toJson(creation: true),
          ),
          'visite',
        ),
      );

  Future<void> update(
    String organization,
    String id,
    VisitDraft draft, {
    required int lockVersion,
  }) async {
    await _api.patch(
      _event(organization, id),
      body: draft.toJson(lockVersion: lockVersion),
    );
  }

  Future<void> confirm(
    String organization,
    String id, {
    required int lockVersion,
  }) async {
    await _api.patch(
      _event(organization, id),
      body: {
        'lock_version': lockVersion,
        'visit_status': VisitStatus.confirmed.key,
      },
    );
  }

  Future<void> report(
    String organization,
    String id, {
    required int lockVersion,
    required VisitStatus outcome,
    required String? text,
  }) async {
    await _api.patch(
      _event(organization, id),
      body: {
        'lock_version': lockVersion,
        'visit_status': outcome.key,
        'visit_report': text,
      },
    );
  }

  Future<void> cancel(String organization, String id) async {
    await _api.post('${_event(organization, id)}/cancel');
  }

  Future<({String propertyName, String reference})> unit(
    String organization,
    String unitId,
  ) async {
    final unit = Json.data(
      await _api.get(
        '/org/${PathIds.segment(organization)}/units/${PathIds.uuid(unitId)}',
      ),
      'lot',
    );
    return (
      propertyName: Json.string(Json.child(unit, 'property'), 'name'),
      reference: Json.string(unit, 'reference'),
    );
  }

  Future<String> propertyName(
    String organization,
    String propertyId,
  ) async => Json.string(
    Json.data(
      await _api.get(
        '/org/${PathIds.segment(organization)}/properties/${PathIds.uuid(propertyId)}',
      ),
      'bien',
    ),
    'name',
  );

  static int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  String _planning(String organization) =>
      '/org/${PathIds.segment(organization)}/planning';

  String _event(String organization, String id) =>
      '${_planning(organization)}/events/${PathIds.uuid(id)}';
}
