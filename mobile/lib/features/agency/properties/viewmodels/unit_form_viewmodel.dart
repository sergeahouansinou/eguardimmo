import '../../../../core/state/async_view_model.dart';
import '../models/catalog_models.dart';
import '../models/catalog_tag.dart';
import '../models/drafts.dart';
import '../models/unit.dart';
import '../services/catalog_service.dart';
import '../services/units_service.dart';
import 'form_support.dart';
import 'write_guard.dart';

class const UnitFormData({
  required final List<CatalogTerm> types,
  required final List<CatalogTag> tags,
  required final List<CustomFieldDefinition> fields,
  required final Map<String, List<CatalogTerm>> terms,
  required final String currency,
  final UnitDetail? detail,
  final UnitSummary? parent,
}) {}

class UnitFormViewModel(
  final UnitsService _service,
  final CatalogService _catalog,
  final String organization, {
  final String? unitId,
  super.logger,
}) extends AsyncViewModel<UnitFormData>
    with GuardedWrites<UnitFormData>, FormFeedback {
  static const referenceKey = 'reference';

  late final TermCache _terms = TermCache(_catalog, organization);

  bool get isEdition => unitId != null;

  @override
  Future<UnitFormData> fetch() async {
    final id = unitId;
    final detail = id == null ? null : await _service.unit(organization, id);
    final parentId = detail?.summary.parentUnitId;
    final fields = await _catalog.customFields(organization, 'unit');
    return UnitFormData(
      types: await _catalog.terms(organization, 'unit_type'),
      tags: await _catalog.tags(organization),
      fields: fields,
      terms: await _terms.forFields(fields),
      currency: await currencyFor(fields),
      detail: detail,
      parent: parentId == null
          ? null
          : (await _service.unit(organization, parentId)).summary,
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

  Future<UnitDetail?> submit(UnitDraft draft) async {
    clearFeedback();
    final detail = state.dataOrNull?.detail;
    UnitDetail? saved;
    final outcome = await guarded(() async {
      saved = detail == null
          ? await _service.create(organization, draft)
          : await _service.update(
              organization,
              detail.id,
              draft,
              lockVersion: detail.summary.lockVersion,
              originalParentId: detail.summary.parentUnitId,
              originalTypeId: detail.summary.type.id,
            );
    }, reload: false);
    if (outcome is WriteRejected) {
      applyRejection(outcome, referenceKey: referenceKey);
    }
    notifySafely();
    return outcome is WriteSaved ? saved : null;
  }
}
