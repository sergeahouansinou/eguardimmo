import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../forms/date_field.dart';
import '../models/lease_detail.dart';
import '../models/lease_regime.dart';
import '../models/lease_summary.dart';

class const TermChange({
  required final String componentTermId,
  final int? amount,
  final bool? indexed,
  final bool close = false,
}) {
  Map<String, Object?> toJson() => {
    'component_term_id': PathIds.uuid(componentTermId),
    'amount': ?amount,
    'indexed': ?indexed,
    'close': close,
  };
}

typedef CreatedLease = ({String id, String reference});

class const LeasesService(final ApiClient _api) {
  static const pageSize = 50;

  Future<CursorPage<LeaseSummary>> page(
    String organization, {
    String? phase,
    bool archived = false,
    String q = '',
    String? cursor,
  }) async => CursorPages.parse(
    await _api.get(
      '${_org(organization)}/leases',
      query: {
        'phase': ?phase,
        if (archived) 'archived': 1,
        if (q.trim().isNotEmpty) 'q': q.trim(),
        'per_page': pageSize,
        'cursor': ?cursor,
      },
    ),
    'baux',
    LeaseSummary.fromJson,
  );

  Future<List<LeaseSummary>> unitLeases(String organization, String unitId) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_org(organization)}/leases',
            query: {
              'unit': PathIds.uuid(unitId),
              'per_page': pageSize,
              'cursor': ?cursor,
            },
          ),
          'baux',
          LeaseSummary.fromJson,
        ),
      );

  Future<Lease> lease(String organization, String id) async => Lease.fromJson(
    Json.data(await _api.get(_path(organization, id)), 'bail'),
  );

  Future<List<LeaseTerm>> terms(String organization, String id) async =>
      LeaseTerm.list(
        Json.dataList(
          await _api.get('${_path(organization, id)}/terms'),
          'historique',
        ),
        'historique',
      );

  Future<List<Regime>> regimes(String organization, String unitId) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/leases/regimes',
        query: {'unit': PathIds.uuid(unitId)},
      ),
      'régimes',
    ))
      Regime.fromJson(Json.object(entry, 'régime')),
  ];

  Future<List<TermOption>> vocabularyTerms(
    String organization,
    String vocabulary,
  ) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/catalog/vocabularies/${_vocabulary(vocabulary)}/terms',
      ),
      'termes',
    ))
      TermOption.fromJson(Json.object(entry, 'terme')),
  ];

  Future<List<CustomField>> customFields(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_org(organization)}/catalog/custom-fields/lease'),
      'champs',
    ))
      CustomField.fromJson(Json.object(entry, 'champ')),
  ];

  Future<CreatedLease> create(
    String organization,
    Map<String, Object?> body,
  ) async {
    final data = Json.data(
      await _api.post('${_org(organization)}/leases', body: body),
      'bail',
    );
    return (
      id: PathIds.uuid(Json.string(data, 'id')),
      reference: Json.string(data, 'reference'),
    );
  }

  Future<void> update(
    String organization,
    String id,
    Map<String, Object?> body,
  ) async {
    await _api.patch(_path(organization, id), body: body);
  }

  Future<String> duplicate(
    String organization,
    String id,
    DateTime startsOn,
  ) async => _createdId(
    await _api.post(
      '${_path(organization, id)}/duplicate',
      body: {'starts_on': isoDay(startsOn)},
    ),
  );

  Future<void> sign(
    String organization,
    String id, {
    required int lockVersion,
    required DateTime signedOn,
    String? signedFileId,
  }) => _post(organization, id, 'sign', {
    'lock_version': lockVersion,
    'signed_on': isoDay(signedOn),
    'signed_file_id': ?(signedFileId == null
        ? null
        : PathIds.uuid(signedFileId)),
  });

  Future<void> cancel(
    String organization,
    String id, {
    required int lockVersion,
  }) => _post(organization, id, 'cancel', {'lock_version': lockVersion});

  Future<void> archive(String organization, String id) =>
      _post(organization, id, 'archive', null);

  Future<void> restore(String organization, String id) async {
    await _api.delete('${_path(organization, id)}/archive');
  }

  Future<void> revise(
    String organization,
    String id, {
    required int lockVersion,
    required DateTime effectiveOn,
    required String reason,
    required List<TermChange> changes,
  }) => _post(organization, id, 'terms/revise', {
    'lock_version': lockVersion,
    'effective_on': isoDay(effectiveOn),
    'reason': reason,
    'changes': [for (final change in changes) change.toJson()],
  });

  Future<void> addParty(
    String organization,
    String id,
    Map<String, Object?> body,
  ) => _post(organization, id, 'parties', body);

  Future<void> endParty(
    String organization,
    String id,
    String lineId, {
    required int lockVersion,
    required DateTime validTo,
    String? noticeRequestId,
  }) => _post(organization, id, 'parties/${PathIds.uuid(lineId)}/end', {
    'lock_version': lockVersion,
    'valid_to': isoDay(validTo),
    'notice_request_id': ?(noticeRequestId == null
        ? null
        : PathIds.uuid(noticeRequestId)),
  });

  Future<void> addUnit(
    String organization,
    String id, {
    required int lockVersion,
    required String unitId,
    required bool isMain,
    required DateTime validFrom,
  }) => _post(organization, id, 'units', {
    'lock_version': lockVersion,
    'unit_id': PathIds.uuid(unitId),
    'is_main': isMain,
    'valid_from': isoDay(validFrom),
  });

  Future<void> endUnit(
    String organization,
    String id,
    String lineId, {
    required int lockVersion,
    required DateTime validTo,
    String? replaceWithUnitId,
  }) => _post(organization, id, 'units/${PathIds.uuid(lineId)}/end', {
    'lock_version': lockVersion,
    'valid_to': isoDay(validTo),
    'replace_with_unit_id': ?(replaceWithUnitId == null
        ? null
        : PathIds.uuid(replaceWithUnitId)),
  });

  Future<void> notice(
    String organization,
    String id, {
    required int lockVersion,
    required String givenBy,
    required DateTime receivedOn,
    required String reason,
    required bool replace,
    DateTime? departureOn,
    String? noticeRequestId,
  }) => _post(organization, id, 'notice', {
    'lock_version': lockVersion,
    'notice_given_by': givenBy,
    'notice_received_on': isoDay(receivedOn),
    'notice_departure_on': departureOn == null ? null : isoDay(departureOn),
    'termination_reason': reason,
    'replace': replace,
    'notice_request_id': ?(noticeRequestId == null
        ? null
        : PathIds.uuid(noticeRequestId)),
  });

  Future<void> terminate(
    String organization,
    String id, {
    required int lockVersion,
    required bool amicable,
    DateTime? endsOn,
    String? reason,
    String? requestedBy,
  }) => _post(organization, id, 'terminate', {
    'lock_version': lockVersion,
    'ends_on': endsOn == null ? null : isoDay(endsOn),
    'amicable': amicable,
    'termination_reason': reason,
    'requested_by': requestedBy,
  });

  Future<void> renew(
    String organization,
    String id, {
    required int lockVersion,
    required int durationMonths,
    required List<TermChange> changes,
  }) => _post(organization, id, 'renew', {
    'lock_version': lockVersion,
    'duration_months': durationMonths,
    if (changes.isNotEmpty) 'changes': [for (final c in changes) c.toJson()],
  });

  Future<void> _post(
    String organization,
    String id,
    String action,
    Object? body,
  ) async {
    await _api.post('${_path(organization, id)}/$action', body: body);
  }

  String _createdId(Object? body) =>
      PathIds.uuid(Json.string(Json.data(body, 'bail'), 'id'));

  static final RegExp _vocabularyKey = RegExp(r'^[a-z][a-z0-9_]{0,63}$');

  static String _vocabulary(String key) {
    if (!_vocabularyKey.hasMatch(key)) {
      throw const FormatException('Identifiant invalide');
    }
    return key;
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';

  String _path(String organization, String id) =>
      '${_org(organization)}/leases/${PathIds.uuid(id)}';
}
