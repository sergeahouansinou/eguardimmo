import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import 'owner_finance_api.dart';
import 'owner_property_api.dart';

const _titleA1 = 'Résidence Les Filaos · A1';
const _titleC3 = 'Résidence Les Filaos · C3';

String _xof(int minor) => Formatters.money(minor, currency: 'XOF');

Future<Harness> _open(
  WidgetTester tester, {
  String title = _titleA1,
  FakeHandler handler = ownerFinanceApi,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) async {
  final app = await openOwner(
    tester,
    RouteName.ownerProperties,
    handler: handler,
    size: size,
    textScale: textScale,
  );
  await tapText(tester, title);
  return app;
}

Future<void> _tab(WidgetTester tester, String label) => tapText(tester, label);

void main() {
  group('200 · fiche d’un bien', () {
    testWidgets('en-tête, mois et mandat du serveur', (tester) async {
      await _open(tester);
      expect(find.text('Bien'), findsOneWidget);
      expect(find.text('Loué'), findsOneWidget);
      expect(find.text('Encaissé ce mois'), findsOneWidget);
      expect(find.text('14 avenue de la Marina, 98000 Monaco'), findsOneWidget);
      expect(find.text('65 m²'), findsOneWidget);
      expect(find.text('2e étage'), findsOneWidget);
      expect(find.text('Pauline Martin'), findsOneWidget);
      expect(find.text('Novembre 2026'), findsOneWidget);
      expect(find.text('Loyer appelé'), findsOneWidget);
      expect(find.text(_xof(700000)), findsWidgets);
      expect(find.text('Payé'), findsOneWidget);
      expect(find.text('M-2026-0001'), findsOneWidget);
      expect(find.text('Actif'), findsOneWidget);
      expect(find.text('Bien couvert depuis'), findsOneWidget);
      expect(find.text('7,00 % HT'), findsOneWidget);
      expect(find.text('le 5 de chaque mois'), findsOneWidget);
      expect(find.text('31 déc. 2028 · préavis 3 mois'), findsOneWidget);
    });

    testWidgets('bien vacant : aucun loyer appelé', (tester) async {
      await _open(tester, title: _titleC3);
      expect(find.text('Vacant'), findsOneWidget);
      expect(find.text('Aucun locataire'), findsOneWidget);
      expect(
        find.text('Aucun loyer appelé en novembre 2026 pour ce bien.'),
        findsOneWidget,
      );
      expect(find.text('Loyer appelé'), findsNothing);
    });

    testWidgets('bien sans mandat : message à la place du mandat', (
      tester,
    ) async {
      await _open(
        tester,
        handler: (call) =>
            call.method == 'GET' && call.path == '/owner/mandates'
            ? {
                'data': <Object?>[],
                'meta': {'next_cursor': null},
              }
            : ownerFinanceApi(call),
      );
      expect(
        find.text('Aucun mandat ne couvre ce bien actuellement.'),
        findsOneWidget,
      );
      expect(find.text('Demander la fin du mandat'), findsNothing);
      await _tab(tester, 'Documents');
      expect(
        find.text(
          'Aucun mandat ne couvre ce bien : aucun document à afficher.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('échec du chargement : message puis « Réessayer »', (
      tester,
    ) async {
      var fail = false;
      final app = await openOwner(
        tester,
        RouteName.ownerProperties,
        handler: failing(
          ownerFinanceApi,
          (call) => call.path == '/owner/mandates',
          failure: () => fail,
        ),
        size: const Size(390, 2400),
      );
      fail = true;
      await tapText(tester, _titleA1);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await tapText(tester, 'Réessayer');
      expect(find.text('M-2026-0001'), findsOneWidget);
      expect(app.router.current.name, RouteName.ownerProperty);
    });

    testWidgets('onglet Loyers : mois précédents et honoraires', (
      tester,
    ) async {
      await _open(tester);
      await _tab(tester, 'Loyers');
      expect(find.text('Octobre 2026'), findsOneWidget);
      expect(find.text(_xof(651000)), findsWidgets);
      expect(find.text('Honoraires (7,00 % HT)'), findsWidgets);
      expect(
        find.text('Novembre 2026 sera ajouté à la publication du relevé.'),
        findsOneWidget,
      );
    });

    testWidgets('onglet Loyers : échec puis reprise', (tester) async {
      var fail = false;
      await _open(
        tester,
        handler: failing(
          ownerFinanceApi,
          (call) => call.path.startsWith('/owner/rent/2026-10'),
          failure: () => fail,
        ),
      );
      fail = true;
      await _tab(tester, 'Loyers');
      expect(find.textContaining('Connexion impossible'), findsWidgets);
      fail = false;
      await tapText(tester, 'Réessayer');
      expect(find.text('Octobre 2026'), findsOneWidget);
    });

    testWidgets('onglet Documents : le mandat se télécharge', (tester) async {
      final app = await _open(tester);
      await _tab(tester, 'Documents');
      expect(find.text('mandat-gestion-2026.pdf'), findsOneWidget);
      await tapTooltip(tester, 'Télécharger mandat-gestion-2026.pdf');
      expect(app.sharer.shared.single.fileName, 'mandat-gestion-2026.pdf');
      expect(app.sharer.shared.single.bytes, pdfBytes);
    });

    testWidgets('« Écrire à l’agence » empile la messagerie avec retour', (
      tester,
    ) async {
      final app = await _open(tester);
      final before = app.router.stack;
      await tapText(tester, 'Écrire à l’agence');
      expect(app.router.stack, [
        ...before,
        const AppLocation(RouteName.agencyMessages),
      ]);
      await tester.tap(find.bySemanticsLabel('Retour'));
      await tester.pumpAndSettle();
      expect(app.router.stack, before);
    });

    testWidgets('fin de mandat : demande envoyée puis annulée', (tester) async {
      final app = await _open(tester);
      await tapText(tester, 'Demander la fin du mandat');
      expect(find.text('Fin du mandat'), findsWidgets);
      await tester.enterText(find.byType(TextField).last, 'Vente du bien');
      await tapText(tester, 'Envoyer la demande');
      final post = app.api.calls.singleWhere(
        (c) => c.method == 'POST' && c.path.endsWith('/end-request'),
      );
      expect(post.body, {'reason': 'Vente du bien'});
      expect(find.text('Demande transmise à l’agence'), findsOneWidget);
      expect(find.text('Annuler ma demande'), findsOneWidget);
      expect(find.text('Demander la fin du mandat'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tapText(tester, 'Annuler ma demande');
      expect(
        app.api.calls.where(
          (c) => c.method == 'DELETE' && c.path.endsWith('/end-request'),
        ),
        hasLength(1),
      );
      expect(find.text('Demande annulée'), findsOneWidget);
      expect(find.text('Demander la fin du mandat'), findsOneWidget);
    });

    testWidgets('fin de mandat : « Annuler » dans la boîte n’écrit rien', (
      tester,
    ) async {
      final app = await _open(tester);
      await tapText(tester, 'Demander la fin du mandat');
      await tapText(tester, 'Annuler');
      expect(
        app.api.calls.where((c) => c.path.endsWith('/end-request')),
        isEmpty,
      );
    });

    testWidgets('fin de mandat refusée par le serveur : message visible', (
      tester,
    ) async {
      final app = await _open(
        tester,
        handler: (call) =>
            call.method == 'POST' && call.path.endsWith('/end-request')
            ? problem(
                409,
                'end_request_exists',
                'Une demande est déjà en cours.',
              )
            : ownerFinanceApi(call),
      );
      await tapText(tester, 'Demander la fin du mandat');
      await tapText(tester, 'Envoyer la demande');
      expect(find.text('Une demande est déjà en cours.'), findsOneWidget);
      expect(find.text('Demander la fin du mandat'), findsOneWidget);
      expect(app.router.current.name, RouteName.ownerProperty);
    });

    testWidgets('320 px et texte ×1,6 : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(find.text('Bien'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320 px et texte ×1,6 : onglet Loyers sans débordement', (
      tester,
    ) async {
      await _open(tester, size: const Size(320, 2400), textScale: 1.6);
      await _tab(tester, 'Loyers');
      expect(tester.takeException(), isNull);
    });
  });
}
