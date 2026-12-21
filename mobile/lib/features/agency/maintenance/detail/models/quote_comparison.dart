import '../../../models/intervention_detail.dart';
import '../../../models/intervention_parts.dart';

/// Un devis face aux autres : écart en unités mineures avec le moins cher et
/// avec le plafond du mandat (null quand le mandat n'en fixe pas).
class const QuoteComparison({
  required final InterventionQuote quote,
  required final int gapToCheapest,
  final int? gapToCeiling,
}) {
  bool get isCheapest => gapToCheapest == 0;

  static List<QuoteComparison> of(InterventionDetail detail) {
    final quotes = [
      for (final quote in detail.quotes)
        if (quote.status.acceptable || quote.status == QuoteStatus.accepted)
          quote,
    ]..sort((a, b) => a.totalGross.minor.compareTo(b.totalGross.minor));
    if (quotes.isEmpty) return const [];
    final cheapest = quotes.first.totalGross.minor;
    final ceiling = detail.ceiling?.minor;
    return [
      for (final quote in quotes)
        QuoteComparison(
          quote: quote,
          gapToCheapest: quote.totalGross.minor - cheapest,
          gapToCeiling: ceiling == null
              ? null
              : quote.totalGross.minor - ceiling,
        ),
    ];
  }
}
