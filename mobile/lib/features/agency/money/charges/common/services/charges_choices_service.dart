import '../../../../../../core/services/api_client.dart';
import '../../../../../../core/utils/cursor_pages.dart';
import '../../../../../../core/utils/json_reader.dart';
import '../../../../../../core/utils/path_ids.dart';
import '../models/charges_choices.dart';

abstract final class ChargesVocabulary() {
  static const expenseCategory = 'expense_category';
  static const chargeRubric = 'charge_rubric';
}

class const ChargesChoicesService(final ApiClient _api) {
  String _base(String organization) => '/org/${PathIds.segment(organization)}';

  Future<String> currency(String organization) async => Json.string(
    Json.data(await _api.get(_base(organization)), 'organisation'),
    'currency',
  );

  Future<List<PropertyChoice>> properties(String organization) async {
    final all = await CursorPages.collect(
      (cursor) async => CursorPages.parse(
        await _api.get(
          '${_base(organization)}/properties',
          query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
        ),
        'biens',
        (entry) => (
          choice: PropertyChoice.fromJson(entry),
          archived: entry['archived_at'] != null,
        ),
      ),
    );
    return [
      for (final entry in all)
        if (!entry.archived) entry.choice,
    ];
  }

  Future<List<UnitChoice>> units(String organization, String propertyId) async {
    final all = await CursorPages.collect(
      (cursor) async => CursorPages.parse(
        await _api.get(
          '${_base(organization)}/units',
          query: {
            'property': PathIds.uuid(propertyId),
            'per_page': CursorPages.pageSize,
            'cursor': ?cursor,
          },
        ),
        'lots',
        (entry) => (
          choice: UnitChoice.fromJson(entry),
          archived: entry['archived_at'] != null,
        ),
      ),
    );
    return [
      for (final entry in all)
        if (!entry.archived) entry.choice,
    ];
  }

  Future<List<TermChoice>> terms(String organization, String vocabulary) async {
    final body = await _api.get(
      '${_base(organization)}/catalog/vocabularies/$vocabulary/terms',
    );
    return [
      for (final entry in Json.dataList(body, 'termes'))
        if (_active(Json.object(entry, 'terme')))
          TermChoice.fromJson(Json.object(entry, 'terme')),
    ];
  }

  static bool _active(Map<String, Object?> term) =>
      !Json.boolean(term, 'archived') && !Json.boolean(term, 'hidden');
}
