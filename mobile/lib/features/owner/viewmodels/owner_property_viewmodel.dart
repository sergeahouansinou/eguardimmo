import '../../../core/state/async_view_model.dart';
import '../models/owner_mandate.dart';
import '../models/property_detail.dart';
import '../services/owner_service.dart';

/// Les écritures laissent remonter l'ApiException : l'écran les range avec
/// `guardedWrite` (2FA et preuve d'identité comprises).
class OwnerPropertyViewModel(
  final OwnerService _service,
  final String agencyId,
  final String unitId, {
  super.logger,
}) extends AsyncViewModel<PropertyDetail> {
  bool _busy = false;

  bool get busy => _busy;

  @override
  Future<PropertyDetail> fetch() async {
    final unit = _service.property(unitId);
    final home = _service.home(agencyId);
    final mandates = _service.mandates(agencyId);
    await Future.wait<Object?>([unit, home, mandates]);
    final owner = await home;
    final rent = await _service.rentMonth(
      agencyId,
      owner.mandantName,
      owner.monthStart,
    );
    final units = [
      for (final entry in owner.units)
        if (entry.id == unitId) entry,
    ];
    return PropertyDetail(
      unit: await unit,
      month: owner.monthStart,
      currency: owner.currency,
      mandantName: owner.mandantName,
      home: units.firstOrNull,
      mandate: PropertyDetail.coveringMandate(await mandates, unitId),
      rent: rent.block?.unit(unitId),
    );
  }

  Future<MandateEndRequest> requestEnd(String reason) => _write(
    (mandate) => _service.requestMandateEnd(mandate.id, reason: reason.trim()),
  );

  Future<MandateEndRequest> cancelEnd() =>
      _write((mandate) => _service.cancelMandateEnd(mandate.id));

  Future<MandateEndRequest> _write(
    Future<MandateEndRequest> Function(OwnerMandate mandate) action,
  ) async {
    final detail = state.dataOrNull;
    final mandate = detail?.mandate;
    if (detail == null || mandate == null) {
      throw StateError('Aucun mandat ne couvre ce bien.');
    }
    _busy = true;
    notifySafely();
    try {
      final request = await action(mandate);
      replaceData(
        detail.withMandate(
          mandate.withEndRequest(request.pending ? request : null),
        ),
      );
      return request;
    } finally {
      _busy = false;
      notifySafely();
    }
  }
}
