import 'package:dio/dio.dart';

import '../../../core/services/api_client.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/utils/json_reader.dart';
import '../../../core/utils/path_ids.dart';
import '../models/pro_application.dart';
import '../models/pro_draft.dart';
import '../models/pro_enums.dart';
import '../utils/pro_validation.dart';

class const ProApplicationService(final ApiClient _api) {
  static const notFoundCode = 'organization_application_not_found';
  static const _path = '/organization-applications';

  /// Dernière demande du compte ; null quand le compte n'en a jamais déposé
  /// (404 `organization_application_not_found`). Toute autre panne remonte.
  Future<ProApplication?> current() async {
    try {
      return _read(await _api.get('$_path/current'));
    } on ApiException catch (error) {
      if (error.isNotFound && error.code == notFoundCode) return null;
      rethrow;
    }
  }

  Future<ProApplication> submit(ProDraft draft) async =>
      _read(await _api.post(_path, body: _form(draft)));

  Future<ProApplication> resubmit(String id, ProDraft draft) async => _read(
    await _api.post(
      '$_path/${PathIds.uuid(id)}/resubmission',
      body: _form(draft),
    ),
  );

  ProApplication _read(Object? body) => ProApplication.fromJson(
    Json.data(body, 'demande d’espace professionnel'),
  );

  FormData _form(ProDraft draft) {
    final national = ProValidation.nationalPhone(draft.phone);
    if (national == null) {
      throw ArgumentError.value(draft.phone, 'phone', 'numéro invalide');
    }
    final siret = ProValidation.digits(draft.siret);
    final card = draft.professionalCardNumber.trim();
    final fields = <String, Object>{
      'kind': draft.kind.wire,
      'first_name': draft.firstName.trim(),
      'last_name': draft.lastName.trim(),
      'name': draft.name.trim(),
      'email': draft.email.trim(),
      'sector': draft.sector.wire,
      if (draft.sector == ProSector.other)
        'sector_other': draft.sectorOther.trim(),
      'country': 'FR',
      'siren': ProValidation.digits(draft.siren),
      if (siret.isNotEmpty) 'siret': siret,
      'phone': '+33$national',
      'address_line1': draft.addressLine.trim(),
      'postal_code': draft.postalCode.trim(),
      'city': draft.city.trim(),
      if (card.isNotEmpty) 'professional_card_number': card,
      'vat_regime': draft.vatRegime.wire,
      'terms_accepted': '1',
    };
    final form = FormData.fromMap(fields);
    for (final MapEntry(key: document, value: file) in draft.files.entries) {
      form.files.add(
        MapEntry(
          document.wire,
          MultipartFile.fromBytes(
            file.bytes,
            filename: file.name,
            contentType: DioMediaType.parse(file.mimeType),
          ),
        ),
      );
    }
    return form;
  }
}
