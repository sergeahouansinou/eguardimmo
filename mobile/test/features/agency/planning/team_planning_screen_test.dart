import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/planning/planning_route_names.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';
import 'planning_harness.dart';

Future<(Harness, PlanningApi)> _open(
  WidgetTester tester, {
  PlanningApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) => openPlanning(
  tester,
  PlanningRoutes.team,
  arguments: const ResourceArgs(''),
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
}

Future<void> _pickFilter(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Filtrer par statut'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Map<String, Object?> _post(Harness app, String path) =>
    callsOf(app, 'POST').singleWhere((c) => c.path == path).body!
        as Map<String, Object?>;

Map<String, Object?> _emptyList() => {
  'data': <Object?>[],
  'meta': {'has_more': false, 'next_cursor': null},
};

void main() {
  group('onglet Planning', () {
    testWidgets('semaine en cours : colonnes, affectation et congé', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Planning équipe'), findsOneWidget);
      for (final tab in ['Planning', 'Services', 'Indispo.', 'Stats']) {
        expect(find.text(tab), findsWidgets, reason: tab);
      }
      expect(find.text('Semaine en cours'), findsOneWidget);
      expect(find.text('LUN.'), findsOneWidget);
      expect(find.text('21/12'), findsOneWidget);
      expect(find.text('Service du matin'), findsOneWidget);
      expect(find.text('07:00 - 15:00'), findsOneWidget);
      expect(find.text('Esther Sossoukpé'), findsWidgets);
      expect(find.text('Aucun'), findsWidgets);
    });

    testWidgets('semaine suivante puis retour à aujourd’hui', (tester) async {
      final (app, _) = await _open(tester);
      app.api.calls.clear();
      await tester.tap(find.byTooltip('Semaine suivante'));
      await tester.pumpAndSettle();
      final events = app.api.calls.singleWhere(
        (c) => c.path == '$planning/events',
      );
      expect(events.query, {'from': '2026-12-28', 'to': '2027-01-04'});
      expect(find.text('Revenir à aujourd’hui'), findsOneWidget);
      await tester.tap(find.text('Revenir à aujourd’hui'));
      await tester.pumpAndSettle();
      expect(find.text('Semaine en cours'), findsOneWidget);
      await tester.tap(find.byTooltip('Semaine précédente'));
      await tester.pumpAndSettle();
      expect(find.text('Revenir à aujourd’hui'), findsOneWidget);
    });

    testWidgets('calque Événements : seules les occurrences restent', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      app.api.calls.clear();
      await _pickFilter(tester, 'Événements');
      expect(app.api.calls, isEmpty);
      expect(find.text('Service du matin'), findsNothing);
    });

    testWidgets('toucher une affectation ouvre sa fiche', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.text('Service du matin').first);
      await tester.pumpAndSettle();
      expect(app.router.current.name, PlanningRoutes.assignment);
      expect((app.router.current.arguments! as ResourceArgs).id, assignmentId);
    });

    testWidgets('lecture en échec : message, puis Réessayer', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/assignments'] = [networkFailure()];
      await _open(tester, server: server);
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Service du matin'), findsOneWidget);
    });

    testWidgets('nouvelle affectation : corps envoyé, semaine de la date', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.byTooltip('Nouvelle affectation'));
      await tester.pumpAndSettle();
      expect(find.text('Nouvelle affectation'), findsWidgets);
      await tester.tap(find.text('Service du matin').last);
      await tester.tap(find.text('Esther Sossoukpé').last);
      await tester.enterText(find.byType(EditableText).first, '30122026');
      await tester.enterText(find.byType(EditableText).last, 'Clés au bureau');
      await tester.pumpAndSettle();
      app.api.calls.clear();
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(_post(app, '$planning/assignments'), {
        'service_id': serviceId,
        'user_id': colleagueUserId,
        'on_date': '2026-12-30',
        'notes': 'Clés au bureau',
      });
      expect(find.text('Affectation créée avec succès'), findsOneWidget);
      final events = app.api.calls.where((c) => c.path == '$planning/events');
      expect(events.map((c) => c.query!['from']), contains('2026-12-28'));
    });

    testWidgets('affectation en doublon : refus affiché, feuille ouverte', (
      tester,
    ) async {
      final server = PlanningApi()
        ..script['POST /planning/assignments'] = [
          apiProblem(
            'agency/planning/problem_assignment_duplicate',
            status: 409,
          ),
        ];
      final (app, _) = await _open(tester, server: server);
      await tester.tap(find.byTooltip('Nouvelle affectation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Service du matin').last);
      await tester.tap(find.text('Esther Sossoukpé').last);
      await tester.enterText(find.byType(EditableText).first, '22122026');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(find.text('Nouvelle affectation'), findsWidgets);
      expect(find.text('Affectation créée avec succès'), findsNothing);
      expect(callsOf(app, 'POST'), hasLength(1));
    });

    testWidgets('formulaire vide : erreurs sous les champs, aucun envoi', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.byTooltip('Nouvelle affectation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(find.text('Service requis'), findsOneWidget);
      expect(find.text('Collaborateur requis'), findsOneWidget);
      expect(find.text('Date requise (JJ/MM/AAAA)'), findsOneWidget);
      expect(callsOf(app, 'POST'), isEmpty);
    });

    testWidgets('choix illisibles : toast et aucune feuille', (tester) async {
      final server = PlanningApi()..script['GET /members'] = [networkFailure()];
      await _open(tester, server: server);
      await tester.tap(find.byTooltip('Nouvelle affectation'));
      await tester.pumpAndSettle();
      expect(
        find.text('Impossible de charger les choix. Réessayez.'),
        findsOneWidget,
      );
      expect(find.text('Créer'), findsNothing);
    });
  });

  group('onglet Services', () {
    testWidgets('trois services avec statut, référence et horaires', (
      tester,
    ) async {
      await _open(tester);
      await _tab(tester, 'Services');
      for (final text in [
        'SRV-0001',
        'SRV-0002',
        'SRV-0003',
        'Service du matin',
        'Service du soir',
        'Astreinte de nuit',
        'Lun – Ven',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
    });

    testWidgets('filtre Brouillon : un seul service', (tester) async {
      await _open(tester);
      await _tab(tester, 'Services');
      await _pickFilter(tester, 'Brouillon');
      expect(find.text('Service du soir'), findsOneWidget);
      expect(find.text('Service du matin'), findsNothing);
    });

    testWidgets('aucun service : message centré, sans cadre', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/services'] = [_emptyList()];
      await _open(tester, server: server);
      await _tab(tester, 'Services');
      expect(find.text('Aucun service trouvé'), findsOneWidget);
      expect(find.byType(PlancheCard), findsNothing);
    });

    testWidgets('liste en échec : Réessayer', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/services'] = [networkFailure()];
      await _open(tester, server: server);
      await _tab(tester, 'Services');
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Service du matin'), findsOneWidget);
    });

    testWidgets('nouveau service : corps envoyé, filtre remis à Tous', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await _tab(tester, 'Services');
      await tester.tap(find.byTooltip('Nouveau service'));
      await tester.pumpAndSettle();
      expect(find.text('Ex. Service du matin'), findsOneWidget);
      await tester.enterText(
        find.byType(EditableText).at(0),
        'Service du soir 2',
      );
      await tester.tap(find.text('Soir').last);
      await tester.enterText(find.byType(EditableText).at(1), '1700');
      await tester.enterText(find.byType(EditableText).at(2), '2200');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(_post(app, '$planning/services'), {
        'name': 'Service du soir 2',
        'type': 'evening',
        'start_time': '17:00',
        'end_time': '22:00',
      });
      expect(find.text('Service créé avec succès'), findsOneWidget);
    });

    testWidgets('heures absentes : erreurs, aucun envoi', (tester) async {
      final (app, _) = await _open(tester);
      await _tab(tester, 'Services');
      await tester.tap(find.byTooltip('Nouveau service'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(find.text('Nom requis'), findsOneWidget);
      expect(find.text('Heure requise (HH:MM)'), findsNWidgets(2));
      expect(callsOf(app, 'POST'), isEmpty);
    });

    testWidgets('toucher un service ouvre sa fiche', (tester) async {
      final (app, _) = await _open(tester);
      await _tab(tester, 'Services');
      await tester.tap(find.text('Service du matin'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, PlanningRoutes.service);
      expect((app.router.current.arguments! as ResourceArgs).id, serviceId);
    });
  });

  group('onglet Indisponibilités', () {
    testWidgets('liste, filtre En attente, ouverture', (tester) async {
      final (app, _) = await _open(tester);
      await _tab(tester, 'Indispo.');
      expect(find.text('Congé'), findsOneWidget);
      expect(find.text('Formation'), findsOneWidget);
      await _pickFilter(tester, 'En attente');
      expect(find.text('Formation'), findsNothing);
      await tester.tap(find.text('Esther Sossoukpé'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, PlanningRoutes.unavailability);
      expect(
        (app.router.current.arguments! as ResourceArgs).id,
        unavailabilityId,
      );
    });

    testWidgets('aucune indisponibilité : message centré', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/unavailabilities'] = [
          _emptyList(),
          _emptyList(),
        ];
      await _open(tester, server: server);
      await _tab(tester, 'Indispo.');
      expect(find.text('Aucune indisponibilité trouvée'), findsOneWidget);
    });

    testWidgets('liste en échec : Réessayer', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/unavailabilities'] = [
          networkFailure(),
          networkFailure(),
        ];
      await _open(tester, server: server);
      await _tab(tester, 'Indispo.');
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Congé'), findsOneWidget);
    });

    testWidgets('nouvelle indisponibilité : corps envoyé', (tester) async {
      final (app, _) = await _open(tester);
      await _tab(tester, 'Indispo.');
      await tester.tap(find.byTooltip('Nouvelle indisponibilité'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Esther Sossoukpé').last);
      await tester.tap(find.text('Maladie').last);
      await tester.enterText(find.byType(EditableText).at(0), '28122026');
      await tester.enterText(find.byType(EditableText).at(1), '29122026');
      await tester.enterText(find.byType(EditableText).at(2), 'Grippe');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(_post(app, '$planning/unavailabilities'), {
        'user_id': colleagueUserId,
        'type': 'sick',
        'start_on': '2026-12-28',
        'end_on': '2026-12-29',
        'reason': 'Grippe',
      });
      expect(find.text('Indisponibilité créée avec succès'), findsOneWidget);
    });

    testWidgets('fin avant le début : erreur, aucun envoi', (tester) async {
      final (app, _) = await _open(tester);
      await _tab(tester, 'Indispo.');
      await tester.tap(find.byTooltip('Nouvelle indisponibilité'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Esther Sossoukpé').last);
      await tester.enterText(find.byType(EditableText).at(0), '29122026');
      await tester.enterText(find.byType(EditableText).at(1), '28122026');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Date de fin requise, postérieure au début'),
        findsOneWidget,
      );
      expect(callsOf(app, 'POST'), isEmpty);
    });
  });

  group('onglet Stats', () {
    testWidgets('quatre groupes de chiffres', (tester) async {
      await _open(tester);
      await _tab(tester, 'Stats');
      for (final title in [
        'Services',
        'Affectations',
        'Indisponibilités',
        'Agenda de la semaine',
      ]) {
        expect(find.text(title), findsWidgets, reason: title);
      }
      expect(find.bySemanticsLabel('Total : 3'), findsOneWidget);
      expect(find.bySemanticsLabel('En attente : 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Événements : 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Tâches à échéance : 1'), findsOneWidget);
      expect(find.byTooltip('Nouveau service'), findsNothing);
    });

    testWidgets('statistiques en échec : Réessayer', (tester) async {
      final server = PlanningApi()
        ..script['GET /planning/team/stats'] = [networkFailure()];
      await _open(tester, server: server);
      await _tab(tester, 'Stats');
      expect(find.text('Chargement impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Publiés'), findsOneWidget);
    });
  });

  testWidgets('comptable : lecture seule, pas de bouton d’ajout', (
    tester,
  ) async {
    final server = PlanningApi()..roles = 'agency/roles_accountant';
    await _open(tester, server: server);
    expect(find.text('Service du matin'), findsOneWidget);
    expect(find.byTooltip('Nouvelle affectation'), findsNothing);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
      tester,
    ) async {
      await _open(tester, size: Size(width, 1600), textScale: scale);
      for (final tab in ['Services', 'Indispo.', 'Stats', 'Planning']) {
        await _tab(tester, tab);
        expect(tester.takeException(), isNull, reason: tab);
      }
      await tester.tap(find.byTooltip('Nouvelle affectation'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
