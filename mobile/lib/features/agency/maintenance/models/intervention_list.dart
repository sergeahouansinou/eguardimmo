import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import '../../models/agency_intervention.dart';

enum InterventionTab(final String label, final String key) {
  open('Ouvertes', 'open'),
  done('Terminées', 'done'),
  archived('Archivées', 'archived'),
}

class const InterventionTabCounts({
  required final int open,
  required final int done,
  required final int archived,
}) {
  factory InterventionTabCounts.fromJson(Map<String, Object?> json) =>
      InterventionTabCounts(
        open: Json.integer(json, 'open'),
        done: Json.integer(json, 'done'),
        archived: Json.integer(json, 'archived'),
      );

  int of(InterventionTab tab) => switch (tab) {
    InterventionTab.open => open,
    InterventionTab.done => done,
    InterventionTab.archived => archived,
  };
}

class const QuoteToSubmit({
  required final String interventionId,
  required final String title,
  required final Money amount,
}) {
  factory QuoteToSubmit.fromJson(Map<String, Object?> json) => QuoteToSubmit(
    interventionId: Json.string(json, 'intervention_id'),
    title: Json.string(json, 'title'),
    amount: Money.fromJson(json, 'amount'),
  );
}

class const InterventionKpis({
  required final int open,
  required final int urgent,
  required final int quotesToSubmit,
  required final int completedLastMonth,
  final QuoteToSubmit? firstQuoteToSubmit,
  final int? averageDays,
}) {
  factory InterventionKpis.fromJson(Map<String, Object?> json) {
    final open = Json.child(json, 'open');
    final quotes = Json.child(json, 'quotes_to_submit');
    final completed = Json.child(json, 'completed_last_month');
    final first = Json.childOrNull(quotes, 'first');
    return InterventionKpis(
      open: Json.integer(open, 'count'),
      urgent: Json.integer(open, 'urgent'),
      quotesToSubmit: Json.integer(quotes, 'count'),
      completedLastMonth: Json.integer(completed, 'count'),
      firstQuoteToSubmit: first == null ? null : QuoteToSubmit.fromJson(first),
      averageDays: Json.integerOrNull(completed, 'average_days'),
    );
  }
}

class const InterventionsPage({
  required final List<AgencyIntervention> items,
  required final InterventionTabCounts tabs,
  required final InterventionKpis kpis,
}) {}
