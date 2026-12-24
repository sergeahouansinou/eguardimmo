import 'package:eguardimmo/features/agency/recovery/models/case_detail.dart';
import 'package:eguardimmo/features/agency/recovery/models/case_filter.dart';
import 'package:eguardimmo/features/agency/recovery/models/case_phase.dart';
import 'package:eguardimmo/features/agency/recovery/models/case_summary.dart';
import 'package:eguardimmo/features/agency/recovery/models/debt_row.dart';
import 'package:eguardimmo/features/agency/recovery/models/recovery_case.dart';
import 'package:eguardimmo/features/agency/recovery/models/recovery_enums.dart';
import 'package:eguardimmo/features/agency/recovery/models/uncased_debts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';

RecoveryCase _case({
  String number = 'RC-2026-0001',
  String status = 'open',
  int amount = 10000,
  String openedOn = '2026-12-01',
  String debtor = 'Camille Hernandez',
  String lease = 'BL-2026-71891',
}) {
  final base =
      (apiObject('agency/people/cases')['data']! as List<Object?>).first!
          as Map<String, Object?>;
  return RecoveryCase.fromJson({
    ...base,
    'number': number,
    'status': status,
    'opened_on': openedOn,
    'debtor': {...(base['debtor']! as Map<String, Object?>), 'name': debtor},
    'lease': {...(base['lease']! as Map<String, Object?>), 'reference': lease},
    'outstanding': {'amount': amount, 'currency': 'EUR'},
  });
}

CaseSummary _summary(RecoveryCase item, CasePhase phase) =>
    CaseSummary(recoveryCase: item, phase: phase, actsCount: 1);

RecoveryAct _act(String type, String day, String created, {String? note}) {
  final base =
      (apiObject('agency/people/acts')['data']! as List<Object?>).first!
          as Map<String, Object?>;
  return RecoveryAct.fromJson({
    ...base,
    'id': '$type$day$created',
    'type': type,
    'performed_on': day,
    'created_at': created,
    'note': note,
  });
}

