import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/features/pro_application/models/pro_application.dart';
import 'package:eguardimmo/features/pro_application/utils/pro_validation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/pro_application_api.dart';
import '../../helpers/tenant_api.dart';

const _validSiren = '732829320';
const _validSiret = '73282932000074';

class _Wizard(
  final Harness app,
  final ProApplicationBackend backend,
  final FakePhotoPicker photos,
  final FakeAttachmentPicker files,
) {}

Future<_Wizard> _open(
  WidgetTester tester, {
  ProApplicationBackend? backend,
  Object? arguments,
  Size size = const Size(390, 2000),
  double textScale = 1,
}) async {
  final server = backend ?? ProApplicationBackend();
  final photos = FakePhotoPicker();
  final files = FakeAttachmentPicker();
  final app = await pumpApp(
    tester,
    handler: (call) => server.handle(call) ?? tenantApi(call),
    location: RouteName.proDiscovery,
    size: size,
    textScale: textScale,
    photoPicker: photos,
    attachmentPicker: files,
    disableAnimations: true,
  );
  RouterManager.go(
    app.router.navigator!,
    RouteName.proAssistant,
    arguments: arguments,
  );
  await tester.pumpAndSettle();
  return _Wizard(app, server, photos, files);
}

Future<void> _fill(WidgetTester tester, int index, String text) async {
  final field = find.byType(TextField).at(index);
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pump();
  await tester.enterText(field, text);
  await tester.pump();
}

String? _overflow(WidgetTester tester) {
  final error = tester.takeException();
  return error == null
      ? null
      : (error is FlutterError ? error.toStringDeep() : '$error');
}

String _value(WidgetTester tester, int index) =>
    tester.widget<TextField>(find.byType(TextField).at(index)).controller!.text;

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text).first;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _continue(WidgetTester tester) => _tap(tester, 'Continuer');

Future<void> _step1(WidgetTester tester, _Wizard wizard) async {
  wizard.files.next = [pdfPiece('cni.pdf')];
  await _tap(tester, 'Ajouter un fichier');
  await _continue(tester);
}

Future<void> _step2(WidgetTester tester) async {
  await _fill(tester, 0, 'Agence Mandat Sud');
  await _fill(tester, 1, 'Contact@Mandat-Sud.test');
  await _continue(tester);
}

Future<void> _step3(WidgetTester tester) async {
  await _fill(tester, 0, _validSiren);
  await _fill(tester, 1, _validSiret);
  await _fill(tester, 2, '06 12 34 56 78');
  await _fill(tester, 3, '12 rue de la République');
  await _fill(tester, 4, '94450');
  await _fill(tester, 5, 'Limeil-Brévannes');
  await _continue(tester);
}

Future<void> _step4(WidgetTester tester, _Wizard wizard) async {
  wizard.photos.next = (bytes: pngHeader(), name: 'logo.png');
  await _tap(tester, 'Ajouter le logo');
  await _continue(tester);
}

Future<void> _reachReview(WidgetTester tester, _Wizard wizard) async {
  await _step1(tester, wizard);
  await _step2(tester);
  await _step3(tester);
  await _step4(tester, wizard);
}

