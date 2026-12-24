import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/owner/viewmodels/report_filters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import 'owner_finance_api.dart';

String _eur(int minor) => Formatters.money(minor, currency: 'EUR');

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = ownerFinanceApi,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openOwner(
  tester,
  RouteName.ownerStatement,
  handler: handler,
  size: size,
  textScale: textScale,
);

FakeHandler _reports(void Function(List<Map<String, Object?>> data) change) =>
    (call) {
      if (call.method == 'GET' && call.path == '/owner/management-reports') {
        final body = apiObject('owner/management_reports');
        change((body['data']! as List<Object?>).cast());
        return body;
      }
      return ownerFinanceApi(call);
    };

Finder _option(String label) => find.descendant(
  of: find.byType(PopupMenuItem<ReportStatusFilter>),
  matching: find.text(label),
);

void main() {
  group('201 · relevés', () {
    testWidgets('totaux de l’année et un relevé par mois', (tester) async {
      await _open(tester);
      expect(find.text('Relevés'), findsWidgets);
      expect(find.text('Net reversé 2026'), findsOneWidget);
      expect(find.text('Honoraires 2026'), findsOneWidget);
      expect(find.text(_eur(64120)), findsWidgets);
      expect(find.text(_eur(5880)), findsWidgets);
      expect(find.text('Rechercher un mois ou un numéro…'), findsOneWidget);
      expect(find.text('Décembre 2026'), findsOneWidget);
      expect(find.text('Novembre 2026'), findsOneWidget);
      expect(find.text('Du 1 déc. au 31 déc. 2026'), findsOneWidget);
      expect(find.text('Du 1 nov. au 30 nov. 2026'), findsOneWidget);
      expect(find.text('Nouveau'), findsNWidgets(2));
      expect(find.text('Publié'), findsNWidgets(2));
      expect(find.text('Loyers encaissés'), findsNWidgets(2));
      expect(find.text(_eur(70000)), findsOneWidget);
      expect(find.text('Net reversé'), findsNWidgets(2));
    });

    testWidgets('honoraires nuls : aucun signe moins devant zéro', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('−${_eur(0)}'), findsNothing);
      expect(find.text('−${_eur(5880)}'), findsOneWidget);
    });

    testWidgets('aucun relevé : état vide', (tester) async {
      await _open(tester, handler: _reports((data) => data.clear()));
      expect(find.text('Aucun relevé'), findsOneWidget);
      expect(
        find.text('L’agence n’a pas encore publié de relevé de gestion.'),
        findsOneWidget,
      );
      expect(find.text('Net reversé 2026'), findsNothing);
    });

    testWidgets('échec du chargement : message puis « Réessayer »', (
      tester,
    ) async {
      var fail = true;
      await _open(
        tester,
        handler: failing(
          ownerFinanceApi,
          (call) => call.path == '/owner/management-reports',
          failure: () => fail,
        ),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Réessayer');
      expect(find.text('Décembre 2026'), findsOneWidget);
    });

    testWidgets('recherche par mois, par numéro, puis aucun résultat', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(find.byType(TextField), 'novembre');
      await tester.pumpAndSettle();
      expect(find.text('Novembre 2026'), findsOneWidget);
      expect(find.text('Décembre 2026'), findsNothing);
      await tester.enterText(find.byType(TextField), 'CR-2027-0002');
      await tester.pumpAndSettle();
      expect(find.text('Décembre 2026'), findsOneWidget);
      expect(find.text('Novembre 2026'), findsNothing);
      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucun relevé trouvé'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou vos filtres.'),
        findsOneWidget,
      );
    });

    testWidgets('statut : compteurs, relevé remplacé et rectificatif', (
      tester,
    ) async {
      await _open(
        tester,
        handler: _reports((data) {
          data[0]['supersedes_id'] = data[1]['id'];
          data[1]['status'] = 'superseded';
        }),
      );
      expect(find.text('Remplacé'), findsOneWidget);
      expect(find.textContaining('remplacé par CR-2027-0002'), findsOneWidget);
      expect(find.textContaining('rectificatif'), findsOneWidget);
      await tester.tap(find.byTooltip('Filtrer par statut'));
      await tester.pumpAndSettle();
      for (final label in ['Tous', 'Nouveaux', 'Consultés', 'Remplacés']) {
        expect(_option(label), findsOneWidget);
      }
      await tester.tap(_option('Remplacés'));
      await tester.pumpAndSettle();
      expect(find.text('Novembre 2026'), findsOneWidget);
      expect(find.text('Décembre 2026'), findsNothing);
    });

    testWidgets('feuille « Filtres » : lus seulement', (tester) async {
      await _open(
        tester,
        handler: _reports((data) {
          data[1]['first_read_at'] = '2027-01-12T08:00:00+00:00';
        }),
      );
      await tapTooltip(tester, 'Filtres');
      expect(find.text('Filtrer les relevés'), findsOneWidget);
      await tester.tap(find.text('Lus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('Novembre 2026'), findsOneWidget);
      expect(find.text('Décembre 2026'), findsNothing);
    });

    testWidgets('feuille « Filtres » : sans travaux puis réinitialiser', (
      tester,
    ) async {
      await _open(tester);
      await tapTooltip(tester, 'Filtres');
      await tester.tap(find.text('Avec travaux'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('Aucun relevé trouvé'), findsOneWidget);
      await tapTooltip(tester, 'Filtres');
      await tester.tap(find.text('Réinitialiser'));
      await tester.pumpAndSettle();
      expect(find.text('Décembre 2026'), findsOneWidget);
    });

    testWidgets('ouvrir un relevé va à sa fiche', (tester) async {
      final app = await _open(tester);
      await tapTooltip(tester, 'Ouvrir le relevé de Décembre 2026');
      expect(
        app.router.current,
        const AppLocation(
          RouteName.ownerStatementDetail,
          ResourceArgs(reportDecember),
        ),
      );
    });

    testWidgets('PDF : téléchargé puis remis à la feuille de partage', (
      tester,
    ) async {
      final app = await _open(tester);
      await tapTooltip(tester, 'Télécharger le relevé de Décembre 2026 en PDF');
      final shared = app.sharer.shared.single;
      expect(shared.fileName, 'Releve-CR-2027-0002.pdf');
      expect(shared.mimeType, 'application/pdf');
      expect(shared.bytes, reportPdf);
      expect(
        app.api.calls.where(
          (c) =>
              c.method == 'DOWNLOAD' &&
              c.path == '/owner/management-reports/$reportDecember/pdf',
        ),
        hasLength(1),
      );
      expect(find.text('Relevé téléchargé en PDF'), findsOneWidget);
    });

    testWidgets('PDF refusé par le serveur : message, rien de partagé', (
      tester,
    ) async {
      final app = await _open(
        tester,
        handler: (call) => call.method == 'DOWNLOAD'
            ? problem(404, 'not_found', 'Relevé introuvable.')
            : ownerFinanceApi(call),
      );
      await tapTooltip(tester, 'Télécharger le relevé de Décembre 2026 en PDF');
      expect(find.text('Relevé introuvable.'), findsOneWidget);
      expect(app.sharer.shared, isEmpty);
    });

    testWidgets('320 px et texte ×1,6 : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(find.text('Relevés'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
