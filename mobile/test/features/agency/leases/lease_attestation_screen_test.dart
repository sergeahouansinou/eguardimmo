import 'dart:async';

import 'package:eguardimmo/core/documents/pdf_renderer.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/widgets/skeleton.dart';
import 'package:eguardimmo/features/agency/kit/kit_fields.dart';
import 'package:eguardimmo/features/agency/leases/widgets/attestation/attestation_select.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../helpers/harness.dart';
import 'support/end_api.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';

Future<void> pickType(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AttestationSelect),
      matching: find.byType(KitPickField),
    ),
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(label).last);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<Harness> openAttestation(
  WidgetTester tester,
  EndApi server, {
  int tab = 0,
  Size size = const Size(390, 1200),
  double textScale = 1,
}) => openLeases(
  tester,
  server,
  path: RouteName.agencyLeaseAttestation,
  arguments: ResourceArgs(leaseId, tab: tab),
  size: size,
  textScale: textScale,
  extraProviders: [Provider<PdfRenderer>.value(value: SilentPdfRenderer())],
);

void main() {
  group('attestation', () {
    testWidgets('chargement : squelette avant les données', (tester) async {
      final server = EndApi()..leaseGate = Completer<void>();
      final app = await openLeases(
        tester,
        server,
        extraProviders: [
          Provider<PdfRenderer>.value(value: SilentPdfRenderer()),
        ],
      );
      RouterManager.go(
        app.router.navigator!,
        RouteName.agencyLeaseAttestation,
        arguments: const ResourceArgs(leaseId),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Skeleton), findsOneWidget);
      server.leaseGate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('résidence émise : aperçu, nom du fichier, dock', (
      tester,
    ) async {
      final server = EndApi()
        ..residenceList = 'agency/leases/attestation_list_residence';
      await openAttestation(tester, server);
      expect(find.text('Attestation'), findsOneWidget);
      expect(find.text('Résidence'), findsOneWidget);
      await tapAndSettle(tester, find.text('Résidence'));
      for (final label in ['Loyer à jour', 'Situation locative']) {
        expect(find.text(label), findsOneWidget);
      }
      await tapAndSettle(tester, find.text('Résidence').last);
      expect(find.text('ATT-000001.pdf'), findsOneWidget);
      expect(
        find.textContaining('1 page · 14 o · émise le 15 nov. 2026'),
        findsOneWidget,
      );
      expect(find.text('Télécharger le PDF'), findsOneWidget);
      expect(find.text('Envoyer'), findsOneWidget);
      expect(find.byTooltip('Agrandir'), findsOneWidget);
      expect(server.posts(), isEmpty);
    });

    testWidgets('zoom : le bouton bascule entre agrandir et ajuster', (
      tester,
    ) async {
      final server = EndApi()
        ..residenceList = 'agency/leases/attestation_list_residence';
      await openAttestation(tester, server);
      await tapAndSettle(tester, find.byTooltip('Agrandir'));
      expect(find.byTooltip('Ajuster à la page'), findsOneWidget);
    });

    testWidgets('télécharger : le PDF reçu est remis à la feuille de partage', (
      tester,
    ) async {
      final server = EndApi()
        ..residenceList = 'agency/leases/attestation_list_residence';
      final app = await openAttestation(tester, server);
      await tapAndSettle(tester, find.text('Télécharger le PDF'));
      expect(app.sharer.shared, hasLength(1));
      expect(app.sharer.shared.single.fileName, 'ATT-000001.pdf');
      expect(app.sharer.shared.single.mimeType, 'application/pdf');
      expect(app.sharer.shared.single.bytes, endPdf);
    });

    testWidgets('aucune attestation : émission explicite, jamais automatique', (
      tester,
    ) async {
      final server = EndApi();
      await openAttestation(tester, server);
      expect(find.text('Aucune attestation émise'), findsOneWidget);
      expect(server.posts(), isEmpty);
      await tapAndSettle(tester, find.text('Émettre l’attestation'));
      expect(find.text('Émettre l’attestation de résidence ?'), findsOneWidget);
      expect(server.posts(), isEmpty);
      server.residenceList = 'agency/leases/attestation_list_residence';
      await tapAndSettle(tester, find.text('Émettre'));
      final posts = server.posts();
      expect(posts, hasLength(1));
      expect(posts.single.body, {'type': 'residence'});
      expect(posts.single.headers?['Idempotency-Key'], isNotEmpty);
      expect(find.text('ATT-000001.pdf'), findsOneWidget);
      expect(find.text('Attestation émise'), findsOneWidget);
    });

    testWidgets('loyer à jour avec solde dû : indisponible, motif affiché', (
      tester,
    ) async {
      final server = EndApi();
      await openAttestation(tester, server, tab: 1);
      expect(find.text('Attestation indisponible'), findsOneWidget);
      expect(
        find.text(
          'Le locataire a un solde dû de 9\u202F062,37\u00A0€. L’attestation est émise '
          'une fois les loyers soldés.',
        ),
        findsOneWidget,
      );
      expect(find.text('Télécharger le PDF'), findsNothing);
    });

    testWidgets('loyer à jour soldé : période choisie puis émission', (
      tester,
    ) async {
      final server = EndApi()..endBalance = 'agency/leases/end_balance_settled';
      await openAttestation(tester, server, tab: 1);
      await tapAndSettle(tester, find.text('Émettre l’attestation'));
      expect(find.text('Attestation de loyer à jour'), findsOneWidget);
      server.rentList = 'agency/leases/attestation_list_rent';
      await tapAndSettle(tester, find.text('Émettre'));
      final posts = server.posts();
      expect(posts, hasLength(1));
      expect(posts.single.body, {
        'type': 'rent',
        'period_start': '2026-01-01',
        'period_end': '2026-11-15',
      });
      expect(find.text('ATT-000002.pdf'), findsOneWidget);
    });

    testWidgets('loyer sans paiement : refus du serveur affiché', (
      tester,
    ) async {
      final server = EndApi()..endBalance = 'agency/leases/end_balance_settled';
      server.script['POST /reporting/leases/$leaseId/attestations'] = [
        LeasesApi.refusal('problem_attestation_nothing_paid', status: 422),
      ];
      await openAttestation(tester, server, tab: 1);
      await tapAndSettle(tester, find.text('Émettre l’attestation'));
      await tapAndSettle(tester, find.text('Émettre'));
      expect(
        find.text('Aucun paiement n’a été reçu sur cette période.'),
        findsOneWidget,
      );
    });

    testWidgets('types non délivrés : motif honnête, aucun appel', (
      tester,
    ) async {
      final server = EndApi();
      await openAttestation(tester, server, tab: 3);
      expect(
        find.text('Disponible une fois le locataire sorti du logement.'),
        findsOneWidget,
      );
      await pickType(tester, 'Remise des clés');
      expect(
        find.text('Disponible après l’enregistrement de la remise des clés.'),
        findsOneWidget,
      );
      await pickType(tester, 'Dépôt');
      expect(
        find.text('Disponible après la restitution du dépôt de garantie.'),
        findsOneWidget,
      );
      expect(server.attestationCalls, isEmpty);
    });

    testWidgets('échec de lecture des attestations : Réessayer', (
      tester,
    ) async {
      final server = EndApi();
      server.script['GET /reporting/leases/$leaseId/attestations'] = [
        LeasesApi.refusal('problem_forbidden', status: 403),
      ];
      await openAttestation(tester, server);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('320 px et texte à 200 % : aucun débordement', (tester) async {
      final server = EndApi()
        ..residenceList = 'agency/leases/attestation_list_residence';
      await openAttestation(
        tester,
        server,
        size: const Size(320, 900),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
