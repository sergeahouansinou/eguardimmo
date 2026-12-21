import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/catalog_models.dart';
import '../models/occupancy.dart';
import '../models/ownership.dart';
import '../models/unit.dart';
import '../services/catalog_service.dart';
import '../services/ownerships_service.dart';
import '../services/units_service.dart';
import 'write_guard.dart';

class const UnitPage({
  required final UnitDetail detail,
  final Occupancy? occupancy,
  final String? occupancyNotice,
  final UnitSummary? parent,
  required final List<FieldValueText> fields,
  final String? fieldsNotice,
}) {
  UnitSummary get unit => detail.summary;
}

class UnitViewModel(
  final UnitsService _service,
  final CatalogService _catalog,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<UnitPage> with GuardedWrites<UnitPage> {
  @override
  Future<UnitPage> fetch() async {
    final detail = await _service.unit(organization, id);
    final unit = detail.summary;
    Occupancy? occupancy;
    String? occupancyNotice;
    if (!unit.isArchived) {
      try {
        occupancy = (await _service.occupancy(organization, [
          unit.id,
        ])).firstOrNull;
      } on ApiException catch (error) {
        occupancyNotice = 'Occupation indisponible : ${ApiErrorText.of(error)}';
      }
    }
    final parentId = unit.parentUnitId;
    final parent = parentId == null
        ? null
        : (await _service.unit(organization, parentId)).summary;
    try {
      return UnitPage(
        detail: detail,
        occupancy: occupancy,
        occupancyNotice: occupancyNotice,
        parent: parent,
        fields: await _catalog.describe(
          organization,
          'unit',
          unit.customFields,
        ),
      );
    } on ApiException catch (error) {
      return UnitPage(
        detail: detail,
        occupancy: occupancy,
        occupancyNotice: occupancyNotice,
        parent: parent,
        fields: const [],
        fieldsNotice:
            'Champs personnalisés indisponibles : ${ApiErrorText.of(error)}',
      );
    }
  }

  Future<WriteOutcome> archive() =>
      guarded(() => _service.archive(organization, id));

  Future<WriteOutcome> restore() =>
      guarded(() => _service.restore(organization, id));
}

class AnnexesViewModel(
  final UnitsService _service,
  final String organization,
  final String unitId, {
  super.logger,
}) extends AsyncViewModel<UnitNode> {
  @override
  Future<UnitNode> fetch() => _service.tree(organization, unitId);
}

class const OwnershipsPage({
  required final List<OwnershipRow> rows,
  final String? namesNotice,
}) {}

class OwnershipsViewModel(
  final OwnershipsService _service,
  final String organization,
  final String unitId, {
  super.logger,
}) extends AsyncViewModel<OwnershipsPage> with GuardedWrites<OwnershipsPage> {
  @override
  Future<OwnershipsPage> fetch() async {
    final ownerships = await _service.ownerships(organization, unitId);
    final names = <String, String?>{};
    var missing = false;
    for (final partyId in {for (final o in ownerships) o.partyId}) {
      try {
        names[partyId] = await _service.partyName(organization, partyId);
      } on ApiException {
        names[partyId] = null;
        missing = true;
      }
    }
    return OwnershipsPage(
      rows: [
        for (final o in ownerships)
          OwnershipRow(ownership: o, partyName: names[o.partyId]),
      ],
      namesNotice: missing
          ? 'Le nom de certains propriétaires n’a pas pu être chargé. Actualisez pour réessayer.'
          : null,
    );
  }

  Future<WriteOutcome> add({
    required String partyId,
    required int shareBp,
    required OwnershipNature nature,
    required DateTime validFrom,
    DateTime? validTo,
  }) => guarded(
    () => _service.add(
      organization,
      unitId,
      partyId: partyId,
      shareBp: shareBp,
      nature: nature,
      validFrom: validFrom,
      validTo: validTo,
    ),
  );

  Future<WriteOutcome> end(Ownership ownership, DateTime validTo) => guarded(
    () => _service.end(organization, unitId, ownership.id, validTo: validTo),
  );
}
