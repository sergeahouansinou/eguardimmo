import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/reports/models/hub_period.dart';
import 'package:eguardimmo/features/agency/reports/models/report_enums.dart';
import 'package:eguardimmo/features/agency/reports/models/report_format.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/period_figure_viewmodel.dart';
import 'package:eguardimmo/features/agency/reports/viewmodels/reports_list_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  final today = DateTime(2026, 12, 21, 12);

  group('HubPeriod', () {
    test('bornes : mois en cours, 3 mois, 12 mois', () {
      expect(HubPeriod.month.range(today), (
        from: '2026-12-01',
        to: '2026-12-31',
      ));
      expect(HubPeriod.quarter.range(today), (
        from: '2026-10-01',
        to: '2026-12-31',
      ));
      expect(HubPeriod.year.range(today), (
        from: '2026-01-01',
        to: '2026-12-31',
      ));
    });

    test('à cheval sur deux années : le mois de départ recule', () {
      final january = DateTime(2027, 1, 10);
      expect(HubPeriod.year.range(january), (
        from: '2026-02-01',
        to: '2027-01-31',
      ));
      expect(HubPeriod.quarter.range(january), (
        from: '2026-11-01',
        to: '2027-01-31',
      ));
    });

    test('libellés affichés sous « Période »', () {
      expect(HubPeriod.month.describe(today), 'Déc. 2026');
      expect(HubPeriod.quarter.describe(today), 'Oct. – déc. 2026');
      expect(HubPeriod.year.describe(today), 'Janv. – déc. 2026');
      expect(
        HubPeriod.year.describe(DateTime(2027, 1, 10)),
        'Févr. 2026 – janv. 2027',
      );
    });
  });

  group('ReportFormat', () {
    test('pourcentage en centièmes de pour cent', () {
      expect(ReportFormat.percentBp(7530), '75,3 %');
      expect(ReportFormat.percentBp(0), '0,0 %');
    });

    test('part : nulle quand le total est nul', () {
      expect(ReportFormat.shareBp(1200, 2150), 5581);
      expect(ReportFormat.shareBp(10, 0), 0);
    });
  });

  group('ReportsListViewModel.kindOf', () {
    test('mois civil, trimestre civil, autre', () {
      expect(
        ReportsListViewModel.kindOf(DateTime(2026, 12), DateTime(2026, 12, 31)),
        ReportPeriodKind.monthly,
      );
      expect(
        ReportsListViewModel.kindOf(DateTime(2026, 10), DateTime(2026, 12, 31)),
        ReportPeriodKind.quarterly,
      );
      expect(
        ReportsListViewModel.kindOf(DateTime(2026, 11), DateTime(2027, 1, 31)),
        ReportPeriodKind.custom,
      );
      expect(
        ReportsListViewModel.kindOf(
          DateTime(2026, 12, 5),
          DateTime(2026, 12, 31),
        ),
        ReportPeriodKind.custom,
      );
    });
  });

  group('PeriodFigureViewModel', () {
    final clock = AppClock(read: () => today);

    test('lit la plage de la période et relit quand elle change', () async {
      final reads = <(String, String)>[];
      final model = PeriodFigureViewModel<int>((from, to) async {
        reads.add((from, to));
        return reads.length;
      }, clock);
      await model.load();
      await model.show(HubPeriod.year);
      expect(reads, [
        ('2026-12-01', '2026-12-31'),
        ('2026-01-01', '2026-12-31'),
      ]);
      expect(model.state.dataOrNull, 2);
    });

    test('même période déjà lue : aucune relecture', () async {
      var reads = 0;
      final model = PeriodFigureViewModel<int>(
        (from, to) async => ++reads,
        clock,
      );
      await model.load();
      await model.show(HubPeriod.month);
      expect(reads, 1);
    });

    test('panne : état en échec, pas de donnée périmée', () async {
      var fail = false;
      final model = PeriodFigureViewModel<int>((from, to) async {
        if (fail) throw problem(500, 'server_error', 'Erreur du serveur.');
        return 1;
      }, clock);
      await model.load();
      fail = true;
      await model.show(HubPeriod.quarter);
      expect(model.state, isA<Failed<int>>());
      expect(model.state.dataOrNull, isNull);
    });
  });
}