void main() {
  group('étape 1 : identité', () {
    testWidgets('prénom et nom viennent du compte, 5 étapes annoncées', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text('Étape 1 sur 5'), findsOneWidget);
      expect(find.text('Vérifions votre identité'), findsOneWidget);
      expect(_value(tester, 0), 'Jeanne');
      expect(_value(tester, 1), 'Martin');
      expect(find.text('Retour'), findsNothing);
    });

    testWidgets('sans pièce d’identité, l’étape ne passe pas', (tester) async {
      await _open(tester);

      await _continue(tester);

      expect(find.text(ProValidation.identityMissing), findsOneWidget);
      expect(find.text('Étape 1 sur 5'), findsOneWidget);
    });

    testWidgets('prénom ou nom vide : message en ligne', (tester) async {
      await _open(tester);

      await _fill(tester, 1, '');
      await _continue(tester);

      expect(find.text(ProValidation.nameMissing), findsOneWidget);
    });

    testWidgets('la pièce choisie est retenue puis se retire d’un toucher', (
      tester,
    ) async {
      final wizard = await _open(tester);
      wizard.files.next = [pdfPiece('cni.pdf')];

      await _tap(tester, 'Ajouter un fichier');
      expect(find.text('Fichier sélectionné'), findsOneWidget);
      expect(wizard.files.calls, 1);

      await _tap(tester, 'Fichier sélectionné');
      expect(find.text('Ajouter un fichier'), findsOneWidget);
    });

    testWidgets('annuler le sélecteur ne retient rien', (tester) async {
      final wizard = await _open(tester);
      wizard.files.next = const [];

      await _tap(tester, 'Ajouter un fichier');

      expect(find.text('Fichier sélectionné'), findsNothing);
    });

    testWidgets('une pièce trop lourde est refusée sur l’appareil', (
      tester,
    ) async {
      final wizard = await _open(tester);
      wizard.files.next = [tooBigPiece()];

      await _tap(tester, 'Ajouter un fichier');

      expect(find.text('Ce fichier dépasse 5 Mo.'), findsOneWidget);
      expect(find.text('Fichier sélectionné'), findsNothing);
    });

    testWidgets('un type de fichier refusé n’est pas retenu', (tester) async {
      final wizard = await _open(tester);
      wizard.files.next = [
        (
          bytes: Uint8List.fromList([1, 2, 3]),
          name: 'cni.gif',
          mimeType: 'image/gif',
        ),
      ];

      await _tap(tester, 'Ajouter un fichier');

      expect(
        find.text('Ce fichier n’est pas une pièce acceptée.'),
        findsOneWidget,
      );
    });

    testWidgets('la photo vient de la photothèque', (tester) async {
      final wizard = await _open(tester);
      wizard.photos.next = (bytes: pngHeader(), name: 'moi.jpg');

      await _tap(tester, 'Ajouter une photo');

      expect(wizard.photos.sources.single.name, 'gallery');
      expect(find.text('Fichier sélectionné'), findsOneWidget);
    });
  });

  group('étapes 2 à 4', () {
    testWidgets('nom trop court et e-mail invalide bloquent l’étape 2', (
      tester,
    ) async {
      final wizard = await _open(tester);
      await _step1(tester, wizard);
      expect(find.text('Étape 2 sur 5'), findsOneWidget);
      expect(find.text('Parlons de votre agence'), findsOneWidget);

      await _fill(tester, 0, 'A');
      await _fill(tester, 1, 'pas-un-email');
      await _continue(tester);

      expect(find.text(ProValidation.agencyName), findsOneWidget);
      expect(find.text(ProValidation.emailInvalid), findsOneWidget);
      expect(find.text('Étape 2 sur 5'), findsOneWidget);

      await _fill(tester, 0, 'Agence Mandat Sud');
      expect(find.text(ProValidation.agencyName), findsNothing);
    });

    testWidgets('secteur « Autre » exige une précision', (tester) async {
      final wizard = await _open(tester);
      await _step1(tester, wizard);

      await _fill(tester, 0, 'Agence Mandat Sud');
      await _fill(tester, 1, 'contact@mandat-sud.test');
      await _tap(tester, 'Immobilier');
      await _tap(tester, 'Autre');
      await _continue(tester);
      expect(find.text(ProValidation.sectorMissing), findsOneWidget);

      await _fill(tester, 2, 'Syndic de copropriété');
      await _continue(tester);
      expect(find.text('Étape 3 sur 5'), findsOneWidget);
    });

    testWidgets('SIREN : longueur puis clé de Luhn', (tester) async {
      final wizard = await _open(tester);
      await _step1(tester, wizard);
      await _step2(tester);
      expect(find.text('Étape 3 sur 5'), findsOneWidget);

      await _fill(tester, 0, '12345');
      await _continue(tester);
      expect(find.text(ProValidation.sirenLength), findsOneWidget);

      await _fill(tester, 0, '732829321');
      await _continue(tester);
      expect(find.text(ProValidation.sirenInvalid), findsOneWidget);
      expect(find.text('Étape 3 sur 5'), findsOneWidget);
    });

    testWidgets('SIRET : doit commencer par le SIREN et passer Luhn', (
      tester,
    ) async {
      final wizard = await _open(tester);
      await _step1(tester, wizard);
      await _step2(tester);

      await _fill(tester, 0, _validSiren);
      await _fill(tester, 1, '123');
      await _continue(tester);
      expect(find.text(ProValidation.siretLength), findsOneWidget);

      await _fill(tester, 1, '35600000000048');
      await _continue(tester);
      expect(find.text(ProValidation.siretInvalid), findsOneWidget);
    });

    testWidgets('téléphone et adresse : messages en ligne', (tester) async {
      final wizard = await _open(tester);
      await _step1(tester, wizard);
      await _step2(tester);

      await _fill(tester, 0, _validSiren);
      await _fill(tester, 2, '12 34');
      await _fill(tester, 4, '945');
      await _continue(tester);

      expect(find.text(ProValidation.phoneInvalid), findsOneWidget);
      expect(find.text(ProValidation.addressMissing), findsOneWidget);
      expect(find.text('Étape 3 sur 5'), findsOneWidget);
    });

    testWidgets('le logo est obligatoire à l’étape 4', (tester) async {
      final wizard = await _open(tester);
      await _step1(tester, wizard);
      await _step2(tester);
      await _step3(tester);
      expect(find.text('Étape 4 sur 5'), findsOneWidget);
      expect(find.text('Renforcez votre dossier'), findsOneWidget);

      await _continue(tester);

      expect(find.text(ProValidation.logoMissing), findsOneWidget);
      expect(find.text('Étape 4 sur 5'), findsOneWidget);
    });

    testWidgets(
      '« Retour » revient à l’étape précédente en gardant la saisie',
      (tester) async {
        final wizard = await _open(tester);
        await _step1(tester, wizard);
        await _fill(tester, 0, 'Agence Mandat Sud');

        await _tap(tester, 'Retour');

        expect(find.text('Étape 1 sur 5'), findsOneWidget);
        expect(find.text('Fichier sélectionné'), findsOneWidget);
        await _continue(tester);
        expect(find.text('Agence Mandat Sud'), findsOneWidget);
      },
    );
  });

  group('étape 5 et envoi', () {
    testWidgets('récapitulatif : valeurs saisies et pièces ajoutées', (
      tester,
    ) async {
      final wizard = await _open(tester);
      await _reachReview(tester, wizard);

      expect(find.text('Étape 5 sur 5'), findsOneWidget);
      expect(find.text('Tout est prêt ?'), findsOneWidget);
      expect(find.text('Jeanne Martin'), findsOneWidget);
      expect(find.text('Agence immobilière'), findsOneWidget);
      expect(find.text('Agence Mandat Sud'), findsOneWidget);
      expect(find.text('732 829 320'), findsOneWidget);
      expect(find.text('+33 6 12 34 56 78'), findsOneWidget);
      expect(find.text('contact@mandat-sud.test'), findsNothing);
      expect(find.text('Contact@Mandat-Sud.test'), findsOneWidget);
      expect(
        find.text('12 rue de la République, 94450 Limeil-Brévannes'),
        findsOneWidget,
      );
      expect(find.text('Ajoutée'), findsNWidgets(2));
      expect(find.text('Non fourni'), findsOneWidget);
      expect(find.text('Envoyer ma demande'), findsOneWidget);
    });

    testWidgets('sans acceptation des conditions, rien n’est envoyé', (
      tester,
    ) async {
      final wizard = await _open(tester);
      await _reachReview(tester, wizard);

      await _tap(tester, 'Envoyer ma demande');

      expect(find.text(ProValidation.termsMissing), findsOneWidget);
      expect(wizard.backend.submissions, isEmpty);
    });

    testWidgets('envoi nominal : corps multipart, puis « Demande envoyée »', (
      tester,
    ) async {
      final wizard = await _open(tester);
      await _reachReview(tester, wizard);

      await _tap(
        tester,
        'Je certifie l’exactitude de ces informations et j’accepte les conditions d’utilisation Pro.',
      );
      await _tap(tester, 'Envoyer ma demande');

      final call = wizard.backend.submissions.single;
      expect(call.path, '/organization-applications');
      expect(wizard.backend.fields(call), {
        'kind': 'agency',
        'first_name': 'Jeanne',
        'last_name': 'Martin',
        'name': 'Agence Mandat Sud',
        'email': 'Contact@Mandat-Sud.test',
        'sector': 'real_estate',
        'country': 'FR',
        'siren': _validSiren,
        'siret': _validSiret,
        'phone': '+33612345678',
        'address_line1': '12 rue de la République',
        'postal_code': '94450',
        'city': 'Limeil-Brévannes',
        'vat_regime': 'normal',
        'terms_accepted': '1',
      });
      final files = {
        for (final entry in wizard.backend.form(call).files)
          entry.key: entry.value,
      };
      expect(files.keys, unorderedEquals(['identity_document', 'logo']));
      expect(files['identity_document']!.filename, 'cni.pdf');
      expect(files['logo']!.filename, 'logo.png');
      expect(files['identity_document']!.length, 6);

      expect(find.text('Demande envoyée'), findsOneWidget);
      expect(find.text('Suivre ma demande'), findsOneWidget);
    });

    testWidgets('« Suivre ma demande » ouvre le suivi', (tester) async {
      final wizard = await _open(tester);
      await _reachReview(tester, wizard);
      await _tap(
        tester,
        'Je certifie l’exactitude de ces informations et j’accepte les conditions d’utilisation Pro.',
      );
      await _tap(tester, 'Envoyer ma demande');

      await _tap(tester, 'Suivre ma demande');

      expect(wizard.app.router.current.name, RouteName.proRequest);
      expect(find.text('Demande reçue'), findsOneWidget);
    });

    testWidgets('secteur « Autre » : sector_other est envoyé', (tester) async {
      final wizard = await _open(tester);
      await _step1(tester, wizard);
      await _fill(tester, 0, 'Agence Mandat Sud');
      await _fill(tester, 1, 'contact@mandat-sud.test');
      await _tap(tester, 'Immobilier');
      await _tap(tester, 'Autre');
      await _fill(tester, 2, 'Syndic de copropriété');
      await _continue(tester);
      await _step3(tester);
      await _step4(tester, wizard);
      await _tap(
        tester,
        'Je certifie l’exactitude de ces informations et j’accepte les conditions d’utilisation Pro.',
      );
      await _tap(tester, 'Envoyer ma demande');

      final fields = wizard.backend.fields(wizard.backend.submissions.single);
      expect(fields['sector'], 'other');
      expect(fields['sector_other'], 'Syndic de copropriété');
    });

    testWidgets(
      '422 : le message du serveur s’affiche sous le champ, à son étape',
      (tester) async {
        final backend = ProApplicationBackend()
          ..submitFailure = proProblems.invalid({
            'siren': ['Ce numéro SIREN n’est pas valide.'],
          });
        final wizard = await _open(tester, backend: backend);
        await _reachReview(tester, wizard);
        await _tap(
          tester,
          'Je certifie l’exactitude de ces informations et j’accepte les conditions d’utilisation Pro.',
        );

        await _tap(tester, 'Envoyer ma demande');

        expect(find.text('Étape 3 sur 5'), findsOneWidget);
        expect(find.text('Ce numéro SIREN n’est pas valide.'), findsOneWidget);
        expect(find.text('Demande envoyée'), findsNothing);

        await _fill(tester, 0, '73282932');
        expect(find.text('Ce numéro SIREN n’est pas valide.'), findsNothing);
      },
    );

    testWidgets(
      '409 : le message du serveur s’affiche en haut, sans changer d’étape',
      (tester) async {
        final backend = ProApplicationBackend()
          ..submitFailure = proProblems.alreadyOpen();
        final wizard = await _open(tester, backend: backend);
        await _reachReview(tester, wizard);
        await _tap(
          tester,
          'Je certifie l’exactitude de ces informations et j’accepte les conditions d’utilisation Pro.',
        );

        await _tap(tester, 'Envoyer ma demande');

        expect(find.text('Étape 5 sur 5'), findsOneWidget);
        expect(
          find.text(
            'Une demande d’espace professionnel est déjà en cours ou à corriger sur votre compte.',
          ),
          findsOneWidget,
        );
        expect(find.text('Demande envoyée'), findsNothing);
      },
    );

    testWidgets('une panne réseau n’est pas présentée comme un refus', (
      tester,
    ) async {
      final backend = ProApplicationBackend()
        ..submitFailure = problem(500, 'server_error', 'Service indisponible.');
      final wizard = await _open(tester, backend: backend);
      await _reachReview(tester, wizard);
      await _tap(
        tester,
        'Je certifie l’exactitude de ces informations et j’accepte les conditions d’utilisation Pro.',
      );

      await _tap(tester, 'Envoyer ma demande');

      expect(find.text('Service indisponible.'), findsOneWidget);
      expect(find.text('Demande envoyée'), findsNothing);
    });
  });

  group('correction d’une demande rejetée', () {
    ProApplication rejected() => ProApplication.fromJson(
      (proApplication(status: 'rejected', issues: rejectedIssues)['data']!
          as Map<String, Object?>),
    );

    testWidgets('l’assistant reprend la saisie et les pièces déjà déposées', (
      tester,
    ) async {
      await _open(tester, arguments: rejected());

      expect(_value(tester, 0), 'Koffi');
      expect(_value(tester, 1), 'Adjovi');
      expect(find.text('Fichier sélectionné'), findsOneWidget);
      await _continue(tester);
      expect(_value(tester, 0), 'Agence Mandat Sud');
      expect(_value(tester, 1), 'contact@mandat-sud.test');
    });

    testWidgets('le renvoi passe par la route de renvoi, sans pièce imposée', (
      tester,
    ) async {
      final wizard = await _open(tester, arguments: rejected());
      await _continue(tester);
      await _continue(tester);
      await _fill(tester, 0, '356000000');
      await _fill(tester, 0, _validSiren);
      await _continue(tester);
      await _continue(tester);
      await _tap(
        tester,
        'Je certifie l’exactitude de ces informations et j’accepte les conditions d’utilisation Pro.',
      );

      await _tap(tester, 'Envoyer ma demande');

      expect(wizard.backend.submissions, isEmpty);
      final call = wizard.backend.resubmissions.single;
      expect(
        call.path,
        '/organization-applications/$proApplicationId/resubmission',
      );
      expect(wizard.backend.form(call).files, isEmpty);
      expect(wizard.backend.fields(call)['siren'], _validSiren);
      expect(find.text('Demande envoyée'), findsOneWidget);
    });
  });

  testWidgets('déconnecté : pas d’assistant, aucun appel de demande', (
    tester,
  ) async {
    final server = ProApplicationBackend();
    final app = await pumpApp(
      tester,
      handler: server.handle,
      signedIn: false,
      location: RouteName.proAssistant,
      disableAnimations: true,
    );

    expect(find.text('Étape 1 sur 5'), findsNothing);
    expect(
      app.api.calls.where((call) => call.path.startsWith('/organization')),
      isEmpty,
    );
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    testWidgets('chaque étape tient à $width px, texte ×$scale', (
      tester,
    ) async {
      final wizard = await _open(
        tester,
        size: Size(width, 900),
        textScale: scale,
      );
      expect(_overflow(tester), isNull);
      await _step1(tester, wizard);
      expect(_overflow(tester), isNull);
      await _fill(tester, 0, 'A');
      await _continue(tester);
      expect(_overflow(tester), isNull);
      await _step2(tester);
      expect(_overflow(tester), isNull);
      await _step3(tester);
      expect(_overflow(tester), isNull);
      await _step4(tester, wizard);
      expect(_overflow(tester), isNull);
    });
  }
}
