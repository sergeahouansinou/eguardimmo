import '../../../../core/services/api_client.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/catalog_models.dart';
import '../models/catalog_tag.dart';
import 'paged_reader.dart';

class const CatalogService(final ApiClient _api) {
  Future<List<CatalogTerm>> terms(
    String organization,
    String vocabulary,
  ) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/catalog/vocabularies/${_key(vocabulary)}/terms',
      ),
      'termes',
    ))
      CatalogTerm.fromJson(Json.object(entry, 'terme')),
  ];

  Future<List<CustomFieldDefinition>> customFields(
    String organization,
    String entity,
  ) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_org(organization)}/catalog/custom-fields/${_key(entity)}',
      ),
      'champs',
    ))
      CustomFieldDefinition.fromJson(Json.object(entry, 'champ')),
  ].where((field) => !field.archived).toList();

  Future<List<CatalogTag>> tags(String organization) async =>
      (await PagedReader.readAll(
        (cursor) => _api.get(
          '${_org(organization)}/catalog/tags',
          query: {'per_page': PagedReader.pageSize, 'cursor': ?cursor},
        ),
        'étiquettes',
        CatalogTag.fromJson,
      )).items;

  Future<String> currency(String organization) async => Json.string(
    Json.data(await _api.get(_org(organization)), 'organisation'),
    'currency',
  );

  Future<List<FieldValueText>> describe(
    String organization,
    String entity,
    Map<String, Object?> values,
  ) async {
    if (values.isEmpty) return const [];
    final definitions = await customFields(organization, entity);
    final termLabels = <String, Map<String, String>>{};
    for (final field in definitions) {
      final vocabulary = field.vocabulary;
      if (field.type == CustomFieldType.term &&
          vocabulary != null &&
          values[field.key] != null &&
          !termLabels.containsKey(vocabulary)) {
        termLabels[vocabulary] = {
          for (final term in await terms(organization, vocabulary))
            term.id: term.label,
        };
      }
    }
    return [
      for (final field in definitions)
        if (values[field.key] case final value?)
          if (_text(field, value, termLabels) case final text?)
            FieldValueText(label: field.label, text: text),
    ];
  }

  static String? _text(
    CustomFieldDefinition field,
    Object value,
    Map<String, Map<String, String>> termLabels,
  ) => switch ((field.type, value)) {
    (CustomFieldType.text || CustomFieldType.url, final String text)
        when text.isNotEmpty =>
      text,
    (CustomFieldType.number, final num number) => '$number'.replaceAll(
      '.',
      ',',
    ),
    (CustomFieldType.money, final Map<String, Object?> money) => switch ((
      money['amount'],
      money['currency'],
    )) {
      (final int amount, final String currency) => Formatters.money(
        amount,
        currency: currency,
      ),
      _ => null,
    },
    (CustomFieldType.date, final String day) => switch (DateTime.tryParse(
      day,
    )) {
      final date? => Formatters.dateLong(date),
      null => null,
    },
    (CustomFieldType.boolean, final bool flag) => flag ? 'Oui' : 'Non',
    (CustomFieldType.select, final String key) => field.optionLabel(key),
    (CustomFieldType.multiselect, final List<Object?> keys) =>
      keys.isEmpty
          ? null
          : keys.whereType<String>().map(field.optionLabel).join(', '),
    (CustomFieldType.term, final String id) =>
      termLabels[field.vocabulary]?[id] ?? 'Valeur retirée du catalogue',
    _ => null,
  };

  static final RegExp _keyPattern = RegExp(r'^[a-z][a-z_]{0,39}$');

  static String _key(String value) {
    if (!_keyPattern.hasMatch(value)) {
      throw const FormatException('Clé de catalogue invalide');
    }
    return value;
  }

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}
