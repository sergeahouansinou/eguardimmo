import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/kit/kit_buttons.dart';
import 'package:eguardimmo/features/agency/kit/kit_controls.dart';
import 'package:eguardimmo/features/agency/shared/lookup_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/harness.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';

const _palmiers = '01a1ef81-d100-7000-8000-000000000002';
const _terrain = '01a1ef81-d100-7000-8000-000000000005';
const _a12 = '01a1ef81-d200-7000-8000-000000000002';
const _annex = '01a1ef81-d200-7000-8000-000000000007';

LeasesApi _server() => _scripted(LeasesApi());

LeasesApi _scripted(LeasesApi server) {
  server.script['GET /properties'] = [
    apiFixture('agency/leases/unit_choice_properties'),
  ];
  server.script['GET /units'] = [apiFixture('agency/leases/unit_choice_units')];
  server.script['GET /leases/occupancy'] = [
    apiFixture('agency/leases/unit_choice_occupancy'),
  ];
  return server;
}

Future<Harness> _open(
  WidgetTester tester,
  LeasesApi server, {
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openLeases(
  tester,
  server,
  path: RouteName.agencyLeaseUnitChoice,
  size: size,
  textScale: textScale,
);

Finder _choose() => find.widgetWithText(KitButton, 'Choisir ce logement');

void main() {
  group('choix du logement d’un bail', () {
    testWidgets('biens, badges, blocs d’explication et compteur', (
      tester,
    ) async {
      await _open(tester, _server());
      expect(find.text('Choisir le logement'), findsOneWidget);
      expect(find.text('Bien, ville, référence du lot…'), findsOneWidget);
      expect(find.text('3 logements libres sur 6'), findsOneWidget);
      expect(find.text('Complet'), findsNWidgets(2));
      expect(find.text('2 libres'), findsOneWidget);
      expect(find.text('1 libre'), findsOneWidget);
      expect(find.text('Aucun logement'), findsOneWidget);
      expect(
        find.text('Le seul logement de ce bien est déjà occupé'),
        findsNWidgets(2),
      );
      expect(
        find.text('Ce bien n’a aucun logement enregistré'),
        findsOneWidget,
      );
      expect(find.text('Gérer les logements de ce bien'), findsOneWidget);
      expect(find.text('U-A12 · 2 pièces · 48 m²'), findsOneWidget);
      expect(find.text('U-B07 · 3 pièces · 65 m²'), findsOneWidget);
      expect(find.text('AUTO-U-133-1 · 24 m²'), findsOneWidget);
      expect(find.text('Occupé jusqu’au 31 mai 2027'), findsOneWidget);
      expect(find.text('Libre'), findsNWidgets(3));
      expect(find.text('Occupé'), findsOneWidget);
      expect(find.text('Aucun'), findsOneWidget);
    });

    testWidgets('les lots actifs seuls sont lus, sans les annexes', (
      tester,
    ) async {
      final server = _server();
      await _open(tester, server);
      final properties = server.reads.firstWhere(
        (c) => c.path.endsWith('/properties'),
      );
      final units = server.reads.firstWhere((c) => c.path.endsWith('/units'));
      expect(properties.query?['status'], 'active');
      expect(units.query?['status'], 'active');
      final occupancy = server.reads.firstWhere(
        (c) => c.path.endsWith('/leases/occupancy'),
      );
      final asked = occupancy.query?['units[]'] as List<Object?>;
      expect(asked, hasLength(6));
      expect(asked, isNot(contains(_annex)));
      expect(find.text('U-CAVE-1'), findsNothing);
    });

    testWidgets('bouton inactif, puis le logement choisi est renvoyé', (
      tester,
    ) async {
      final server = _server();
      final app = await _open(tester, server);
      final button = tester.widget<KitButton>(_choose());
      expect(button.onPressed, isNull);
      await tapAndSettle(tester, find.text('U-A12 · 2 pièces · 48 m²'));
      expect(find.text('Résidence Les Palmiers · U-A12'), findsOneWidget);
      expect(tester.widget<KitButton>(_choose()).onPressed, isNotNull);
      await tapAndSettle(tester, find.text('U-B07 · 3 pièces · 65 m²'));
      expect(find.text('Résidence Les Palmiers · U-B07'), findsOneWidget);
      expect(find.text('Résidence Les Palmiers · U-A12'), findsNothing);
      await tapAndSettle(tester, find.text('U-A12 · 2 pièces · 48 m²'));

      final navigator = app.router.navigator!;
      _scripted(server);
      final result = navigator.pushNamed<Object?>(
        RouteName.agencyLeaseUnitChoice,
      );
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('U-A12 · 2 pièces · 48 m²'));
      await tapAndSettle(tester, _choose());
      final option = await result as UnitOption?;
      expect(option?.id, _a12);
      expect(option?.reference, 'U-A12');
      expect(option?.propertyId, _palmiers);
      expect(option?.propertyName, 'Résidence Les Palmiers');
      expect(option?.typeLabel, 'Appartement');
    });

    testWidgets('un logement occupé ne se choisit pas', (tester) async {
      await _open(tester, _server());
      await tapAndSettle(tester, find.text('Occupé jusqu’au 31 mai 2027'));
      expect(find.text('Aucun'), findsOneWidget);
      expect(tester.widget<KitButton>(_choose()).onPressed, isNull);
    });

    testWidgets('« Libres seulement » masque les logements et biens pleins', (
      tester,
    ) async {
      await _open(tester, _server());
      await tapAndSettle(tester, find.byType(KitSwitch));
      expect(find.text('Complet'), findsNothing);
      expect(find.text('Aucun logement'), findsNothing);
      expect(find.text('Occupé'), findsNothing);
      expect(find.text('Résidence Les Palmiers'), findsOneWidget);
      expect(find.text('Studio Carrières-sous-Poissy'), findsOneWidget);
      expect(find.text('Libre'), findsNWidgets(3));
    });

    testWidgets('la recherche couvre bien, ville et référence du lot', (
      tester,
    ) async {
      await _open(tester, _server());
      Future<void> search(String text) async {
        await tester.enterText(find.byType(TextField).first, text);
        await tester.pumpAndSettle();
      }

      await search('poissy');
      expect(find.text('Studio Carrières-sous-Poissy'), findsOneWidget);
      expect(find.text('Résidence Les Palmiers'), findsNothing);
      await search('u-b07');
      expect(find.text('Résidence Les Palmiers'), findsOneWidget);
      expect(find.text('U-B07 · 3 pièces · 65 m²'), findsOneWidget);
      expect(find.text('U-A12 · 2 pièces · 48 m²'), findsNothing);
      await search('boissy');
      expect(find.text('U-A12 · 2 pièces · 48 m²'), findsOneWidget);
      await search('introuvable');
      expect(find.text('Aucun logement trouvé'), findsOneWidget);
      expect(find.text('Modifiez votre recherche.'), findsOneWidget);
    });

    testWidgets('« Gérer les logements » ouvre les lots du bien', (
      tester,
    ) async {
      final server = _server();
      await _open(tester, server);
      await tapAndSettle(tester, find.text('Gérer les logements de ce bien'));
      expect(
        server.reads.any(
          (c) => c.path == '${server.base}/properties/$_terrain',
        ),
        isTrue,
      );
    });

    testWidgets('erreur de chargement : message et nouvel essai', (
      tester,
    ) async {
      final server = _server();
      server.script['GET /properties'] = [
        LeasesApi.refusal('problem_forbidden', status: 403),
        apiFixture('agency/leases/unit_choice_properties'),
      ];
      await _open(tester, server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapAndSettle(tester, find.text('Réessayer'));
      expect(find.text('3 logements libres sur 6'), findsOneWidget);
    });

    testWidgets('320 px et texte à 200 % : aucun débordement', (tester) async {
      for (final scale in [1.0, 2.0]) {
        await _open(
          tester,
          _server(),
          size: const Size(320, 800),
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: 'échelle $scale');
      }
    });
  });
}
