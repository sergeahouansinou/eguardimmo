import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/attachment.dart';
import '../models/certificate.dart';
import '../models/certificate_draft.dart';
import '../models/certificate_summary.dart';
import '../models/certificate_type.dart';
import '../models/compliance_access.dart';
import '../models/stored_file.dart';

/// Pièces à échéance de l'organisation (module Documents). Chaque écriture
/// relit la réponse du serveur ; aucun état ni échéance n'est calculé ici.
class const ComplianceService(final ApiClient _api) {
  static const fileCategory = 'certificate';

  Future<CertificateSummary> summary(String organization) async =>
      CertificateSummary.fromJson(
        Json.data(
          await _api.get('${_documents(organization)}/certificates/summary'),
          'synthèse',
        ),
      );

  Future<List<Certificate>> certificates(String organization) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_documents(organization)}/certificates',
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'pièces',
          Certificate.fromJson,
        ),
      );

  Future<Certificate> certificate(String organization, String id) async =>
      Certificate.fromJson(
        Json.data(await _api.get(_certificate(organization, id)), 'pièce'),
      );

  Future<List<Certificate>> history(String organization, String id) async => [
    for (final entry in Json.dataList(
      await _api.get('${_certificate(organization, id)}/history'),
      'historique',
    ))
      Certificate.fromJson(Json.object(entry, 'pièce')),
  ];

  Future<List<CertificateType>> types(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '/org/${PathIds.segment(organization)}/catalog/vocabularies/certificate_type/terms',
      ),
      'types de pièces',
    ))
      CertificateType.fromJson(Json.object(entry, 'type')),
  ];

  Future<ComplianceAccess> access(String organization) async =>
      ComplianceAccess.fromJson(
        Json.data(
          await _api.get('/org/${PathIds.segment(organization)}/roles'),
          'droits',
        ),
      );

  Future<StoredFile> upload(String organization, Attachment attachment) async =>
      StoredFile.fromJson(
        Json.data(
          await _api.post(
            '${_documents(organization)}/files',
            body: FormData.fromMap({
              'category': fileCategory,
              'file': MultipartFile.fromBytes(
                attachment.bytes,
                filename: attachment.name,
                contentType: DioMediaType.parse(attachment.mimeType),
              ),
            }),
          ),
          'fichier',
        ),
      );

  Future<Certificate> create(
    String organization,
    CertificateDraft draft,
  ) async => Certificate.fromJson(
    Json.data(
      await _api.post(
        '${_documents(organization)}/certificates',
        body: draft.toCreateJson(),
      ),
      'pièce',
    ),
  );

  Future<Certificate> renew(
    String organization,
    String id,
    CertificateDraft draft,
  ) async => Certificate.fromJson(
    Json.data(
      await _api.post(
        '${_certificate(organization, id)}/renew',
        body: draft.toRenewJson(),
      ),
      'pièce',
    ),
  );

  String _documents(String organization) =>
      '/org/${PathIds.segment(organization)}/documents';

  String _certificate(String organization, String id) =>
      '${_documents(organization)}/certificates/${PathIds.uuid(id)}';
}
