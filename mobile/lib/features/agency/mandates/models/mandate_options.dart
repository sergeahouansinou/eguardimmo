import '../../../../core/utils/json_reader.dart';

class const PartyOption({
  required final String id,
  required final String name,
  required final bool isCompany,
  final String? email,
}) {
  factory PartyOption.fromJson(Map<String, Object?> json) => PartyOption(
    id: Json.string(json, 'id'),
    name: Json.string(json, 'display_name'),
    isCompany: Json.string(json, 'kind') == 'company',
    email: Json.stringOrNull(json, 'primary_email'),
  );
}

class const UnitOption({
  required final String id,
  required final String reference,
  required final String propertyName,
}) {
  factory UnitOption.fromJson(Map<String, Object?> json) => UnitOption(
    id: Json.string(json, 'id'),
    reference: Json.string(json, 'reference'),
    propertyName: Json.string(Json.child(json, 'property'), 'name'),
  );

  String get label => '$propertyName · $reference';
}

class const MandateTypeOption({
  required final String id,
  required final String label,
}) {
  factory MandateTypeOption.fromJson(Map<String, Object?> json) {
    final labels = Json.child(json, 'labels');
    final key = Json.string(json, 'key');
    final fr = labels['fr'];
    return MandateTypeOption(
      id: Json.string(json, 'id'),
      label: fr is String
          ? fr
          : labels.values.whereType<String>().firstOrNull ?? key,
    );
  }
}
