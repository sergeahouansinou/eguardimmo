import '../../../../core/state/async_view_model.dart';
import '../models/catalog_models.dart';
import '../models/catalog_tag.dart';
import '../models/drafts.dart';
import '../models/property.dart';
import '../services/catalog_service.dart';
import '../services/properties_service.dart';
import 'form_support.dart';
import 'write_guard.dart';

class const PropertyFormData({
  required final List<CatalogTag> tags,
  required final List<CustomFieldDefinition> fields,
  required final Map<String, List<CatalogTerm>> terms,
  required final String currency,
  final PropertyDetail? detail,
}) {}

class PropertyFormViewModel(
  final PropertiesService _service,
  final CatalogService _catalog,
  final String organization, {
  final String? propertyId,
  super.logger,
}) extends AsyncViewModel<PropertyFormData>
    with GuardedWrites<PropertyFormData>, FormFeedback {
  late final TermCache _terms = TermCache(_catalog, organization);

  bool get isEdition => propertyId != null;

  @override
  Future<PropertyFormData> fetch() async {
    final id = propertyId;
    final detail = id == null
        ? null
        : await _service.property(organization, id);
    final fields = await _catalog.customFields(organization, 'property');
    return PropertyFormData(
      tags: await _catalog.tags(organization),
      fields: fields,
      terms: await _terms.forFields(fields),
      currency: await currencyFor(fields),
      detail: detail,
    );
  }

  Future<String> currencyFor(List<CustomFieldDefinition> fields) =>
      fields.any((field) => field.type == CustomFieldType.money)
      ? _catalog.currency(organization)
      : Future.value(defaultCurrency);

  Future<void> reloadAfterConflict() {
    clearFeedback();
    return load();
  }

  Future<String?> submit(PropertyDraft draft) async {
    clearFeedback();
    final detail = state.dataOrNull?.detail;
    String? savedId;
    final outcome = await guarded(() async {
      final saved = detail == null
          ? await _service.create(organization, draft)
          : await _service.update(
              organization,
              detail.id,
              draft,
              lockVersion: detail.lockVersion,
            );
      savedId = saved.id;
    }, reload: false);
    if (outcome is WriteRejected) applyRejection(outcome);
    notifySafely();
    return outcome is WriteSaved ? savedId : null;
  }
}
