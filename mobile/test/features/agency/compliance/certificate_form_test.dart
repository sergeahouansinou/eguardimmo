import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/file_rejected_exception.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/features/agency/compliance/models/attachment.dart';
import 'package:eguardimmo/features/agency/compliance/models/certificate_subject.dart';
import 'package:eguardimmo/features/agency/forms/select_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/compliance_api.dart';
import 'support/compliance_harness.dart';

Attachment dpePdf() => Attachment.inspect(pdfBytes(), 'dpe.pdf');

Future<Rig> openForm(
  WidgetTester tester, {
  ComplianceApi? server,
  Attachment? file,
  Exception? fileFailure,
  PickedPhoto? photo,
  Object? arguments,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => pumpCompliance(
  tester,
  route: RouteName.agencyCertificateNew,
  arguments: arguments,
  server: server,
  file: file,
  fileFailure: fileFailure,
  photo: photo,
  size: size,
  textScale: textScale,
);

Future<void> chooseType(WidgetTester tester) async {
  await tapText(tester, 'Choisir un type');
  await tapText(tester, 'Diagnostic de performance énergétique');
}

Future<void> chooseLease(WidgetTester tester) async {
  await tapText(tester, 'Choisir l’objet concerné');
  await chooseKind(tester, 'Bail');
  await tapText(tester, 'BL-2026-76772');
}

Future<void> fillValidForm(WidgetTester tester) async {
  await chooseType(tester);
  await chooseLease(tester);
  await chooseClass(tester, 'C');
  await tapText(tester, 'Fichier');
}

Future<void> chooseKind(WidgetTester tester, String label) async {
  final field = find.byType(SelectField<SubjectKind>);
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> openClasses(WidgetTester tester) async {
  final field = find.byWidgetPredicate(
    (w) => w is SelectField<String> && w.label.startsWith('Classe énergétique'),
  );
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
}

Future<void> chooseClass(WidgetTester tester, String label) async {
  await openClasses(tester);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  group('Création d’une pièce', () {
    testWidgets('formulaire dynamique : les champs suivent le type choisi', (
      tester,
    ) async {
      await openForm(tester);
      expect(find.text('Classe énergétique'), findsNothing);
      await chooseType(tester);
      expect(find.text('Classe énergétique'), findsOneWidget);
      expect(find.textContaining('Classe d’émission de gaz'), findsOneWidget);
      await openClasses(tester);
      expect(find.text('G'), findsWidgets);
      await tester.tap(find.text('G').last);
      await tester.pumpAndSettle();
      await tapText(tester, 'Diagnostic de performance énergétique');
    });

    testWidgets('changer de type remplace les champs', (tester) async {
      await openForm(tester);
      await chooseType(tester);
      await tapText(tester, 'Diagnostic de performance énergétique');
      await tapText(tester, 'Garantie financière');
      expect(find.text('Classe énergétique'), findsNothing);
      expect(find.text('Montant garanti'), findsOneWidget);
    });

    testWidgets('enregistre : fichier envoyé, pièce créée, fiche ouverte', (
      tester,
    ) async {
      final rig = await openForm(tester, file: dpePdf());
      await fillValidForm(tester);
      expect(find.text('dpe.pdf'), findsOneWidget);
      await tapText(tester, 'Enregistrer');
      expect(rig.server.writes.map((c) => c.path), [
        '/org/${rig.api.calls.first.path.split('/')[2]}/documents/files',
        '/org/${rig.api.calls.first.path.split('/')[2]}/documents/certificates',
      ]);
      final body = rig.server.lastJson!;
      expect(body['subject_type'], 'lease');
      expect(body['subject_id'], leaseId);
      expect(body['certificate_type_term_id'], dpeTypeId);
      expect(body['issued_on'], '2026-12-21');
      expect(body['values'], {'energy_class': 'C'});
      expect(body['stored_file_id'], uploadedFileId);
      expect(rig.currentRoute, RouteName.agencyCertificate);
      expect(
        (rig.currentArguments! as ResourceArgs).id,
        '01a1ef81-7000-7000-8000-000000000031',
      );
    });

    testWidgets(
      'formulaire vide : chaque manque est signalé, rien n’est envoyé',
      (tester) async {
        final rig = await openForm(tester);
        await tapText(tester, 'Enregistrer');
        expect(find.text('Choisissez le type de pièce.'), findsOneWidget);
        expect(find.text('Choisissez l’objet concerné.'), findsOneWidget);
        expect(
          find.text('Joignez le justificatif de la pièce.'),
          findsOneWidget,
        );
        expect(find.text('Corrigez les champs signalés.'), findsOneWidget);
        expect(rig.server.writes, isEmpty);
      },
    );

    testWidgets(
      'refus du serveur : erreurs sous les champs, puis nouvel essai sans renvoyer le fichier',
      (tester) async {
        final server = ComplianceApi()
          ..createResult = complianceProblem('problem_values_invalid', 422);
        final rig = await openForm(tester, server: server, file: dpePdf());
        await fillValidForm(tester);
        await tapText(tester, 'Enregistrer');
        expect(
          find.textContaining('classe énergétique doit être'),
          findsOneWidget,
        );
        expect(
          find.textContaining('postérieure à la date d’émission'),
          findsOneWidget,
        );
        expect(rig.currentRoute, RouteName.agencyCertificateNew);

        server.createResult = null;
        await chooseClass(tester, 'D');
        expect(
          find.textContaining('classe énergétique doit être'),
          findsNothing,
        );
        await tapText(tester, 'Enregistrer');
        expect(server.writesTo('/documents/files'), 1);
        expect(server.writesTo('/documents/certificates'), 2);
        expect(rig.currentRoute, RouteName.agencyCertificate);
      },
    );

    testWidgets('fichier du téléphone refusé avant tout envoi', (tester) async {
      final rig = await openForm(
        tester,
        fileFailure: const FileRejectedException(
          'Ce format n’est pas accepté.',
        ),
      );
      await tapText(tester, 'Fichier');
      expect(find.text('Ce format n’est pas accepté.'), findsOneWidget);
      expect(rig.server.writes, isEmpty);
    });

    testWidgets('photo qui n’est ni image ni PDF : refusée avec un message', (
      tester,
    ) async {
      final rig = await openForm(
        tester,
        photo: (
          bytes: Uint8List.fromList('texte brut'.codeUnits),
          name: 'x.jpg',
        ),
      );
      await tapText(tester, 'Galerie');
      expect(find.textContaining('format n’est pas accepté'), findsOneWidget);
      expect(rig.photos.sources, [PhotoSource.gallery]);
    });

    testWidgets('photo de l’appareil : acceptée, nom normalisé, retirable', (
      tester,
    ) async {
      final rig = await openForm(
        tester,
        photo: (bytes: pngHeader(), name: 'IMG_1.jpeg'),
      );
      await tapText(tester, 'Photo');
      expect(rig.photos.sources, [PhotoSource.camera]);
      expect(find.text('IMG_1.png'), findsOneWidget);
      await tapText(tester, 'Retirer');
      expect(find.text('IMG_1.png'), findsNothing);
      expect(find.text('Joindre le justificatif'), findsOneWidget);
    });

    testWidgets(
      'l’objet se cherche par genre, avec message si la liste est partielle',
      (tester) async {
        final rig = await openForm(tester);
        await tapText(tester, 'Choisir l’objet concerné');
        await chooseKind(tester, 'Tiers');
        expect(find.text('Édouard Gillet'), findsOneWidget);
        expect(find.textContaining('Liste partielle'), findsOneWidget);
        expect(rig.server.searches.last['path'], '/parties');
      },
    );

    testWidgets('l’objet « Agence » se choisit sans recherche', (tester) async {
      final rig = await openForm(tester);
      await tapText(tester, 'Choisir l’objet concerné');
      await chooseKind(tester, 'Agence');
      await tapText(tester, 'Votre agence');
      expect(find.text('Votre agence'), findsOneWidget);
      expect(rig.server.searches, isEmpty);
    });

    testWidgets('émetteur facultatif : choisi puis retiré', (tester) async {
      await openForm(tester);
      await tapText(tester, 'Choisir un tiers');
      await tapText(tester, 'Édouard Gillet');
      expect(find.text('Édouard Gillet'), findsOneWidget);
      await tester.tap(find.byTooltip('Retirer').first);
      await tester.pumpAndSettle();
      expect(find.text('Édouard Gillet'), findsNothing);
    });

    for (final width in [320.0, 375.0]) {
      testWidgets('sans débordement à ${width.toInt()} px, texte agrandi', (
        tester,
      ) async {
        await openForm(
          tester,
          size: Size(width, 2400),
          textScale: 1.3,
          file: dpePdf(),
        );
        await chooseType(tester);
        await chooseLease(tester);
        await tapText(tester, 'Fichier');
        await tapText(tester, 'Enregistrer');
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Renouvellement', () {
    Future<Rig> openRenewal(
      WidgetTester tester, {
      ComplianceApi? server,
      Size size = const Size(390, 2400),
    }) => openForm(
      tester,
      server: server,
      arguments: ResourceArgs(dpeCertificateId),
      size: size,
    );

    testWidgets('formulaire prérempli, type et objet figés', (tester) async {
      await openRenewal(tester);
      expect(find.text('Renouveler la pièce'), findsOneWidget);
      expect(find.textContaining('sera remplacée'), findsOneWidget);
      expect(
        find.text('Diagnostic de performance énergétique'),
        findsOneWidget,
      );
      expect(find.textContaining('BL-2026-76772'), findsOneWidget);
      expect(find.text('DPE-2016-118'), findsOneWidget);
      expect(find.text('21 déc. 2026'), findsOneWidget);
      await tapText(tester, 'Diagnostic de performance énergétique');
      expect(find.text('Type de pièce'), findsOneWidget);
      expect(find.text('Garantie financière'), findsNothing);
    });

    testWidgets('renouvelle sans justificatif et ouvre la nouvelle version', (
      tester,
    ) async {
      final rig = await openRenewal(tester);
      await chooseClass(tester, 'B');
      await tapText(tester, 'Enregistrer');
      expect(
        rig.server.writes.single.path,
        endsWith('/documents/certificates/$dpeCertificateId/renew'),
      );
      expect(rig.server.lastJson, {
        'reference': 'DPE-2016-118',
        'issued_on': '2026-12-21',
        'values': {'energy_class': 'B', 'ghg_class': 'C'},
      });
      expect(rig.currentRoute, RouteName.agencyCertificate);
      expect(
        (rig.currentArguments! as ResourceArgs).id,
        '01a1ef81-7000-7000-8000-000000000032',
      );
    });

    testWidgets(
      'pièce déjà remplacée : message du serveur, formulaire conservé',
      (tester) async {
        final server = ComplianceApi()
          ..renewResult = complianceProblem('problem_already_replaced', 409);
        final rig = await openRenewal(tester, server: server);
        await tapText(tester, 'Enregistrer');
        expect(find.textContaining('déjà été remplacée'), findsOneWidget);
        expect(rig.currentRoute, RouteName.agencyCertificateNew);
      },
    );

    testWidgets('sans débordement à 320 px', (tester) async {
      await openRenewal(tester, size: const Size(320, 900));
      await tapText(tester, 'Enregistrer');
      expect(tester.takeException(), isNull);
    });
  });
}
