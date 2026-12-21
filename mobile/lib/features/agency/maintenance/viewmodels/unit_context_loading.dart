import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/form_references.dart';
import '../services/maintenance_catalog_service.dart';

mixin UnitContextLoading<T> on AsyncViewModel<T> {
  InterventionContext? _context;
  String? _contextFailure;
  bool _contextLoading = false;
  String? _contextUnit;

  MaintenanceCatalogService get catalog;

  String get organization;

  InterventionContext? get context => _context;

  String? get contextFailure => _contextFailure;

  bool get contextLoading => _contextLoading;

  Future<void> selectUnit(String? unitId) async {
    _contextUnit = unitId;
    _context = null;
    _contextFailure = null;
    if (unitId == null) {
      notifySafely();
      return;
    }
    _contextLoading = true;
    notifySafely();
    try {
      final loaded = await catalog.context(organization, unitId);
      if (_contextUnit == unitId) _context = loaded;
    } on ApiException catch (error) {
      if (_contextUnit == unitId) _contextFailure = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Contexte du lot illisible', error: error, stack: stack);
      if (_contextUnit == unitId) {
        _contextFailure = AsyncViewModel.genericFailure;
      }
    } finally {
      if (_contextUnit == unitId) _contextLoading = false;
      notifySafely();
    }
  }
}
