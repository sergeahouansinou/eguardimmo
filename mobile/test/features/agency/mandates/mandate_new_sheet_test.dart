import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/kit/kit_overlays.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/mandate_dates.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

Finder inSheet(String text) =>
    find.descendant(of: find.byType(KitSheetBody), matching: find.text(text));

Future<MandatesApi> openSheet(
  WidgetTester tester, {
  MandatesApi? server,
}) async {
  final api = server ?? MandatesApi();
  await openMandates(tester, server: api);
  await tester.tap(find.byTooltip('Nouveau mandat'));
  await tester.pumpAndSettle();
  return api;
}

Future<void> chooseOwner(WidgetTester tester) async {
  await tester.tap(inSheet('SCI Delmas'));
  await tester.pumpAndSettle();
}

Future<void> chooseUnit(WidgetTester tester) async {
  await tester.ensureVisible(pickField('Logement'));
  await tester.tap(pickField('Logement'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Résidence Roy · LOT-28755').last);
  await tester.pumpAndSettle();
}

void main() {
  group('feuille Nouveau mandat de gestion', () {
    testWidgets('affiche les champs de la planche, 7 % et 12 mois par défaut', (
      tester,
    ) async {
      await openSheet(tester);
      expect(find.text('Nouveau mandat de gestion'), findsOneWidget);
      for (final label in [
        'Propriétaire (mandant)',
        'Logement',
        'Début',
        'Durée',
        'Commission de gestion',
      ]) {
        expect(fieldLabel(label), findsOneWidget, reason: label);
      }
      expect(inSheet('SCI Delmas'), findsOneWidget);
      expect(inSheet('Édouard Gillet'), findsOneWidget);
      for (final months in ['12 mois', '24 mois', '36 mois']) {
        expect(find.text(months), findsOneWidget, reason: months);
      }
      expect(find.text('% HT'), findsOneWidget);
      expect(
        find.text(
          'Le mandat est créé en brouillon : les logements, les conditions détaillées et la signature se complètent sur sa fiche.',
        ),
        findsOneWidget,
      );
      expect(find.text('Annuler'), findsOneWidget);
      expect(
        tester.widget<TextField>(sheetFields().last).controller!.text,
        '7',
      );
    });

    testWidgets('Annuler referme la feuille sans rien envoyer', (tester) async {
      final server = await openSheet(tester);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.text('Nouveau mandat de gestion'), findsNothing);
      expect(server.writes, isEmpty);
    });

    testWidgets('sans propriétaire, rien n’est envoyé', (tester) async {
      final server = await openSheet(tester);
      await tester.tap(find.text('Créer le mandat'));
      await tester.pumpAndSettle();
      expect(
        find.text('Choisissez le propriétaire (mandant).'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets('sans logement, rien n’est envoyé', (tester) async {
      final server = await openSheet(tester);
      await chooseOwner(tester);
      await tester.tap(find.text('Créer le mandat'));
      await tester.pumpAndSettle();
      expect(
        find.text('Choisissez le premier logement du mandat.'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets('une commission hors de 0 à 20 % est refusée', (tester) async {
      final server = await openSheet(tester);
      await chooseOwner(tester);
      await chooseUnit(tester);
      await tester.enterText(sheetFields().last, '25');
      await tester.tap(find.text('Créer le mandat'));
      await tester.pumpAndSettle();
      expect(
        find.text('La commission doit être comprise entre 0 % et 20 %.'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets('une saisie valide crée le brouillon et recharge la liste', (
      tester,
    ) async {
      final server = await openSheet(tester);
      final readsBefore = server.reads
          .where((c) => c.path.endsWith('/mandates'))
          .length;
      await chooseOwner(tester);
      await chooseUnit(tester);
      await tester.tap(find.text('24 mois'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('12 mois'));
      await tester.pumpAndSettle();
      await tester.enterText(sheetFields().last, '6,5');
      await tester.tap(find.text('Créer le mandat'));
      await tester.pumpAndSettle();
      final call = server.writes.single;
      final body = server.bodyOf(call);
      expect(call.method, 'POST');
      expect(call.path, endsWith('/mandates'));
      expect(body['mandant_party_id'], mandantId);
      expect(body['starts_on'], isoToday());
      expect(body['end_date'], isoLastDayOfTwelveMonths());
      expect(body['currency'], 'EUR');
      expect(body['units'], [
        {'unit_id': unitId},
      ]);
      expect((body['terms']! as Map<String, Object?>)['fee_basis_points'], 650);
      expect(find.text('Nouveau mandat de gestion'), findsNothing);
      expect(
        find.text('Mandat MD-2026-0009 créé en brouillon'),
        findsOneWidget,
      );
      expect(
        server.reads.where((c) => c.path.endsWith('/mandates')).length,
        greaterThan(readsBefore),
      );
    });

    testWidgets('un refus du serveur reste affiché dans la feuille', (
      tester,
    ) async {
      final server = MandatesApi()
        ..script['POST /mandates'] = [
          mandatesProblem('problem_validation', 422),
        ];
      await openSheet(tester, server: server);
      await chooseOwner(tester);
      await chooseUnit(tester);
      await tester.tap(find.text('Créer le mandat'));
      await tester.pumpAndSettle();
      expect(find.text('Nouveau mandat de gestion'), findsOneWidget);
      expect(
        find.text('La date de début est postérieure à la fin.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'sans honoraires par défaut, la création est bloquée et renvoie vers eux',
      (tester) async {
        final server = MandatesApi()
          ..script['GET /mandates/term-defaults'] = [
            mandatesProblem('problem_term_defaults_missing', 404),
          ];
        final (app, _) = await openMandates(tester, server: server);
        await tester.tap(find.byTooltip('Nouveau mandat'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'Les honoraires par défaut de l’agence ne sont pas encore définis',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Créer le mandat'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(server.writes, isEmpty);
        await tester.tap(find.text('Définir les honoraires par défaut'));
        await tester.pumpAndSettle();
        expect(app.router.current.name, RouteName.agencyMandateTerms);
      },
    );

    testWidgets('une panne de chargement propose de réessayer', (tester) async {
      final server = MandatesApi()
        ..script['GET /mandates/term-defaults'] = [networkFailure()];
      await openSheet(tester, server: server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Réessayer'), findsNothing);
      expect(inSheet('SCI Delmas'), findsOneWidget);
    });

    testWidgets('la feuille tient à 320 px à 200 %', (tester) async {
      final api = MandatesApi();
      await openMandates(
        tester,
        server: api,
        size: const Size(320, 800),
        textScale: 2,
      );
      await tester.tap(find.byTooltip('Nouveau mandat'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Nouveau mandat de gestion'), findsOneWidget);
    });
  });
}
