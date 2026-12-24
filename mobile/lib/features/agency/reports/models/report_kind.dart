import 'hub_period.dart';

/// Rapports que le détail sait afficher : trois chiffres de l'agence et le
/// compte rendu de gestion d'un propriétaire.
enum ReportKind(final String label, final String title) {
  revenue('Loyers et dépenses', 'Loyers et dépenses'),
  aging('Impayés', 'Impayés par ancienneté'),
  occupancy('Occupation', 'Occupation des lots'),
  managementReport('Compte rendu', 'Compte rendu de gestion');

  bool get usesPeriod => this == revenue || this == occupancy;
}

/// `agencyReport` ouvert depuis une carte de chiffres du hub : le rapport
/// choisi, la période affichée et le dernier compte rendu connu (pour l'onglet
/// « Compte rendu »).
class const FigureReportArgs({
  required final ReportKind kind,
  final HubPeriod period = HubPeriod.year,
  final String? reportId,
}) {}
