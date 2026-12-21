import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/supplier_certificate.dart';

/// Pièces d'un prestataire dans le module Documents : sujet `party`, une pièce
/// à échéance par certificat, son fichier déposé avant.
class const SupplierDocumentsService(final ApiClient _api) {
  static const subjectType = 'party';
  static const maxFileBytes = 10 * 1024 * 1024;

  Future<List<SupplierCertificate>> certificates(
    String organization,
    String partyId,
  ) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_org(organization)}/documents/certificates',
        query: {
          'subject_type': subjectType,
          'subject_id': PathIds.uuid(partyId),
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'pièces',
      SupplierCertificate.fromJson,
    ),
  );

  Future<List<CertificateType>> types(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/catalog/vocabularies/certificate_type/terms',
      ),
      'types de pièces',
    ))
      ?CertificateType.fromJson(Json.object(entry, 'type de pièce')),
  ];

  Future<StoredFileRef> upload(
    String organization,
    String partyId,
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
  }) async => StoredFileRef.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/documents/files',
        body: FormData.fromMap({
          'category': 'certificate',
          'subject_type': subjectType,
          'subject_id': PathIds.uuid(partyId),
          'file': MultipartFile.fromBytes(
            bytes,
            filename: fileName,
            contentType: DioMediaType.parse(mimeType),
          ),
        }),
      ),
      'fichier',
    ),
  );

  Future<SupplierCertificate> create(
    String organization,
    String partyId,
    String typeId,
    CertificateInput input,
  ) async => SupplierCertificate.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/documents/certificates',
        body: {
          'subject_type': subjectType,
          'subject_id': PathIds.uuid(partyId),
          'certificate_type_term_id': PathIds.uuid(typeId),
          ...input.toBody(),
        },
      ),
      'pièce',
    ),
  );

  Future<SupplierCertificate> renew(
    String organization,
    String certificateId,
    CertificateInput input,
  ) async => SupplierCertificate.fromJson(
    Json.data(
      await _api.post(
        '${_org(organization)}/documents/certificates/${PathIds.uuid(certificateId)}/renew',
        body: input.toBody(),
      ),
      'pièce',
    ),
  );

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}
