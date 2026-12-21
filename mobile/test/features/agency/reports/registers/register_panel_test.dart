import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/reports/widgets/register_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';
import 'register_api.dart';

Future<FakeApiClient> _pump(
  WidgetTester tester, {
  Map<String, Object?> answers = const {},
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = FakeApiClient(registersApi(answers));
  await tester.pumpWidget(
    Provider<ApiClient>.value(
      value: api,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(body: RegistersPanel(organization: agencyOrgId)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('annuaire : lignes, ouverture de la fiche, aucun débordement', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Plomberie Dossou'), findsOneWidget);
    expect(find.text('Awa Kpossou'), findsOneWidget);
    expect(find.text('Caution'), findsWidgets);

    await tester.tap(find.text('Plomberie Dossou'));
    await tester.pumpAndSettle();
    expect(find.text('+22997000111'), findsOneWidget);
    expect(find.text('contact@plomberie-dossou.example'), findsOneWidget);
    expect(find.text('Résidence des Palmiers'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('annuaire à 320 px, texte agrandi : pas de débordement', (
    tester,
  ) async {
    await _pump(tester, size: const Size(320, 640), textScale: 1.3);
    expect(find.text('Cabinet Syndic Cotonou'), findsOneWidget);
    await tester.tap(find.text('Cabinet Syndic Cotonou'));
    await tester.pumpAndSettle();
    expect(find.text('2 biens suivis'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('annuaire : les archivés se demandent au serveur', (
    tester,
  ) async {
    final api = await _pump(tester);
    await tester.tap(find.text('Archivés'));
    await tester.pumpAndSettle();
    expect(api.calls.last.query?['status'], 'archived');
  });

  testWidgets('annuaire vide : message explicite', (tester) async {
    final empty = {
      ...registersObject('contacts'),
      'data': <Object?>[],
      'counts': {
        'all': 0,
        'craftsman': 0,
        'syndic': 0,
        'guarantor': 0,
        'other': 0,
      },
    };
    await _pump(tester, answers: {'/contacts': empty});
    expect(
      find.text('Aucun contact dans l’annuaire de l’agence.'),
      findsOneWidget,
    );
  });

  testWidgets('annuaire : suite chargée par « Afficher plus »', (tester) async {
    final first = withMeta(
      registersObject('contacts'),
      number: 1,
      last: 2,
      total: 5,
    );
    await _pump(tester, answers: {'/contacts': first});
    expect(find.text('Afficher plus'), findsOneWidget);
  });

  testWidgets('assurances : synthèse en tête, fiche avec rappel', (
    tester,
  ) async {
    await _pump(tester);
    await _tab(tester, 'Assurances');
    expect(find.text('Mariam Sanni, Yves Sanni'), findsOneWidget);
    expect(find.textContaining('Baux suivis'), findsOneWidget);
    expect(find.textContaining('Dépôts à traiter'), findsOneWidget);
    expect(find.text('Manquante'), findsWidgets);

    await tester.tap(find.text('Mariam Sanni, Yves Sanni'));
    await tester.pumpAndSettle();
    expect(find.text('NSIA Bénin'), findsOneWidget);
    expect(find.text('À traiter'), findsOneWidget);
    expect(find.text('Prochain rappel possible'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('assurances à 320 px : pas de débordement', (tester) async {
    await _pump(tester, size: const Size(320, 640), textScale: 1.3);
    await _tab(tester, 'Assurances');
    expect(find.text('Koffi Mensah'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('assurances et préavis refusés (403) : explication du rôle', (
    tester,
  ) async {
    final forbidden = apiProblem('agency/problem_role_forbidden', status: 403);
    await _pump(
      tester,
      answers: {
        '/insurances': forbidden,
        '/insurances/summary': forbidden,
        '/notices': forbidden,
      },
    );
    await _tab(tester, 'Assurances');
    expect(find.textContaining('réservé aux propriétaires'), findsOneWidget);
    expect(
      find.text('Synthèse indisponible', findRichText: true),
      findsNothing,
    );
    expect(find.text('Réessayer'), findsOneWidget);
    await _tab(tester, 'Préavis');
    expect(
      find.textContaining('suivi des préavis est réservé'),
      findsOneWidget,
    );
  });

  testWidgets('préavis : demande à valider et fiche complète', (tester) async {
    await _pump(tester);
    await _tab(tester, 'Préavis');
    expect(find.text('À valider'), findsOneWidget);
    await tester.tap(find.text('Mariam Sanni'));
    await tester.pumpAndSettle();
    expect(find.text('Demande du locataire'), findsOneWidget);
    expect(find.text('Demande déposée par'), findsOneWidget);
    expect(find.text('Non planifié'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('préavis à 320 px : pas de débordement', (tester) async {
    await _pump(tester, size: const Size(320, 640), textScale: 1.3);
    await _tab(tester, 'Préavis');
    expect(find.text('Koffi Mensah'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('documents : analyse en cours signalée, fiche du fichier', (
    tester,
  ) async {
    await _pump(tester);
    await _tab(tester, 'Documents');
    expect(find.text('bail-a12.pdf'), findsOneWidget);
    expect(find.text('Analyse en cours'), findsOneWidget);
    await tester.tap(find.text('bail-a12.pdf'));
    await tester.pumpAndSettle();
    expect(find.text('Bail · BAIL-2026-001'), findsWidgets);
    expect(find.text('Mandant'), findsWidgets);
    expect(find.text('471 Ko'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('documents sans accès : message d’erreur et reprise', (
    tester,
  ) async {
    final forbidden = apiProblem('agency/problem_role_forbidden', status: 403);
    final api = await _pump(tester, answers: {'/documents': forbidden});
    await _tab(tester, 'Documents');
    expect(
      find.textContaining('ne donne pas accès aux documents'),
      findsOneWidget,
    );
    final before = api.calls.length;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(api.calls.length, greaterThan(before));
  });

  testWidgets('documents à 320 px : pas de débordement', (tester) async {
    await _pump(tester, size: const Size(320, 640), textScale: 1.3);
    await _tab(tester, 'Documents');
    expect(find.text('diagnostic-electricite.jpg'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recherche : filtre les lignes déjà chargées', (tester) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField).first, 'plomb');
    await tester.pumpAndSettle();
    expect(find.text('Plomberie Dossou'), findsOneWidget);
    expect(find.text('Awa Kpossou'), findsNothing);
  });
}
