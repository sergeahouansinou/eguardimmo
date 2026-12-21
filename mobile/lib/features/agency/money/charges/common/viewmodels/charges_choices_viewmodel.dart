import '../../../../../../core/state/async_view_model.dart';
import '../models/charges_choices.dart';
import '../services/charges_choices_service.dart';

class ChargesChoicesViewModel(
  final ChargesChoicesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<ChargesChoices> {
  final Map<String, List<UnitChoice>> _units = {};

  @override
  Future<ChargesChoices> fetch() async {
    final currency = _service.currency(organization);
    final fetched = _service.properties(organization);
    final categories = _service.terms(
      organization,
      ChargesVocabulary.expenseCategory,
    );
    final rubrics = _service.terms(
      organization,
      ChargesVocabulary.chargeRubric,
    );
    await Future.wait<Object?>([currency, fetched, categories, rubrics]);
    final properties = [...await fetched]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return ChargesChoices(
      currency: await currency,
      properties: properties,
      categories: await categories,
      rubrics: await rubrics,
    );
  }

  Future<List<UnitChoice>> unitsOf(String propertyId) async {
    final known = _units[propertyId];
    if (known != null) return known;
    final fetched = await _service.units(organization, propertyId);
    return _units[propertyId] = fetched;
  }
}
