import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/app_choice_chip.dart';
import 'package:eguardimmo/core/widgets/tab_bar/shell_tab_bar.dart';
import 'package:eguardimmo/features/agency/widgets/agency_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/agency_api.dart';
import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import 'properties/properties_api.dart';

Future<Harness> _open(
  WidgetTester tester, {
  String path = RouteName.agencyHome,
  FakeHandler handler = agencyApi,
  Size size = const Size(390, 3200),
  double textScale = 1,
  List<Map<String, Object?>>? profiles,
  bool selectAgency = true,
  Map<String, Object> preferences = const {},
}) async {
  final app = await pumpApp(
    tester,
    preferences: preferences,
    handler: handler,
    size: size,
    textScale: textScale,
    profiles: profiles ?? [Fixtures.organizationProfile(kind: 'agency')],
  );
  if (selectAgency) {
    await tester.tap(profileButton('Voyageur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agence Rhône Immo'));
    await tester.pumpAndSettle();
  }
  if (path != RouteName.agencyHome) {
    app.router.go(path);
    await tester.pumpAndSettle();
  }
  return app;
}

Object? _withLeaseDetail(RecordedCall call) {
  final path = call.path;
  if (call.method == 'GET' &&
      RegExp(r'/leases/[0-9a-f-]{36}$').hasMatch(path)) {
    return apiFixture('agency/leases/lease_signed');
  }
  if (call.method == 'GET' &&
      RegExp(r'/leases/[0-9a-f-]{36}/terms$').hasMatch(path)) {
    return apiFixture('agency/leases/lease_terms');
  }
  if (call.method == 'GET' &&
      RegExp(r'/reporting/leases/[0-9a-f-]{36}$').hasMatch(path)) {
    return apiFixture('agency/leases/detail_tenancy');
  }
  if (call.method == 'GET' &&
      RegExp(r'/rent/leases/[0-9a-f-]{36}/balance$').hasMatch(path)) {
    return apiFixture('agency/leases/detail_balance');
  }
  return agencyApi(call);
}

