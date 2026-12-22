import 'exercise.dart';
import 'statement.dart';
import 'statement_overview.dart';

/// Fiche d'un décompte : le décompte, son exercice (bien, période) et, quand
/// la fiche s'ouvre depuis la liste, la ligne qui nomme le locataire.
class const StatementView({
  required final Statement statement,
  required final Exercise exercise,
  final StatementRow? row,
}) {
  String? get tenantName => row?.tenantName;
}
