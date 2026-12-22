import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import 'owner_finance_api.dart';

String _eur(int minor) => Formatters.money(minor, currency: 'EUR');

const _unitNovember = '0193a5e1-0000-7000-8000-000000000404';

Future<Harness> _open(
  WidgetTester tester, {
  String month = 'Décembre 2026',
  FakeHandler handler = ownerFinanceApi,
  Size size = const Size(390, 3000),
  double textScale = 1,
}) async {
  final app = await openOwner(
    tester,
    RouteName.ownerStatement,
    handler: handler,
    size: size,
    textScale: textScale,
  );
  await tapTooltip(tester, 'Ouvrir le relevé de $month');
  return app;
}

FakeHandler _november(void Function(Map<String, Object?> data) change) =>
    (call) {
      if (call.method == 'GET' &&
          call.path == '/owner/management-reports/$reportNovember') {
        final body = apiObject('owner/management_report_nov');
        change(body['data']! as Map<String, Object?>);
        return body;
      }
      return ownerFinanceApi(call);
    };

int _marked(Harness app) => app.api.calls
    .where((c) => c.method == 'POST' && c.path.endsWith('/read'))
    .length;

void main() {
  group('202 · fiche d’un relevé', () {
    testWidgets('en-tête et synthèse du serveur', (tester) async {
      await _open(tester);
      expect(find.text('Relevé'), findsOneWidget);
      expect(find.text('Publié'), findsOneWidget);
      expect(find.text('CR-2027-0002'), findsOneWidget);
      expect(find.text(_eur(64120)), findsWidgets);
      expect(find.text('Net reversé · décembre 2026'), findsOneWidget);
      expect(
        find.text(
          'Du 1 déc. au 31 déc. 2026 · Agence du Lac · publié le 10 janv. 2027',
        ),
        findsOneWidget,
      );
      expect(find.text('Synthèse'), findsOneWidget);
      expect(find.text('Solde d’ouverture'), findsOneWidget);
      expect(find.text(_eur(70000)), findsOneWidget);
      expect(find.text('Honoraires de gestion (7,00 % HT)'), findsOneWidget);
      expect(find.text('−${_eur(4900)}'), findsWidgets);
      expect(find.text('TVA sur honoraires'), findsOneWidget);
      expect(find.text('−${_eur(980)}'), findsWidgets);
      expect(find.text('Net reversé le 10 déc.'), findsOneWidget);
      expect(find.text('Solde de clôture'), findsOneWidget);
    });

    testWidgets('relevé non lu : marqué lu une seule fois', (tester) async {
      final app = await _open(tester);
      expect(_marked(app), 1);
    });

    testWidgets('relevé déjà lu : aucun marquage', (tester) async {
      final app = await _open(
        tester,
        month: 'Novembre 2026',
        handler: _november(
          (data) => data['first_read_at'] = '2027-01-12T08:00:00+00:00',
        ),
      );
      expect(_marked(app), 0);
      expect(find.text('CR-2027-0001'), findsOneWidget);
    });

    testWidgets('marquage de lecture refusé : la fiche reste affichée', (
      tester,
    ) async {
      await _open(
        tester,
        handler: (call) => call.method == 'POST' && call.path.endsWith('/read')
            ? problem(500, 'server_error', 'Erreur serveur.')
            : ownerFinanceApi(call),
      );
      expect(find.text('Synthèse'), findsOneWidget);
      expect(find.text('Erreur serveur.'), findsNothing);
    });

    testWidgets('échec du chargement : message puis « Réessayer »', (
      tester,
    ) async {
      var fail = false;
      await openOwner(
        tester,
        RouteName.ownerStatement,
        size: const Size(390, 3000),
        handler: failing(
          ownerFinanceApi,
          (call) => call.path == '/owner/management-reports/$reportDecember',
          failure: () => fail,
        ),
      );
      fail = true;
      await tapTooltip(tester, 'Ouvrir le relevé de Décembre 2026');
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Réessayer');
      expect(find.text('Synthèse'), findsOneWidget);
    });

    testWidgets('par bien : loyer encaissé et honoraires non attribués', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Par bien'), findsOneWidget);
      expect(find.text('Résidence Marchal · LOT-29485'), findsOneWidget);
      expect(find.text('Édouard Pons'), findsOneWidget);
      expect(find.text('Loyer encaissé'), findsOneWidget);
      expect(find.text('Honoraires (TTC)'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('par bien : honoraires attribués, net du bien calculé', (
      tester,
    ) async {
      await _open(
        tester,
        month: 'Novembre 2026',
        handler: _november((data) {
          (data['lines']! as List<Object?>).add({
            'position': 3,
            'kind': 'fee',
            'date': '2026-11-20',
            'unit_id': _unitNovember,
            'lease_id': null,
            'mandate_id': null,
            'label': 'Honoraires',
            'amount': {'amount': 4900, 'currency': 'EUR'},
            'direction': 'debit',
            'intervention_reference': null,
          });
        }),
      );
      expect(find.text(_eur(65100)), findsOneWidget);
      expect(find.text('−${_eur(4900)}'), findsWidgets);
      expect(find.text('—'), findsNothing);
    });

    testWidgets('mouvements : date, libellé et montant signé', (tester) async {
      await _open(tester);
      await tapText(tester, 'Mouvements');
      expect(find.text('Règlement de la facture FA-2026-0001'), findsOneWidget);
      expect(find.text('Reversement validé'), findsOneWidget);
      expect(find.text('−${_eur(64120)}'), findsOneWidget);
      expect(find.text('10 déc.'), findsNWidgets(3));
    });

    testWidgets('quittances : numéro, date d’émission et état', (tester) async {
      await _open(tester, month: 'Novembre 2026');
      await tapText(tester, 'Quittances');
      expect(find.text('QT-2026-0001'), findsOneWidget);
      expect(find.text('Émise le 16 nov. 2026'), findsOneWidget);
      expect(find.text('Payée'), findsOneWidget);
    });

    testWidgets('quittances : aucune sur ce relevé', (tester) async {
      await _open(tester);
      await tapText(tester, 'Quittances');
      expect(find.text('Aucune quittance sur ce relevé.'), findsOneWidget);
    });

    testWidgets('« Télécharger le PDF » remet le fichier au partage', (
      tester,
    ) async {
      final app = await _open(tester);
      await tapText(tester, 'Télécharger le PDF');
      final shared = app.sharer.shared.single;
      expect(shared.fileName, 'Releve-CR-2027-0002.pdf');
      expect(shared.bytes, reportPdf);
      expect(find.text('Relevé CR-2027-0002 téléchargé'), findsOneWidget);
    });

    testWidgets('PDF refusé : message, rien de partagé', (tester) async {
      final app = await _open(
        tester,
        handler: (call) => call.method == 'DOWNLOAD'
            ? problem(404, 'not_found', 'Relevé introuvable.')
            : ownerFinanceApi(call),
      );
      await tapText(tester, 'Télécharger le PDF');
      expect(find.text('Relevé introuvable.'), findsOneWidget);
      expect(app.sharer.shared, isEmpty);
    });

    testWidgets('320 px et texte ×1,6 : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 3000), textScale: 1.6);
      expect(find.text('Synthèse'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320 px et texte ×1,6 : mouvements sans débordement', (
      tester,
    ) async {
      await _open(tester, size: const Size(320, 3000), textScale: 1.6);
      await tapText(tester, 'Mouvements');
      expect(tester.takeException(), isNull);
    });
  });
}