Object? Function(RecordedCall) _propertyDetailHandler() {
  final properties = PropertiesApi();
  return (call) {
    if (call.method == 'GET' &&
        RegExp(r'/properties/[0-9a-f-]{36}$').hasMatch(call.path)) {
      return propertiesFixture('property_roy');
    }
    if (call.method == 'GET' && call.path.endsWith('/properties')) {
      return agencyApi(call);
    }
    return properties.call(call);
  };
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('accueil : indicateurs, reversements et alertes de l’API', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(app.router.current, const AppLocation(RouteName.agencyHome));
    expect(find.text('Encaissé'), findsOneWidget);
    expect(find.text('97,1 % du dû'), findsOneWidget);
    expect(find.text('Awa Diallo'), findsOneWidget);
    expect(find.text('Propriétaire sans nom'), findsOneWidget);
    expect(find.text('Mandats à renouveler'), findsOneWidget);
    expect(find.textContaining('MG-2026-0001'), findsOneWidget);
    expect(find.text('Certificats à renouveler'), findsOneWidget);
    expect(
      app.api.calls.map((c) => c.path).where((p) => p.contains('/org/')),
      everyElement(startsWith('/org/$agencyOrgId/')),
    );
  });

  testWidgets('accueil : santé du parc, semaine et dépenses', (tester) async {
    final app = await _open(tester);
    expect(find.text('Santé du parc'), findsOneWidget);
    expect(find.text('90,9 %'), findsOneWidget);
    expect(find.text('40 biens loués'), findsOneWidget);
    expect(find.text('Baux se terminant sous 90 jours'), findsOneWidget);
    expect(find.text('Cette semaine'), findsOneWidget);
    expect(find.text('Dépenses'), findsOneWidget);
    expect(find.text('En direct'), findsNothing);
    expect(find.text('6 non lus'), findsOneWidget);
    expect(find.textContaining('ientôt'), findsNothing);
    final planning = app.api.calls.firstWhere(
      (c) => c.path.endsWith('/planning/events'),
    );
    expect(planning.query?['from'], '2026-11-15');
  });

  testWidgets('accueil : un bloc refusé (403) disparaît sans bruit', (
    tester,
  ) async {
    await _open(
      tester,
      handler: (call) => call.path.endsWith('/planning/events')
          ? problem(403, 'role_forbidden', 'Réservé aux administrateurs.')
          : agencyApi(call),
    );
    expect(find.text('Cette semaine'), findsNothing);
    expect(find.text('Réservé aux administrateurs.'), findsNothing);
    expect(find.text('Santé du parc'), findsOneWidget);
  });

  testWidgets('accueil : accès messagerie et notifications', (tester) async {
    final app = await _open(tester);
    await _tapText(tester, 'Messagerie');
    expect(app.router.current, const AppLocation(RouteName.agencyMessages));
  });

  testWidgets('accueil à 320 px et texte agrandi : aucun débordement', (
    tester,
  ) async {
    await _open(tester, size: const Size(320, 640), textScale: 1.6);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '403 sur une carte : message du serveur, autres cartes intactes',
    (tester) async {
      await _open(
        tester,
        handler: (call) => call.path.endsWith('/agency-payouts')
            ? problem(403, 'forbidden', 'Rôle insuffisant pour cette carte.')
            : agencyApi(call),
      );
      expect(find.text('Rôle insuffisant pour cette carte.'), findsOneWidget);
      expect(find.text('97,1 % du dû'), findsOneWidget);
      expect(find.text('Awa Diallo'), findsNothing);
    },
  );

  testWidgets('échec réseau : message et reprise sur la carte', (tester) async {
    var fail = true;
    await _open(
      tester,
      handler: (call) => call.path.endsWith('/agency-payouts') && fail
          ? networkFailure()
          : agencyApi(call),
    );
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(find.text('Awa Diallo'), findsNothing);
    fail = false;
    await tester.ensureVisible(find.text('Réessayer'));
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Awa Diallo'), findsOneWidget);
  });

  testWidgets('aucune alerte : « Rien à signaler »', (tester) async {
    await _open(
      tester,
      handler: (call) => call.path.endsWith('/agency-alerts')
          ? {
              'data': {
                'mandates_to_renew': {'count': 0, 'next': <Object?>[]},
                'certificates_to_renew': 0,
                'reports_due': {
                  'period': {'start': '2026-10-01', 'end': '2026-10-31'},
                  'count': 0,
                  'mandant_ids': <Object?>[],
                },
              },
            }
          : agencyApi(call),
    );
    expect(find.text('Rien à signaler pour le moment.'), findsOneWidget);
  });

  testWidgets('sans profil agence actif : choix de l’agence, aucune requête', (
    tester,
  ) async {
    final app = await _open(
      tester,
      path: RouteName.agencyUnpaid,
      selectAgency: false,
    );
    expect(find.text('Choisissez votre agence'), findsOneWidget);
    expect(app.api.calls.where((c) => c.path.startsWith('/org/')), isEmpty);
  });

  testWidgets('impayés : triés par retard, total et dossier', (tester) async {
    await _open(tester, path: RouteName.agencyUnpaid);
    expect(find.text('72 jours de retard'), findsOneWidget);
    expect(find.text('11 jours de retard'), findsOneWidget);
    expect(find.text('Célina Barre'), findsWidgets);
    expect(find.text('Créances en retard'), findsOneWidget);
    expect(find.textContaining('Reste dû'), findsWidgets);
    final late = tester.getTopLeft(find.text('72 jours de retard')).dy;
    final recent = tester.getTopLeft(find.text('11 jours de retard')).dy;
    expect(late, lessThan(recent));
  });

  testWidgets('impayés : l’icône d’en-tête ouvre le recouvrement', (
    tester,
  ) async {
    await _open(tester, path: RouteName.agencyUnpaid);
    await tester.tap(find.byTooltip('Recouvrement'));
    await tester.pumpAndSettle();
    expect(find.text('Recouvrements'), findsOneWidget);
  });

  testWidgets('impayés : aucun impayé, état vide', (tester) async {
    await _open(
      tester,
      path: RouteName.agencyUnpaid,
      handler: (call) => call.path.endsWith('/recovery/unpaid')
          ? {
              'data': <Object?>[],
              'meta': {'next_after': null},
            }
          : agencyApi(call),
    );
    expect(
      find.text('Aucun impayé : toutes les échéances sont à jour.'),
      findsOneWidget,
    );
  });

  testWidgets('impayés : 403 affiché avec reprise', (tester) async {
    await _open(
      tester,
      path: RouteName.agencyUnpaid,
      handler: (call) => call.path.endsWith('/recovery/unpaid')
          ? problem(403, 'forbidden', 'Recouvrement non inclus dans l’offre.')
          : agencyApi(call),
    );
    expect(find.text('Recouvrement non inclus dans l’offre.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('interventions : liste, filtres envoyés au serveur', (
    tester,
  ) async {
    final app = await _open(tester, path: RouteName.agencyInterventions);
    expect(find.text('Signalée'), findsWidgets);
    expect(find.text('Facturée'), findsWidgets);
    expect(find.text('Ramonage du Port SARL'), findsNothing);
    expect(find.textContaining('Ramonage du Port SARL'), findsOneWidget);
    expect(find.textContaining('Lecture seule'), findsNothing);

    await tester.tap(find.byTooltip('Filtrer par statut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devis à approuver').last);
    await tester.pumpAndSettle();
    final calls = app.api.calls
        .where((c) => c.path.endsWith('/interventions'))
        .toList();
    expect(calls.last.query?['status'], 'awaiting_approval');
  });

  testWidgets('interventions : filtre sans résultat, état vide', (
    tester,
  ) async {
    await _open(
      tester,
      path: RouteName.agencyInterventions,
      handler: (call) =>
          call.path.endsWith('/interventions') &&
              call.query?['status'] == 'in_progress'
          ? {
              'data': <Object?>[],
              'meta':
                  (apiObject('agency/interventions')['meta']!
                      as Map<String, Object?>),
            }
          : agencyApi(call),
    );
    await tester.tap(find.byTooltip('Filtrer par statut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('En cours').last);
    await tester.pumpAndSettle();
    expect(find.text('Aucune intervention avec ce statut.'), findsOneWidget);
  });

  testWidgets('portefeuille : biens puis baux filtrés par phase', (
    tester,
  ) async {
    final app = await _open(tester, path: RouteName.agencyPortfolio);
    expect(find.text('Résidence Roy'), findsOneWidget);
    expect(find.text('Villa des Pins'), findsOneWidget);
    expect(find.textContaining('6 lots actifs'), findsOneWidget);
    expect(find.textContaining('1 lot actif'), findsOneWidget);
    expect(find.byTooltip('Affichage'), findsOneWidget);
    expect(find.text('Affichage'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Biens'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baux').last);
    await tester.pumpAndSettle();
    expect(find.text('Édouard Gillet, Léa Gillet'), findsOneWidget);
    expect(find.text('Aucun locataire renseigné'), findsOneWidget);
    final lease = app.api.calls.where((c) => c.path.endsWith('/leases')).last;
    expect(lease.query?['phase'], 'running');

    await _tapText(tester, 'Terminés');
    final ended = app.api.calls.where((c) => c.path.endsWith('/leases')).last;
    expect(ended.query?['phase'], 'ended');
  });

  testWidgets('barre d’onglets : Pouls, Impayés, Interventions, Biens, Menu', (
    tester,
  ) async {
    final app = await _open(tester);
    final bar = find.byType(NavigationBar);
    for (final label in [
      'Pouls',
      'Impayés',
      'Interventions',
      'Biens',
      'Menu',
    ]) {
      expect(
        find.descendant(of: bar, matching: find.text(label)),
        findsOneWidget,
      );
    }
    await tester.tap(find.descendant(of: bar, matching: find.text('Impayés')));
    await tester.pumpAndSettle();
    expect(app.router.current, const AppLocation(RouteName.agencyUnpaid));
    await tester.tap(
      find.descendant(of: bar, matching: find.text('Interventions')),
    );
    await tester.pumpAndSettle();
    expect(
      app.router.current,
      const AppLocation(RouteName.agencyInterventions),
    );
    await tester.tap(find.descendant(of: bar, matching: find.text('Biens')));
    await tester.pumpAndSettle();
    expect(app.router.current, const AppLocation(RouteName.agencyPortfolio));
  });

  testWidgets(
    'iPhone : l’agence a la barre flottante, le menu défile au-dessus',
    (tester) async {
      final app = await _open(tester);
      expect(find.byType(NavigationBar), findsNothing);
      final bar = find.byType(ShellTabBar);
      expect(
        tester.getBottomLeft(find.byType(Scrollable).last).dy,
        greaterThan(tester.getTopLeft(bar).dy),
        reason: 'le contenu passe sous la barre',
      );
      await tester.tap(find.descendant(of: bar, matching: find.text('Menu')));
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.agencyMenu));
      final last = find.text('Aide et support');
      await tester.scrollUntilVisible(
        last,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(last).dy,
        lessThan(tester.getTopLeft(bar).dy),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('accueil : la tuile « En retard » ouvre l’onglet Impayés', (
    tester,
  ) async {
    final app = await _open(tester);
    await _tapText(tester, 'En retard');
    expect(app.router.current, const AppLocation(RouteName.agencyUnpaid));
  });

  testWidgets('accueil : en-tête de la personne, phrase du jour, sans SeBook', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Jeanne Martin'), findsOneWidget);
    expect(find.text('JM'), findsOneWidget);
    expect(find.text('SeBook'), findsNothing);
    expect(find.text('Bonjour Jeanne,'), findsOneWidget);
    expect(
      find.textContaining(
        '1 locataire en retard, 4 baux à renouveler.',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('déconnecté : invitation à se connecter, aucune requête', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: agencyApi,
      location: RouteName.agencyHome,
      signedIn: false,
    );
    expect(find.text('Connexion requise'), findsOneWidget);
    expect(app.api.calls.where((c) => c.path.startsWith('/org/')), isEmpty);
  });

  group('affichage des listes', () {
    testWidgets(
      'impayés : recherche, mode compact conservé, fiche au toucher',
      (tester) async {
        await _open(tester, path: RouteName.agencyUnpaid);
        expect(find.text('72 jours de retard'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'barre');
        await tester.pumpAndSettle();
        expect(find.text('Célina Barre'), findsWidgets);

        await tester.enterText(find.byType(TextField), 'zzz');
        await tester.pumpAndSettle();
        expect(
          find.text('Aucun élément ne correspond à ces critères.'),
          findsOneWidget,
        );
        await tester.enterText(find.byType(TextField), '');
        await tester.pumpAndSettle();

        await _tapText(tester, 'Affichage');
        await _tapText(tester, 'Compact');
        await _tapText(tester, 'Terminé');
        expect(find.byType(UnpaidCard), findsNothing);
        expect(find.textContaining('de retard ·'), findsWidgets);

        await tester.tap(find.textContaining('de retard ·').first);
        await tester.pumpAndSettle();
        expect(find.text('Créance'), findsWidgets);
        expect(find.text('Rattachement'), findsOneWidget);
      },
    );

    testWidgets('impayés : le mode choisi est relu au prochain affichage', (
      tester,
    ) async {
      await _open(
        tester,
        path: RouteName.agencyUnpaid,
        preferences: {'affichage.agence.impayes': '{"mode":"compact"}'},
      );
      expect(find.byType(UnpaidCard), findsNothing);
      expect(find.textContaining('de retard ·'), findsWidgets);
    });

    testWidgets('biens : fiche du bien au toucher', (tester) async {
      await _open(
        tester,
        path: RouteName.agencyPortfolio,
        handler: _propertyDetailHandler(),
      );
      await tester.tap(find.text('Résidence Roy'));
      await tester.pumpAndSettle();
      expect(find.text('Détails'), findsOneWidget);
    });

    testWidgets('baux : fiche du bail au toucher', (tester) async {
      await _open(
        tester,
        path: RouteName.agencyPortfolio,
        handler: _withLeaseDetail,
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Biens'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Baux').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Édouard Gillet, Léa Gillet'));
      await tester.pumpAndSettle();
      expect(find.text('BAIL-2026-0001'), findsOneWidget);
      expect(find.text('Appels de loyer & quittances'), findsOneWidget);
      expect(find.text('Finances'), findsOneWidget);
    });

    testWidgets('interventions : tri par priorité depuis la feuille', (
      tester,
    ) async {
      await _open(tester, path: RouteName.agencyInterventions);
      await _tapText(tester, 'Affichage');
      await tester.tap(find.widgetWithText(AppChoiceChip, 'Priorité'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Terminé');
      expect(find.byType(InterventionCard), findsWidgets);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString('affichage.agence.interventions'),
        contains('priorite'),
      );
    });

    testWidgets('impayés à 320 px et texte agrandi : aucun débordement', (
      tester,
    ) async {
      await _open(
        tester,
        path: RouteName.agencyUnpaid,
        size: const Size(320, 3200),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
