import '../../../core/state/async_view_model.dart';
import '../models/pro_application.dart';
import '../services/pro_application_service.dart';

/// Suivi de la demande (maquette 56). `application` est nul tant que le
/// compte n'a rien déposé : l'absence est un état, pas une panne.
class const ProRequestData({final ProApplication? application}) {}

class ProRequestViewModel(final ProApplicationService _service, {super.logger})
    extends AsyncViewModel<ProRequestData> {
  @override
  Future<ProRequestData> fetch() async =>
      ProRequestData(application: await _service.current());
}
