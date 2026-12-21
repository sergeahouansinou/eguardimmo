import '../../common/models/charges_choices.dart';
import 'charge_key.dart';
import 'exercise.dart';

/// Fiche d'exercice : l'exercice, les clés de répartition du bien et ses lots
/// (pour nommer la cible de chaque poste).
class const ExerciseView({
  required final ExerciseDetail detail,
  required final List<ChargeKey> keys,
  required final List<UnitChoice> units,
}) {
  ExerciseView withDetail(ExerciseDetail value) =>
      ExerciseView(detail: value, keys: keys, units: units);

  String targetLabel(ExerciseItem item) {
    final keyId = item.keyId;
    if (keyId != null) {
      final key = keys.where((k) => k.id == keyId).firstOrNull;
      return key == null ? 'Clé de répartition' : 'Clé : ${key.label}';
    }
    final unit = units.where((u) => u.id == item.unitId).firstOrNull;
    return unit == null ? 'Lot' : 'Lot ${unit.reference}';
  }
}