void main() {
  group('phase d’un dossier', () {
    test('sans diligence : amiable', () {
      expect(CasePhase.of(const []), CasePhase.amicable);
      expect(CasePhase.of([ActType.call, ActType.note]), CasePhase.amicable);
    });

    test('la phase la plus avancée l’emporte', () {
      expect(CasePhase.of([ActType.reminder]), CasePhase.reminder);
      expect(
        CasePhase.of([ActType.reminder, ActType.formalNotice]),
        CasePhase.formalNotice,
      );
      expect(
        CasePhase.of([ActType.bailiffAction, ActType.reminder]),
        CasePhase.litigation,
      );
    });

    test('escalades possibles : phases suivantes seulement', () {
      expect(CasePhase.amicable.escalations, [
        CasePhase.reminder,
        CasePhase.formalNotice,
        CasePhase.litigation,
      ]);
      expect(CasePhase.formalNotice.escalations, [CasePhase.litigation]);
      expect(CasePhase.litigation.escalations, isEmpty);
      expect(
        CasePhase.litigation.escalationLabel,
        'Contentieux (commissaire de justice)',
      );
    });
  });

  group('filtre de la liste', () {
    final plan = _summary(
      _case(status: 'in_plan', number: 'RC-2026-0001'),
      CasePhase.amicable,
    );
    final notice = _summary(
      _case(number: 'RC-2026-0003', debtor: 'Sophie Durand', lease: 'BL-9'),
      CasePhase.formalNotice,
    );
    final closed = _summary(
      _case(status: 'closed', number: 'RC-2026-0004'),
      CasePhase.litigation,
    );
    final uncollectible = _summary(
      _case(status: 'uncollectible', number: 'RC-2026-0006'),
      CasePhase.litigation,
    );

    test('par défaut : dossiers actifs, toutes phases', () {
      const filter = CaseFilter();
      expect(filter.isDefault, isTrue);
      expect(filter.matches(plan, ''), isTrue);
      expect(filter.matches(notice, ''), isTrue);
      expect(filter.matches(closed, ''), isFalse);
      expect(filter.matches(uncollectible, ''), isFalse);
    });

    test('statuts', () {
      expect(
        const CaseFilter(status: CaseStatusFilter.plan).matches(plan, ''),
        isTrue,
      );
      expect(
        const CaseFilter(status: CaseStatusFilter.plan).matches(notice, ''),
        isFalse,
      );
      expect(
        const CaseFilter(status: CaseStatusFilter.closed).matches(closed, ''),
        isTrue,
      );
      expect(
        const CaseFilter(status: CaseStatusFilter.uncollectible)
            .matches(uncollectible, ''),
        isTrue,
      );
      expect(
        const CaseFilter(status: CaseStatusFilter.all).matches(closed, ''),
        isTrue,
      );
    });

    test('phase', () {
      const filter = CaseFilter(phase: CasePhase.formalNotice);
      expect(filter.matches(notice, ''), isTrue);
      expect(filter.matches(plan, ''), isFalse);
    });

    test('recherche : numéro, locataire, bail, sans casse ni espaces', () {
      const filter = CaseFilter();
      expect(filter.matches(notice, ' durand '), isTrue);
      expect(filter.matches(notice, 'bl-9'), isTrue);
      expect(filter.matches(notice, 'rc-2026-0003'), isTrue);
      expect(filter.matches(notice, 'inconnu'), isFalse);
    });

    test('libellé de la puce', () {
      expect(const CaseFilter().label, '');
      expect(const CaseFilter(phase: CasePhase.reminder).label, 'Relance');
      expect(
        const CaseFilter(
          phase: CasePhase.litigation,
          status: CaseStatusFilter.closed,
        ).label,
        'Contentieux · Clôturés',
      );
      expect(
        const CaseFilter(status: CaseStatusFilter.all)
            .copyWith(clearPhase: true)
            .label,
        'Tous',
      );
    });
  });

  group('chiffres de la liste', () {
    final today = DateTime(2026, 12, 22);

    test('calculés sur les dossiers actifs', () {
      final overview = CaseOverview.of([
        _summary(
          _case(amount: 10000, openedOn: '2026-12-12'),
          CasePhase.amicable,
        ),
        _summary(
          _case(status: 'in_plan', amount: 5000, openedOn: '2026-12-02'),
          CasePhase.formalNotice,
        ),
        _summary(
          _case(amount: 2500, openedOn: '2026-12-22'),
          CasePhase.litigation,
        ),
        _summary(
          _case(status: 'closed', amount: 99900, openedOn: '2026-01-01'),
          CasePhase.formalNotice,
        ),
      ], today);
      expect(overview.open, 3);
      expect(overview.plans, 1);
      expect(overview.notices, 1);
      expect(overview.litigations, 1);
      expect(overview.due!.minor, 17500);
      expect(overview.averageDays, 10);
    });

    test('aucun dossier actif : pas de moyenne', () {
      final overview = CaseOverview.of([
        _summary(_case(status: 'closed'), CasePhase.amicable),
      ], today);
      expect(overview.open, 0);
      expect(overview.averageDays, isNull);
      expect(overview.due!.minor, 0);
    });

    test('liste vide : pas de montant', () {
      final overview = CaseOverview.of(const [], today);
      expect(overview.due, isNull);
      expect(overview.open, 0);
    });
  });

  group('détail d’un dossier', () {
    final detail = CaseDetail(
      recoveryCase: _case(),
      acts: [
        _act('call', '2026-12-01', '2026-12-01T09:00:00+00:00'),
        _act('note', '2026-12-10', '2026-12-10T09:00:00+00:00', note: 'B'),
        _act('note', '2026-12-10', '2026-12-10T15:00:00+00:00', note: 'C'),
        _act('note', '2026-12-05', '2026-12-05T09:00:00+00:00', note: 'A'),
        _act('reminder', '2026-12-03', '2026-12-03T09:00:00+00:00'),
      ],
      bundles: const [],
    );

    test('historique : jour puis heure de création, plus récent d’abord', () {
      expect(
        [for (final act in detail.history) act.performedOn.day],
        [10, 10, 5, 3, 1],
      );
      expect(detail.history.first.note, 'C');
    });

    test('notes : seulement les actes de type note', () {
      expect([for (final note in detail.notes) note.note], ['C', 'B', 'A']);
    });

    test('phase déduite des diligences', () {
      expect(detail.phase, CasePhase.reminder);
    });
  });

  group('impayés sans dossier', () {
    DebtBook book(List<Map<String, Object?>> rows) {
      final source = apiObject('agency/people/debts_current');
      return DebtBook(
        rows: [for (final row in rows) DebtRow.fromJson(row)],
        tabs: const {},
        summary: DebtSummary.fromJson(
          (source['meta']! as Map<String, Object?>)['summary']!
              as Map<String, Object?>,
        ),
      );
    }

    Map<String, Object?> row({
      String party = 'solo',
      int amount = 35000,
      Map<String, Object?>? withCase,
    }) {
      final base =
          (apiObject('agency/people/debts_current')['data']! as List<Object?>)
                  .first!
              as Map<String, Object?>;
      return {
        ...base,
        'party': {...(base['party']! as Map<String, Object?>), 'id': party},
        'outstanding': {'amount': amount, 'currency': 'EUR'},
        'case': withCase,
      };
    }

    test('sans dossier : le locataire et le montant sont comptés', () {
      final uncased = UncasedDebts.of(book([row()]));
      expect(uncased.tenants, 1);
      expect(uncased.total.minor, 35000);
    });

    test('un dossier en cours exclut la dette, un dossier clos non', () {
      final uncased = UncasedDebts.of(
        book([
          row(party: 'a', amount: 1000),
          row(
            party: 'b',
            amount: 2000,
            withCase: {
              'id': 'c1',
              'number': 'RC-1',
              'status': 'open',
              'closed_on': null,
              'procedure': false,
            },
          ),
          row(
            party: 'c',
            amount: 4000,
            withCase: {
              'id': 'c2',
              'number': 'RC-2',
              'status': 'closed',
              'closed_on': '2026-10-01',
              'procedure': false,
            },
          ),
          row(party: 'a', amount: 8000),
        ]),
      );
      expect(uncased.tenants, 2);
      expect(uncased.total.minor, 13000);
    });
  });
}
