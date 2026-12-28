import 'dart:convert';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/features/agency/kit/kit_frame.dart';
import 'package:eguardimmo/features/agency/leases/widgets/detail/lease_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';

Future<void> openLease(
  WidgetTester tester,
  LeasesApi server, {
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openLeases(
  tester,
  server,
  path: RouteName.agencyLease,
  arguments: const ResourceArgs(leaseId),
  size: size,
  textScale: textScale,
);

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(
    find.byType(LeaseTabBar),
    200,
    scrollable: find
        .descendant(of: find.byType(KitList), matching: find.byType(Scrollable))
        .first,
  );
  final bar = find.descendant(
    of: find.byType(LeaseTabBar),
    matching: find.byType(Scrollable),
  );
  await tester.scrollUntilVisible(
    find.descendant(of: find.byType(LeaseTabBar), matching: find.text(label)),
    80,
    scrollable: bar.first,
  );
  await tapAndSettle(
    tester,
    find.descendant(of: find.byType(LeaseTabBar), matching: find.text(label)),
  );
}

Finder tabLabel(String label) =>
    find.descendant(of: find.byType(LeaseTabBar), matching: find.text(label));

void main() {
  group('fiche', () {
    testWidgets('onglets Activités, Contrat, Locataire, Finances, Documents', (
      tester,
    ) async {
      final server = LeasesApi();
      await openLease(tester, server);
      for (final label in [
        'Activités',
        'Contrat',
        'Locataire',
        'Finances',
        'Documents',
      ]) {
        expect(tabLabel(label), findsOneWidget, reason: label);
      }
      expect(find.text('Appels de loyer & quittances'), findsOneWidget);
      expect(find.text('Gestion du bail'), findsOneWidget);

      await openTab(tester, 'Contrat');
      expect(find.text('Dates clés'), findsOneWidget);
      expect(find.text('1 janv. 2026 → 31 déc. 2028'), findsOneWidget);
      expect(find.text('36 mois'), findsOneWidget);
      expect(
        find.text('Logement vide · loi du 6 juillet 1989'),
        findsOneWidget,
      );
      expect(find.text('Reconduction tacite'), findsOneWidget);

      await openTab(tester, 'Locataire');
      expect(find.text('Awa Diallo'), findsOneWidget);
      expect(find.text('Co-titulaires et garant'), findsOneWidget);
      expect(find.text('Mamadou Diallo (garant)'), findsOneWidget);
      expect(find.text('5\u202F000,00\u00A0€'), findsOneWidget);

      await openTab(tester, 'Finances');
      expect(find.text('Conditions en vigueur'), findsOneWidget);
      expect(find.text('Dépôt de garantie'), findsOneWidget);
      expect(find.text('Total mensuel'), findsOneWidget);
      expect(find.text('900,00\u00A0€'), findsOneWidget);
      expect(find.text('Solde dû'), findsOneWidget);

      await openTab(tester, 'Documents');
      expect(find.text('Télécharger le contrat'), findsOneWidget);
      expect(find.text('Attestation de résidence'), findsOneWidget);
      expect(find.text('Disponible après la sortie'), findsNWidgets(3));
      expect(find.text('Assurance habitation'), findsOneWidget);
      expect(find.text('Justificatif de Awa Diallo'), findsOneWidget);
      expect(find.text('Courrier'), findsNothing);
    });

    testWidgets('note interne : garant en texte, plafond en devise du bail', (
      tester,
    ) async {
      final server = LeasesApi();
      final xof = jsonDecode(
        jsonEncode(apiFixture('agency/leases/lease_signed'))
            .replaceAll('"EUR"', '"XOF"'),
      ) as Object;
      server.script['GET /leases/$leaseId'] = [xof];
      await openLease(tester, server);
      await tapAndSettle(tester, find.byTooltip('Modifier la note interne'));
      expect(find.text('Note interne'), findsOneWidget);
      expect(find.text('Mamadou Diallo'), findsOneWidget);
      final limit = Formatters.money(500000, currency: 'XOF');
      expect(find.text('Plafond de garantie : $limit'), findsOneWidget);
      expect(find.textContaining('€'), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Clés remises');
      await tapAndSettle(tester, find.text('Enregistrer'));
      expect(
        server.writesTo('PATCH', server.leasePath).single.body,
        containsPair('note', 'Clés remises'),
      );
    });

    testWidgets('les attestations ouvrent l’écran d’attestation du type', (
      tester,
    ) async {
      final server = LeasesApi();
      await openLease(tester, server);
      await openTab(tester, 'Documents');
      await tapAndSettle(tester, find.text('Attestation de loyer à jour'));
      expect(find.text('Attestation'), findsOneWidget);
      expect(find.text('Aucune attestation « Loyer à jour »'), findsNothing);
    });

    testWidgets('la fiche PDF est lue via GET leases/{id}/contract', (
      tester,
    ) async {
      final server = LeasesApi();
      await openLease(tester, server);
      await openTab(tester, 'Documents');
      await tapAndSettle(tester, find.text('Télécharger le contrat'));
      expect(tester.takeException(), isNull);
      expect(
        server.downloads.map((c) => c.path),
        contains('${server.leasePath}/contract'),
      );
    });

    testWidgets(
      'comptable : ni Documents, ni gestion, ni pied, aucune écriture',
      (tester) async {
        final server = LeasesApi()..roles = 'agency/roles_accountant';
        await openLease(tester, server);
        expect(tabLabel('Contrat'), findsOneWidget);
        expect(tabLabel('Documents'), findsNothing);
        expect(find.text('Gestion du bail'), findsNothing);
        expect(find.text('Renouveler le bail'), findsNothing);
        expect(find.text('Résilier'), findsNothing);
        expect(find.byTooltip('Modifier la note interne'), findsNothing);
        expect(
          server.reads.where((c) => c.path.endsWith('/insurance')),
          isEmpty,
        );
        await openTab(tester, 'Locataire');
        expect(find.textContaining('Ajouter une partie'), findsNothing);
        expect(server.writes, isEmpty);
      },
    );

    testWidgets(
      'bail signé en cours : gestion du bail et pied à trois actions',
      (tester) async {
        final server = LeasesApi();
        await openLease(tester, server);
        for (final title in [
          'Modifier le bail',
          'Réviser le loyer',
          'Avenant au bail',
          'Enregistrer un préavis',
          'Dupliquer le bail',
        ]) {
          expect(find.text(title), findsOneWidget, reason: title);
        }
        for (final title in [
          'Renouveler le bail',
          'Donner congé',
          'Résilier',
        ]) {
          expect(find.text(title), findsOneWidget, reason: title);
        }
        expect(find.text('Signer le bail'), findsNothing);
      },
    );

    testWidgets('brouillon : pied « Signer le bail » et annulation', (
      tester,
    ) async {
      final server = LeasesApi()..lease = 'agency/leases/lease_draft';
      await openLease(tester, server);
      expect(find.text('Signer le bail'), findsNWidgets(2));
      expect(find.text('Annuler le brouillon'), findsOneWidget);
      expect(find.text('Résilier'), findsNothing);
      expect(find.text('Renouveler le bail'), findsNothing);
    });

    testWidgets('échec de chargement : message et Réessayer', (tester) async {
      final server = LeasesApi();
      server.script['GET /leases/$leaseId'] = [
        LeasesApi.refusal('problem_forbidden', status: 403),
      ];
      await openLease(tester, server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapAndSettle(tester, find.text('Réessayer'));
      expect(find.text('Réessayer'), findsNothing);
      expect(find.text('Gestion du bail'), findsOneWidget);
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      final server = LeasesApi();
      await openLease(tester, server, size: const Size(320, 640), textScale: 2);
      expect(tester.takeException(), isNull);
      for (final tab in ['Contrat', 'Locataire', 'Finances', 'Documents']) {
        await openTab(tester, tab);
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  });
}
