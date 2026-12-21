/// Arguments de la page de saisie d'un devis : sans `quoteId`, un nouveau
/// devis ; avec, la modification d'un devis encore « Reçu ».
class const QuoteFormArgs(
  final String interventionId, {
  final String? quoteId,
}) {
  static final RegExp _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  bool get isValid =>
      _uuid.hasMatch(interventionId) &&
      (quoteId == null || _uuid.hasMatch(quoteId!));

  @override
  bool operator ==(Object other) =>
      other is QuoteFormArgs &&
      other.interventionId == interventionId &&
      other.quoteId == quoteId;

  @override
  int get hashCode => Object.hash(interventionId, quoteId);
}
