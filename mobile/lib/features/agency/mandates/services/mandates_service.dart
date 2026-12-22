import '../../../../core/services/api_client.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/mandate.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_documents.dart';
import '../models/mandate_end_request.dart';
import '../models/mandate_term_defaults.dart';
import '../models/mandates_access.dart';

/// Mandats de l'agence. Aucun statut ni montant n'est calculé ici : chaque
/// écriture est suivie d'une relecture de la fiche par le ViewModel, et la
/// `lock_version` lue sur la fiche accompagne les écritures versionnées.
class const MandatesService(final ApiClient _api) {
  static const termDefaultsMissingCode = 'mandate_term_defaults_not_found';

  Future<MandatesAccess> access(String organization) async =>
      MandatesAccess.fromJson(
        Json.data(await _api.get('${_org(organization)}/roles'), 'droits'),
      );

  Future<String> currency(String organization) async => Json.string(
    Json.data(await _api.get(_org(organization)), 'organisation'),
    'currency',
  );

  Future<List<Mandate>> list(String organization, {required bool archived}) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_org(organization)}/mandates',
            query: {
              'per_page': CursorPages.pageSize,
              if (archived) 'archived': 1,
              'cursor': ?cursor,
            },
          ),
          'mandats',
          Mandate.fromJson,
        ),
      );

  Future<MandateDetail> detail(String organization, String id) async =>
      MandateDetail.fromJson(
        Json.data(await _api.get(_path(organization, id)), 'mandat'),
      );

  Future<MandateEndRequest?> endRequest(String organization, String id) async =>
      MandateEndRequest.parse(
        await _api.get('${_path(organization, id)}/end-request'),
      );

  Future<List<MandateDocument>> documents(String organization, String id) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_path(organization, id)}/documents',
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'pièces du mandat',
          MandateDocument.fromJson,
        ),
      );

  Future<MandateTermDefaults?> termDefaults(String organization) async {
    try {
      return MandateTermDefaults.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/mandates/term-defaults'),
          'honoraires par défaut',
        ),
      );
    } on ApiException catch (error) {
      if (error.isNotFound && error.code == termDefaultsMissingCode) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> saveTermDefaults(
    String organization,
    TermsInput terms, {
    required int? lockVersion,
  }) async {
    await _api.put(
      '${_org(organization)}/mandates/term-defaults',
      body: {'lock_version': ?lockVersion, ...terms.toJson()},
    );
  }

  Future<({String id, String reference})> create(
    String organization,
    NewMandateCommand command,
  ) async {
    final body = await _api.post(
      '${_org(organization)}/mandates',
      body: command.toJson(),
    );
    final mandate = Json.data(body, 'mandat');
    return (
      id: Json.string(mandate, 'id'),
      reference: Json.string(mandate, 'reference'),
    );
  }

  Future<void> update(
    String organization,
    String id,
    MandateChanges changes, {
    required int lockVersion,
  }) async {
    await _api.patch(
      _path(organization, id),
      body: changes.toJson(lockVersion),
    );
  }

  Future<void> activate(
    String organization,
    String id,
    ActivateCommand command, {
    required int lockVersion,
  }) => _post(organization, id, 'activate', {
    'lock_version': lockVersion,
    'signed_on': _day(command.signedOn),
    'signed_file_id': ?command.signedFileId,
  });

  Future<void> suspend(String organization, String id, int lockVersion) =>
      _post(organization, id, 'suspend', {'lock_version': lockVersion});

  Future<void> resume(String organization, String id, int lockVersion) =>
      _post(organization, id, 'resume', {'lock_version': lockVersion});

  Future<void> terminate(
    String organization,
    String id,
    TerminateCommand command, {
    required int lockVersion,
  }) => _post(organization, id, 'terminate', command.toJson(lockVersion));

  Future<void> renew(
    String organization,
    String id,
    int months, {
    required int lockVersion,
  }) => _post(organization, id, 'renew', {
    'lock_version': lockVersion,
    'months': months,
  });

  Future<void> amendTerms(
    String organization,
    String id,
    AmendCommand command, {
    required int lockVersion,
  }) => _post(organization, id, 'terms', command.toJson(lockVersion));

  Future<void> archive(String organization, String id) =>
      _post(organization, id, 'archive', null);

  Future<void> restore(String organization, String id) async {
    await _api.delete('${_path(organization, id)}/archive');
  }

  Future<void> addUnit(
    String organization,
    String id,
    UnitInput unit, {
    required int lockVersion,
  }) => _post(organization, id, 'units', {
    'lock_version': lockVersion,
    ...unit.toJson(),
  });

  Future<void> removeUnit(
    String organization,
    String id,
    String lineId, {
    required int lockVersion,
  }) async {
    await _api.delete(
      '${_path(organization, id)}/units/${PathIds.uuid(lineId)}?lock_version=$lockVersion',
    );
  }

  Future<void> endUnit(
    String organization,
    String id,
    String lineId,
    DateTime endDate, {
    required int lockVersion,
  }) => _post(organization, id, 'units/${PathIds.uuid(lineId)}/end', {
    'lock_version': lockVersion,
    'end_date': _day(endDate),
  });

  Future<void> dismissEndRequest(
    String organization,
    String id,
    String? note,
  ) => _post(organization, id, 'end-request/dismiss', {
    if (note != null && note.isNotEmpty) 'note': note,
  });

  Future<void> share(String organization, String id, ShareCommand command) =>
      _post(organization, id, 'documents', {
        'stored_file_id': PathIds.uuid(command.storedFileId),
        'kind': command.kind.key,
      });

  Future<void> unshare(
    String organization,
    String id,
    String documentId,
  ) async {
    await _api.delete(
      '${_path(organization, id)}/documents/${PathIds.uuid(documentId)}',
    );
  }

  Future<void> _post(
    String organization,
    String id,
    String action,
    Object? body,
  ) async {
    await _api.post('${_path(organization, id)}/$action', body: body);
  }

  static String _day(DateTime date) => Formatters.isoDate(date);

  String _org(String organization) => '/org/${PathIds.segment(organization)}';

  String _path(String organization, String id) =>
      '${_org(organization)}/mandates/${PathIds.uuid(id)}';
}
