import '../../../../core/state/async_view_model.dart';
import '../models/property.dart';
import '../services/paged_reader.dart';
import '../services/properties_service.dart';

class PropertiesListViewModel(
  final PropertiesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<Listing<PropertySummary>> {
  @override
  Future<Listing<PropertySummary>> fetch() => _service.properties(organization);
}
