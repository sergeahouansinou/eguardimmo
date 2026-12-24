import 'case_phase.dart';
import 'recovery_enums.dart';

class const EscalateCommand({
  required final CasePhase phase,
  final String note = '',
}) {}

class const ActCommand({
  required final ActType type,
  required final DateTime performedOn,
  final String note = '',
  final String reference = '',
  final bool startPlan = false,
}) {}

class const CloseCommand({
  required final CaseStatus status,
  required final String reason,
}) {}

/// Motifs proposés à la clôture, selon l'issue choisie.
abstract final class CloseReasons() {
  static const closed = [
    'Payé intégralement',
    'Plan d’apurement terminé',
    'Abandon de créance',
    'Résolution juridique',
  ];

  static const uncollectible = [
    'Locataire insolvable',
    'Locataire introuvable',
    'Créance prescrite',
  ];

  static List<String> of(CaseStatus status) =>
      status == CaseStatus.uncollectible ? uncollectible : closed;

  static String outcomeLabel(CaseStatus status) =>
      status == CaseStatus.uncollectible ? 'Irrécouvrable' : 'Clôturé';
}
