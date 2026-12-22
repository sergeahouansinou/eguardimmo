import '../../../../core/display/list_display_options.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/unit_choice.dart';
import '../services/unit_choice_service.dart';

class UnitChoiceViewModel(
  final UnitChoiceService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<UnitChoiceData> {
  String _query = '';
  bool _freeOnly = false;
  String? _selectedId;

  String get query => _query;
  bool get freeOnly => _freeOnly;
  String? get selectedId => _selectedId;

  @override
  Future<UnitChoiceData> fetch() => _service.load(organization);

  /// Biens correspondant à la recherche : un bien dont le nom ou l'adresse
  /// correspond garde tous ses logements, sinon seuls les logements trouvés.
  List<UnitChoiceProperty> get matching {
    final data = state.dataOrNull;
    if (data == null) return const [];
    final needle = ListDisplaySpec.fold(_query.trim());
    if (needle.isEmpty) return data.properties;
    return [
      for (final property in data.properties)
        if (_propertyMatches(property, needle))
          property
        else if (_unitsMatching(property, needle) case final found
            when found.isNotEmpty)
          UnitChoiceProperty(property: property.property, units: found),
    ];
  }

  List<UnitChoiceProperty> get visible {
    if (!_freeOnly) return matching;
    return [
      for (final property in matching)
        if (property.freeCount > 0)
          UnitChoiceProperty(
            property: property.property,
            units: [
              for (final unit in property.units)
                if (unit.free) unit,
            ],
          ),
    ];
  }

  int get matchingTotal => matching.fold(0, (sum, p) => sum + p.units.length);
  int get matchingFree => matching.fold(0, (sum, p) => sum + p.freeCount);

  UnitChoiceUnit? get selected {
    final id = _selectedId;
    final properties = state.dataOrNull?.properties;
    if (id == null || properties == null) return null;
    for (final property in properties) {
      for (final unit in property.units) {
        if (unit.id == id && unit.free) return unit;
      }
    }
    return null;
  }

  void search(String query) {
    if (query == _query) return;
    _query = query;
    notifySafely();
  }

  void setFreeOnly(bool value) {
    if (value == _freeOnly) return;
    _freeOnly = value;
    notifySafely();
  }

  void select(UnitChoiceUnit unit) {
    if (!unit.free) return;
    _selectedId = unit.id;
    notifySafely();
  }

  static bool _propertyMatches(UnitChoiceProperty property, String needle) =>
      ListDisplaySpec.fold('${property.name} ${property.address}')
          .contains(needle);

  static List<UnitChoiceUnit> _unitsMatching(
    UnitChoiceProperty property,
    String needle,
  ) => [
    for (final unit in property.units)
      if (unit.searchText.contains(needle)) unit,
  ];
}
