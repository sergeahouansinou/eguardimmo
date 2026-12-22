import '../../../../core/state/async_view_model.dart';
import '../../properties/models/property.dart';
import '../../properties/services/properties_service.dart';

class PlaceViewModel(
  final PropertiesService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<PropertyDetail> {
  @override
  Future<PropertyDetail> fetch() => _service.property(organization, id);
}
