import '../../../../../core/state/async_view_model.dart';
import '../models/choice_property.dart';
import '../services/property_choice_service.dart';

class PropertyChoiceViewModel(
  final PropertyChoiceService _service,
  final String _organization,
) extends AsyncViewModel<ChoiceData> {
  String _query = '';
  ChoiceFilter _filter = ChoiceFilter.all;
  String? _selected;

  String get query => _query;
  ChoiceFilter get filter => _filter;

  @override
  Future<ChoiceData> fetch() => _service.load(_organization);

  List<ChoiceProperty> matching(ChoiceData data) => [
    for (final property in data.properties)
      if (property.matches(_query)) property,
  ];

  List<ChoiceProperty> visible(ChoiceData data) => [
    for (final property in matching(data))
      if (_filter.accepts(property)) property,
  ];

  int count(ChoiceData data, ChoiceFilter filter) =>
      matching(data).where(filter.accepts).length;

  ChoiceProperty? selected(ChoiceData data) {
    for (final property in data.properties) {
      if (property.id == _selected) return property;
    }
    return null;
  }

  bool isSelected(ChoiceProperty property) => property.id == _selected;

  void search(String value) {
    _query = value;
    notifySafely();
  }

  void setFilter(ChoiceFilter value) {
    _filter = value;
    notifySafely();
  }

  void toggle(ChoiceProperty property) {
    _selected = _selected == property.id ? null : property.id;
    notifySafely();
  }
}
