import 'debtor_account.dart';

/// Créance impayée d'un locataire, proposée à l'ouverture d'un dossier.
class const OpenableDebt({
  required final Receivable receivable,
  required final String leaseId,
  required final String leaseReference,
  final String? caseNumber,
}) {
  String get id => receivable.itemId;

  bool get inCase => caseNumber != null;
}
