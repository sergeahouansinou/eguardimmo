import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/models/portfolio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/compliance_api.dart';
import 'support/compliance_harness.dart';

Future<Rig> openDetail(
  WidgetTester tester, {
  ComplianceApi? server,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) => pumpCompliance(
  tester,
  route: RouteName.agencyCertificate,
  arguments: ResourceArgs(dpeCertificateId),
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  group('Fiche d’une pièce', () {
    testWidgets('affiche l’état, les dates, l’émetteur et les valeurs', (
      tester,
    ) async {
      await openDetail(tester);
      expect(find.text('Diagnostic de performance énergétique'), findsWidgets);
      expect(find.text('Échue'), findsOneWidget);
      expect(find.text('DPE-2016-118'), findsOneWidget);
      expect(find.text('1 déc. 2016'), findsOneWidget);
      expect(find.text('1 déc. 2026'), findsOneWidget);
      expect(find.text('Échue depuis 20 jours'), findsOneWidget);
      expect(find.text('Caractéristiques'), findsOneWidget);
      expect(find.text('Classe énergétique'), findsOneWidget);
      expect(find.text('D'), findsOneWidget);
      expect(
        find.text('Bail · BL-2026-76772', skipOffstage: false),
        findsNothing,
      );
      expect(find.textContaining('BL-2026-76772'), findsOneWidget);
    });

    testWidgets('le justificatif s’ouvre dans le lecteur de documents', (
      tester,
    ) async {
      final rig = await openDetail(tester);
      await tapText(tester, 'Consulter le justificatif');
      expect(
        rig.api.calls.where((c) => c.method == 'DOWNLOAD').single.path,
        '/org/${rig.api.calls.first.path.split('/')[2]}/documents/files/01a1ef81-8000-7000-8000-000000000003/download',
      );
    });

    testWidgets('sans justificatif joint, la fiche le dit', (tester) async {
      final server = ComplianceApi()
        ..detail = {
          'data': {
            ...((complianceFixture('certificate')!
                    as Map<String, Object?>)['data']!
                as Map<String, Object?>),
            'stored_file_id': null,
          },
        };
      await openDetail(tester, server: server);
      expect(find.text('Consulter le justificatif'), findsNothing);
      expect(find.textContaining('Aucun justificatif'), findsOneWidget);
    });

    testWidgets('l’historique liste la chaîne de remplacement', (tester) async {
      await openDetail(tester);
      await tapText(tester, 'Historique (2)');
      expect(find.text('Versions (2)'), findsOneWidget);
      expect(find.text('DPE-2016-118'), findsOneWidget);
      expect(find.text('DPE-2006-77'), findsOneWidget);
      expect(find.text('Version affichée'), findsOneWidget);
      expect(find.text('Première version'), findsOneWidget);
    });

    testWidgets('une version ancienne s’ouvre depuis l’historique', (
      tester,
    ) async {
      final rig = await openDetail(tester);
      await tapText(tester, 'Historique (2)');
      await tapText(tester, 'Ouvrir la version du 1 déc. 2006');
      expect(
        rig.server.reads.any((c) => c.path.endsWith(oldDpeCertificateId)),
        isTrue,
      );
    });

    testWidgets('l’objet du bail mène à la fiche du bail', (tester) async {
      final rig = await openDetail(tester);
      await tapText(
        tester,
        'Bail BL-2026-76772 · Résidence Roy · LOT-28755 — Édouard Gillet, Léa Gillet',
      );
      expect(rig.currentRoute, RouteName.agencyLease);
      expect(
        (rig.currentArguments! as ItemArgs<AgencyLease>).item.reference,
        'BL-2026-76772',
      );
    });

    testWidgets('droit d’écriture : Renouveler ouvre le formulaire prérempli', (
      tester,
    ) async {
      final rig = await openDetail(tester);
      await tapText(tester, 'Renouveler cette pièce');
      expect(rig.currentRoute, RouteName.agencyCertificateNew);
      expect(find.text('Renouveler la pièce'), findsOneWidget);
      expect(find.text('DPE-2016-118'), findsOneWidget);
    });

    testWidgets('lecture seule : pas de bouton Renouveler', (tester) async {
      await openDetail(
        tester,
        server: ComplianceApi()..roles = 'agency/roles_accountant',
      );
      expect(find.text('Renouveler cette pièce'), findsNothing);
    });

    testWidgets(
      'une pièce déjà remplacée n’est pas renouvelable et renvoie à la version à jour',
      (tester) async {
        final data = Map<String, Object?>.of(
          (complianceFixture('certificate')! as Map<String, Object?>)['data']!
              as Map<String, Object?>,
        )..['replaced_by_id'] = '01a1ef81-7000-7000-8000-000000000031';
        await openDetail(
          tester,
          server: ComplianceApi()..detail = {'data': data},
        );
        expect(find.text('Renouveler cette pièce'), findsNothing);
        expect(
          find.textContaining('remplacée par une version plus récente'),
          findsOneWidget,
        );
        expect(find.text('Voir la version à jour'), findsOneWidget);
      },
    );

    testWidgets('pièce introuvable : message et pas de fiche vide', (
      tester,
    ) async {
      await pumpCompliance(
        tester,
        route: RouteName.agencyCertificate,
        arguments: ResourceArgs('01a1ef81-7000-7000-8000-0000000000ff'),
      );
      expect(find.text('Fiche'), findsNothing);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    for (final width in [320.0, 375.0]) {
      testWidgets('sans débordement à ${width.toInt()} px, texte agrandi', (
        tester,
      ) async {
        await openDetail(tester, size: Size(width, 900), textScale: 1.3);
        expect(tester.takeException(), isNull);
        await tapText(tester, 'Historique (2)');
        expect(tester.takeException(), isNull);
      });
    }
  });
}
