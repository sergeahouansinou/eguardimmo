import '../../../../../core/utils/json_reader.dart';

class const ClosedPeriod({
  required final String id,
  required final String month,
  required final DateTime closedAt,
}) {
  factory ClosedPeriod.fromJson(Map<String, Object?> json) => ClosedPeriod(
    id: Json.string(json, 'id'),
    month: Json.string(json, 'month'),
    closedAt: Json.date(json, 'closed_at'),
  );

  static List<ClosedPeriod> list(Object? body) => [
    for (final entry in Json.dataList(body, 'périodes'))
      ClosedPeriod.fromJson(Json.object(entry, 'période')),
  ]..sort((a, b) => b.month.compareTo(a.month));
}

class const CloseResult(
  final ClosedPeriod period,
  final List<String> warnings,
) {
  factory CloseResult.fromJson(Object? body) {
    final root = Json.object(body, 'clôture');
    return CloseResult(
      ClosedPeriod.fromJson(Json.data(root, 'clôture')),
      Json.strings(root, 'warnings'),
    );
  }
}

enum ClosingBlocker(final String key, final String label) {
  trustFundsGap(
    'trust_funds_gap',
    'Les fonds du compte de tiers ne couvrent pas ce qui est dû.',
  ),
  payoutsInTransitMismatch(
    'payouts_in_transit_mismatch',
    'Les virements en cours ne correspondent pas aux reversements en attente.',
  ),
  bankReconciliationMissing(
    'bank_reconciliation_missing',
    'Un compte bancaire suivi n’a jamais été rapproché.',
  ),
  bankReconciliationStale(
    'bank_reconciliation_stale',
    'Le dernier rapprochement bancaire est trop ancien.',
  );

  static ClosingBlocker parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('Blocage « $key » inconnu'),
  );
}

enum ClosingStepKey(final String key, final String label) {
  rentsCalled('rents_called', 'Loyers appelés'),
  feesComputed('fees_computed', 'Honoraires calculés'),
  collectionsReconciled('collections_reconciled', 'Encaissements rapprochés'),
  arrearsFollowed('arrears_followed', 'Impayés suivis'),
  reportsGenerated('reports_generated', 'Comptes rendus générés'),
  payoutsPrepared('payouts_prepared', 'Reversements préparés'),
  fundsChecked('funds_checked', 'Fonds de tiers vérifiés'),
  periodLocked('period_locked', 'Période verrouillée');

  static ClosingStepKey parse(String key) => values.firstWhere(
    (value) => value.key == key,
    orElse: () => throw FormatException('Étape « $key » inconnue'),
  );
}

class const ClosingStep(final ClosingStepKey key, final bool done) {}

class const ClosingChecklist({
  required final String month,
  required final bool closed,
  required final bool ended,
  required final DateTime? closedThrough,
  required final List<ClosingBlocker> blockers,
  required final List<ClosingStep> steps,
}) {
  factory ClosingChecklist.fromJson(Map<String, Object?> json) =>
      ClosingChecklist(
        month: Json.string(json, 'month'),
        closed: Json.boolean(json, 'closed'),
        ended: Json.boolean(json, 'ended'),
        closedThrough: json['closed_through'] == null
            ? null
            : Json.day(json, 'closed_through'),
        blockers: [
          for (final key in Json.strings(json, 'blockers'))
            ClosingBlocker.parse(key),
        ],
        steps: [
          for (final entry in Json.list(json['steps'], 'steps'))
            ClosingStep(
              ClosingStepKey.parse(
                Json.string(Json.object(entry, 'étape'), 'key'),
              ),
              Json.boolean(Json.object(entry, 'étape'), 'done'),
            ),
        ],
      );

  int get doneCount => steps.where((step) => step.done).length;

  bool get canClose => ended && !closed && blockers.isEmpty;
}
