import 'exercise.dart';
import 'statement_summary.dart';

/// Aperçu d'un bail dans l'exercice calculé : son décompte, ou la raison pour
/// laquelle le bail n'est pas régularisé.
class const RegularizationPreview({
  required final String exerciseId,
  required final int itemCount,
  required final int statementCount,
  required final StatementSummary? statement,
  required final ExcludedLease? excluded,
}) {
  factory RegularizationPreview.of(ExerciseDetail detail, String leaseId) =>
      RegularizationPreview(
        exerciseId: detail.exercise.id,
        itemCount: detail.items.length,
        statementCount: detail.statements.length,
        statement: detail.statements
            .where((statement) => statement.leaseId == leaseId)
            .firstOrNull,
        excluded: detail.excluded
            .where((excluded) => excluded.leaseId == leaseId)
            .firstOrNull,
      );

  bool get hasItems => itemCount > 0;
}
