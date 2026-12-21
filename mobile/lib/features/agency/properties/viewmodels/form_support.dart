import '../../forms/field_errors.dart';
import '../models/catalog_models.dart';
import '../services/catalog_service.dart';
import 'write_guard.dart';

const defaultCurrency = 'XOF';

mixin FormFeedback {
  FieldErrors errors = FieldErrors.none;
  String? error;
  bool conflict = false;

  void clearFeedback() {
    errors = FieldErrors.none;
    error = null;
    conflict = false;
  }

  void applyRejection(WriteRejected rejection, {String? referenceKey}) {
    conflict = rejection.isVersionConflict;
    if (rejection.code == 'unit_reference_taken' && referenceKey != null) {
      errors = FieldErrors({
        referenceKey: [rejection.message],
      });
      error = null;
      return;
    }
    errors = FieldErrors(rejection.fieldErrors);
    error = rejection.fieldErrors.isEmpty ? rejection.message : null;
  }
}

class TermCache(final CatalogService _service, final String organization) {
  final Map<String, List<CatalogTerm>> _terms = {};

  Future<List<CatalogTerm>> of(String vocabulary) async =>
      _terms[vocabulary] ??= await _service.terms(organization, vocabulary);

  Future<Map<String, List<CatalogTerm>>> forFields(
    Iterable<CustomFieldDefinition> fields,
  ) async {
    final vocabularies = <String>{};
    for (final field in fields) {
      final vocabulary = field.vocabulary;
      if (field.type == CustomFieldType.term && vocabulary != null) {
        vocabularies.add(vocabulary);
      }
    }
    return {
      for (final vocabulary in vocabularies) vocabulary: await of(vocabulary),
    };
  }
}
