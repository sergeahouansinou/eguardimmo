import 'package:flutter/foundation.dart';

import '../../../../../core/services/api_exception.dart';
import '../../../../../core/services/app_logger.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/utils/api_error_text.dart';
import '../../models/agency_kind.dart';
import '../../models/organization.dart';
import '../../services/organization_service.dart';

typedef AgencyLogo = ({Uint8List bytes, String mimeType});

sealed class const AgencyCreation();

/// L'agence existe ; [logoFailure] dit pourquoi son logo n'a pas été envoyé.
final class const AgencyCreated(
  final Organization organization, {
  final String? logoFailure,
}) extends AgencyCreation;

final class const AgencyCreationRefused(
  final String message, {
  final Map<String, List<String>> fieldErrors = const {},
}) extends AgencyCreation;

class AgencyCreationViewModel(
  final OrganizationService _service, {
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  static const country = 'FR';

  bool _busy = false;

  bool get busy => _busy;

  Future<AgencyCreation> submit({
    required AgencyKind kind,
    required String name,
    required String firstName,
    required String lastName,
    AgencyLogo? logo,
  }) async {
    _busy = true;
    notifyListeners();
    try {
      final created = await _service.create(
        kind: kind,
        name: name,
        country: country,
        firstName: firstName,
        lastName: lastName,
      );
      final logoFailure = logo == null
          ? null
          : await _uploadLogo(created, logo);
      return AgencyCreated(created, logoFailure: logoFailure);
    } on ApiException catch (error) {
      return AgencyCreationRefused(
        ApiErrorText.of(error),
        fieldErrors: error.fieldErrors,
      );
    } on Exception catch (error, stack) {
      _logger.error('Création d’agence impossible', error: error, stack: stack);
      return const AgencyCreationRefused(AsyncViewModel.genericFailure);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String?> _uploadLogo(Organization created, AgencyLogo logo) async {
    try {
      await _service.uploadLogo(
        created.id,
        logo.bytes,
        mimeType: logo.mimeType,
      );
      return null;
    } on ApiException catch (error) {
      return error.fieldErrors['file']?.first ?? ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      _logger.error('Envoi du logo impossible', error: error, stack: stack);
      return AsyncViewModel.genericFailure;
    }
  }
}
