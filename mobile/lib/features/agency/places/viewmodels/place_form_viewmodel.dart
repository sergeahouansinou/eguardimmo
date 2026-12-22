import '../../../../core/state/async_view_model.dart';
import '../../properties/models/catalog_tag.dart';
import '../../properties/models/drafts.dart';
import '../../properties/models/property.dart';
import '../../properties/services/properties_service.dart';
import '../../properties/viewmodels/form_support.dart';
import '../../properties/viewmodels/write_guard.dart';
import '../models/place_draft.dart';

class const PlaceFormData({final PropertyDetail? detail}) {}

class PlaceFormViewModel(
  final PropertiesService _service,
  final String organization, {
  final String? placeId,
  super.logger,
}) extends AsyncViewModel<PlaceFormData>
    with GuardedWrites<PlaceFormData>, FormFeedback {
  bool get isEdition => placeId != null;

  @override
  Future<PlaceFormData> fetch() async {
    final id = placeId;
    return PlaceFormData(
      detail: id == null ? null : await _service.property(organization, id),
    );
  }

  Future<void> reloadAfterConflict() {
    clearFeedback();
    return load();
  }

  /// Les champs personnalisés et les étiquettes du bien sont renvoyés tels
  /// quels : ce formulaire ne les modifie pas.
  Future<String?> submit(PlaceDraft draft) async {
    clearFeedback();
    final detail = state.dataOrNull?.detail;
    final body = PropertyDraft(
      name: draft.name,
      type: draft.type,
      address: draft.address,
      customFields: detail?.customFields ?? const {},
      tagIds: [for (final tag in detail?.tags ?? const <CatalogTag>[]) tag.id],
    );
    String? savedId;
    final outcome = await guarded(() async {
      final saved = detail == null
          ? await _service.create(organization, body)
          : await _service.update(
              organization,
              detail.id,
              body,
              lockVersion: detail.lockVersion,
            );
      savedId = saved.id;
    }, reload: false);
    if (outcome is WriteRejected) applyRejection(outcome);
    if (outcome is WriteSaved && detail != null) await load();
    notifySafely();
    return outcome is WriteSaved ? savedId : null;
  }

  Future<WriteOutcome> setArchived({required bool archived}) async {
    clearFeedback();
    final id = placeId;
    if (id == null) return const WriteSkipped();
    final outcome = await guarded(() async {
      if (archived) {
        await _service.archive(organization, id);
      } else {
        await _service.restore(organization, id);
      }
    }, reload: false);
    if (outcome is WriteRejected) applyRejection(outcome);
    if (outcome is WriteSaved) await load();
    notifySafely();
    return outcome;
  }
}
