import '../../../core/state/async_view_model.dart';
import '../models/consents.dart';
import '../services/consent_service.dart';

class ConsentViewModel(final ConsentService _service, {super.logger})
    extends AsyncViewModel<Consents> {
  @override
  Future<Consents> fetch() => _service.read();

  /// L'ApiException remonte à l'écran ; l'interrupteur ne change qu'une fois le
  /// serveur d'accord.
  Future<void> set(ConsentKind kind, bool value) async {
    await _service.save(kind, value);
    final current = state.dataOrNull;
    if (current != null) replaceData(current.withValue(kind, value));
  }
}
