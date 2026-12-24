import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'inspections_harness.dart';

Future<(Harness, InspectionsApi)> _open(
  WidgetTester tester, {
  String id = entryId,
  int tab = 0,
  InspectionsApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
  bool realAsync = false,
}) => openInspections(
  tester,
  reportRoute,
  arguments: ResourceArgs(id, tab: tab),
  server: server,
  size: size,
  textScale: textScale,
  realAsync: realAsync,
);

void main() {
  setUpInspections();

  group('onglet Rapport', () {
    testWidgets('résumé, cadre PDF, signataires et onglet des remarques', (
      tester,
    ) async {
      await _open(tester);
      for (final text in [
        'Rapport INS-000001',
        'Rapport',
        'Remarques (1)',
        'Entrée',
        'Enregistré',
        'PDF',
        'Signataires déclarés',
        'Koffi Adjovi · Agent',
        'Célestin Houdo · Locataire',
        'A refusé de signer',
        'Envoyer le rapport par e-mail',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.textContaining('2 pages'), findsOneWidget);
    });

    testWidgets('télécharger partage le PDF du serveur', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.byTooltip('Télécharger le rapport'));
      await tester.pumpAndSettle();
      expect(app.sharer.shared, hasLength(1));
      expect(app.sharer.shared.single.fileName, 'INS-000001.pdf');
      expect(app.sharer.shared.single.mimeType, 'application/pdf');
      expect(app.sharer.shared.single.bytes, pdfBytes);
      expect(find.text('Téléchargement de INS-000001.pdf'), findsOneWidget);
      final download = callsOf(app, 'DOWNLOAD').single;
      expect(download.path.endsWith('/inspections/$entryId/document'), isTrue);
    });

    testWidgets('envoi : adresse du client reprise, POST puis message', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await tapText(tester, 'Envoyer le rapport par e-mail');
      expect(find.text('Envoyer le rapport'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '');
      await tester.tap(find.text('Awa Diallo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Envoyer').last);
      await tester.pumpAndSettle();
      final post = callsOf(app, 'POST').single;
      expect(post.path.endsWith('/inspections/$entryId/send'), isTrue);
      expect(post.body, {'email': 'awa@example.test'});
      expect(find.text('Rapport envoyé à awa@example.test'), findsOneWidget);
    });

    testWidgets('envoi : adresse invalide refusée, aucune écriture', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await tapText(tester, 'Envoyer le rapport par e-mail');
      await tester.enterText(find.byType(EditableText), 'pas-une-adresse');
      await tester.tap(find.text('Envoyer').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Veuillez saisir une adresse e-mail valide.'),
        findsOneWidget,
      );
      expect(callsOf(app, 'POST'), isEmpty);
    });

    testWidgets('envoi refusé par le serveur : message du serveur', (
      tester,
    ) async {
      final server = InspectionsApi()
        ..script['POST /inspections/$entryId/send'] = [
          problem(
            422,
            'validation_failed',
            'Adresse e-mail refusée.',
            fieldErrors: {
              'email': ['Adresse e-mail refusée.'],
            },
          ),
        ];
      await _open(tester, server: server);
      await tapText(tester, 'Envoyer le rapport par e-mail');
      await tester.enterText(find.byType(EditableText), 'a@b.fr');
      await tester.tap(find.text('Envoyer').last);
      await tester.pumpAndSettle();
      expect(find.text('Adresse e-mail refusée.'), findsOneWidget);
    });

    testWidgets('comptable : aucun envoi proposé', (tester) async {
      final server = InspectionsApi()..roles = 'agency/roles_accountant';
      await _open(tester, server: server);
      expect(find.text('Envoyer le rapport par e-mail'), findsNothing);
    });

    testWidgets('état en cours : aperçu local avant signature, sans envoi', (
      tester,
    ) async {
      final server = InspectionsApi()..entry = 'inspection_in_progress';
      final (app, _) = await _open(tester, server: server, realAsync: true);
      expect(find.textContaining('aperçu avant signature'), findsOneWidget);
      expect(find.text('Envoyer le rapport par e-mail'), findsNothing);
      expect(
        callsOf(app, 'DOWNLOAD').any((c) => c.path.endsWith('/document')),
        isFalse,
      );
      expect(callsOf(app, 'POST'), isEmpty);
    });
  });

  group('onglet Remarques', () {
    testWidgets('fenêtre de complément et remarque ouverte', (tester) async {
      await _open(tester, tab: 1);
      expect(
        find.textContaining('Complément possible jusqu’au'),
        findsOneWidget,
      );
      expect(find.textContaining('chauffage jusqu’au'), findsOneWidget);
      expect(find.text('Une tache au plafond du salon.'), findsOneWidget);
      expect(find.text('Ouverte'), findsOneWidget);
      expect(find.text('Répondre'), findsOneWidget);
      expect(find.text('Envoyer le rapport par e-mail'), findsNothing);
    });

    testWidgets('répondre : POST avec décision et texte, remarque relue', (
      tester,
    ) async {
      final (app, _) = await _open(tester, tab: 1);
      await tester.tap(find.text('Répondre'));
      await tester.pumpAndSettle();
      expect(find.text('Répondre à la remarque'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'Ajoutée au dossier.');
      await tester.tap(find.text('Envoyer la réponse'));
      await tester.pumpAndSettle();
      final post = callsOf(app, 'POST').single;
      expect(
        post.path.endsWith('/inspection-remarks/$remarkId/answer'),
        isTrue,
      );
      expect(post.body, {'answer': 'accepted', 'body': 'Ajoutée au dossier.'});
      expect(find.text('Réponse envoyée au locataire'), findsOneWidget);
      expect(find.text('Répondue'), findsOneWidget);
      expect(find.text('Répondre'), findsNothing);
    });

    testWidgets('réponse trop courte : message, aucune écriture', (
      tester,
    ) async {
      final (app, _) = await _open(tester, tab: 1);
      await tester.tap(find.text('Répondre'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'a');
      await tester.tap(find.text('Envoyer la réponse'));
      await tester.pumpAndSettle();
      expect(
        find.text('La réponse doit comporter entre 2 et 1 000 caractères.'),
        findsOneWidget,
      );
      expect(callsOf(app, 'POST'), isEmpty);
    });

    testWidgets('comptable : remarque lisible, sans bouton Répondre', (
      tester,
    ) async {
      final server = InspectionsApi()..roles = 'agency/roles_accountant';
      await _open(tester, tab: 1, server: server);
      expect(find.text('Une tache au plafond du salon.'), findsOneWidget);
      expect(find.text('Répondre'), findsNothing);
    });

    testWidgets('aucune remarque : message centré', (tester) async {
      final server = InspectionsApi()..remarks = 'remarks_none';
      await _open(tester, tab: 1, server: server);
      expect(find.text('Aucune remarque'), findsOneWidget);
      expect(
        find.text('Le locataire n’a pas encore formulé de remarque.'),
        findsOneWidget,
      );
    });

    testWidgets('sortie : fenêtre de commentaire du locataire', (tester) async {
      final server = InspectionsApi()..exit = 'inspection_exit_recorded';
      await _open(tester, id: exitId, tab: 1, server: server);
      expect(
        find.textContaining('Le locataire peut commenter l’état de sortie'),
        findsOneWidget,
      );
    });
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = InspectionsApi()
      ..script['GET /inspections/$entryId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Rapport INS-000001'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('sans débordement à ${width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      for (final tab in [0, 1]) {
        await _open(
          tester,
          tab: tab,
          size: Size(width, 2400),
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: 'onglet $tab');
      }
    });
  }
}
