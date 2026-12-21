import '../../../../core/utils/json_reader.dart';

/// Métier : terme du vocabulaire `intervention_nature`.
class const TradeTerm({
  required final String id,
  required final String label,
  required final bool selectable,
}) {
  factory TradeTerm.fromJson(Map<String, Object?> json) => TradeTerm(
    id: Json.string(json, 'id'),
    label: Json.string(Json.child(json, 'labels'), 'fr'),
    selectable:
        !Json.boolean(json, 'archived') && !Json.boolean(json, 'hidden'),
  );

  static const inactiveLabel = 'Métier inactif';
}

String tradeLabels(List<String> ids, List<TradeTerm> terms) {
  final byId = {for (final term in terms) term.id: term.label};
  return ids.map((id) => byId[id] ?? TradeTerm.inactiveLabel).join(' · ');
}
