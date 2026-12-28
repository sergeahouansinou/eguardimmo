import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/features/spaces/widgets/space_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

const _declinedId = '01a1ef81-508b-7159-bcb5-3ec8b29c4721';

Future<Harness> _open(
  WidgetTester tester, {
  String location = RouteName.tenantRequests,
  FakeHandler handler = tenantApi,
  Size size = const Size(390, 2400),
  double textScale = 1,
  PhotoPicker? photoPicker,
}) => pumpApp(
  tester,
  handler: handler,
  location: location,
  size: size,
  textScale: textScale,
  photoPicker: photoPicker,
);

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _pickNature(WidgetTester tester) async {
  await _tap(tester, 'Choisir un type');
  await _tap(tester, 'Plomberie');
}

Future<void> _fillForm(WidgetTester tester) async {
  await _pickNature(tester);
  await tester.enterText(find.byType(TextField).at(0), 'Fuite sous l’évier');
  await tester.enterText(
    find.byType(TextField).at(1),
    'De l’eau coule sous l’évier de la cuisine.',
  );
  await tester.pumpAndSettle();
}

void main() {
  group('194 · liste des incidents', () {
    testWidgets('incidents du serveur avec leur état', (tester) async {
      await _open(tester);
      expect(find.text('Mes incidents'), findsOneWidget);
      expect(find.text('Prise électrique HS'), findsOneWidget);
      expect(find.text('Bruit au plafond'), findsOneWidget);
      expect(find.text('Classée sans suite'), findsOneWidget);
      expect(find.text('Annulée'), findsOneWidget);
      expect(find.text('Terminée'), findsOneWidget);
      expect(find.text('1 rendez-vous'), findsOneWidget);
    });

    testWidgets('« + » signale un incident même quand la liste est remplie', (
      tester,
    ) async {
      final app = await _open(tester);
      expect(find.text('Prise électrique HS'), findsOneWidget);
      await tester.tap(find.byTooltip('Signaler un incident'));
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.tenantNewRequest));
    });

    testWidgets('recherche : aucun résultat puis retour à tous', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(find.byType(TextField).first, 'introuvable');
      await tester.pumpAndSettle();
      expect(find.text('Aucun incident dans cette catégorie'), findsOneWidget);
      expect(find.text('Prise électrique HS'), findsNothing);

      await _tap(tester, 'Voir tous');
      expect(find.text('Prise électrique HS'), findsOneWidget);
    });

    testWidgets('échec du chargement : message puis reprise', (tester) async {
      var fail = true;
      await _open(
        tester,
        handler: (call) => call.path == '/tenant/interventions' && fail
            ? networkFailure()
            : tenantApi(call),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await _tap(tester, 'Réessayer');
      expect(find.text('Prise électrique HS'), findsOneWidget);
    });

    testWidgets('toucher un incident ouvre sa fiche', (tester) async {
      final app = await _open(tester);
      await _tap(tester, 'Fuite sous l\'évier');
      expect(
        app.router.current,
        const AppLocation(RouteName.tenantRequest, ResourceArgs(requestId)),
      );
      expect(find.text('Détail de l’incident'), findsOneWidget);
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(tester.takeException(), isNull);
    });
  });

  group('195 · signaler un incident', () {
    testWidgets(
      'formulaire complet : envoi, clé d’idempotence, fiche ouverte',
      (tester) async {
        final app = await _open(tester, location: RouteName.tenantNewRequest);
        await _fillForm(tester);
        await _tap(tester, 'Signaler l’incident');

        final post = app.api.calls.firstWhere((c) => c.method == 'POST');
        expect(post.path, '/tenant/interventions');
        expect(post.body, containsPair('lease_id', tenantLeaseId));
        expect(post.body, containsPair('title', 'Fuite sous l’évier'));
        expect(post.headers, contains('Idempotency-Key'));
        expect(
          post.body,
          containsPair('unit_id', '01a1ef81-4fa8-7008-9649-57ef36d615d7'),
        );
        expect(
          app.router.current,
          const AppLocation(RouteName.tenantRequest, ResourceArgs(requestId)),
        );
        expect(find.text('Détail de l’incident'), findsOneWidget);
      },
    );

    testWidgets('champs obligatoires : erreurs en ligne, rien n’est envoyé', (
      tester,
    ) async {
      final app = await _open(tester, location: RouteName.tenantNewRequest);
      expect(find.text('3 champs à remplir'), findsOneWidget);
      await _tap(tester, 'Signaler l’incident');
      expect(find.text('Choisissez un type de problème.'), findsOneWidget);
      expect(
        find.text('Le titre doit faire au moins 3 caractères.'),
        findsOneWidget,
      );
      expect(
        find.text('Décrivez le problème (3 caractères au moins).'),
        findsOneWidget,
      );
      expect(app.api.calls.where((c) => c.method == 'POST'), isEmpty);

      await _pickNature(tester);
      expect(find.text('Choisissez un type de problème.'), findsNothing);
      expect(find.text('2 champs à remplir'), findsOneWidget);
    });

    testWidgets('refus du serveur : message affiché, reprise possible', (
      tester,
    ) async {
      final app = await _open(
        tester,
        location: RouteName.tenantNewRequest,
        handler: (call) => call.method == 'POST'
            ? apiProblem('tenant/problem_too_many_open', status: 422)
            : tenantApi(call),
      );
      await _fillForm(tester);
      await _tap(tester, 'Signaler l’incident');
      expect(
        find.text('Trop de demandes ouvertes sur ce bail.'),
        findsOneWidget,
      );
      expect(app.router.current, const AppLocation(RouteName.tenantNewRequest));
    });

    testWidgets('photo ajoutée, puis retirée', (tester) async {
      final picker = FakePhotoPicker((bytes: pngHeader(), name: 'cuisine.png'));
      await _open(
        tester,
        location: RouteName.tenantNewRequest,
        photoPicker: picker,
      );
      expect(find.text('0 / 6 · 10 Mo max'), findsOneWidget);
      await _tap(tester, 'Ajouter');
      await _tap(tester, 'Choisir dans la photothèque');
      expect(picker.sources, [PhotoSource.gallery]);
      expect(find.text('1 / 6 · 10 Mo max'), findsOneWidget);

      await tester.tap(find.byIcon(SpIcons.close));
      await tester.pumpAndSettle();
      expect(find.text('0 / 6 · 10 Mo max'), findsOneWidget);
    });

    testWidgets('image illisible refusée avec un message', (tester) async {
      final picker = FakePhotoPicker((
        bytes: Uint8List.fromList([1, 2, 3]),
        name: 'x.png',
      ));
      await _open(
        tester,
        location: RouteName.tenantNewRequest,
        photoPicker: picker,
      );
      await _tap(tester, 'Ajouter');
      await _tap(tester, 'Choisir dans la photothèque');
      expect(find.textContaining('format d’image'), findsOneWidget);
      expect(find.text('0 / 6 · 10 Mo max'), findsOneWidget);
    });

    testWidgets('détails facultatifs : urgence choisie dans la feuille', (
      tester,
    ) async {
      final app = await _open(tester, location: RouteName.tenantNewRequest);
      await _fillForm(tester);
      await _tap(tester, 'Ajouter des détails · 3 champs facultatifs');
      expect(find.text('Niveau d’urgence'), findsOneWidget);
      await _tap(tester, 'Peut attendre');
      await _tap(tester, 'Urgent');
      await _tap(tester, 'Signaler l’incident');
      final post = app.api.calls.firstWhere((c) => c.method == 'POST');
      expect(post.body, containsPair('reported_urgency', 'urgent'));
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await _open(
        tester,
        location: RouteName.tenantNewRequest,
        size: const Size(320, 2400),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('196 · détail d’un incident', () {
    const path = '/profil/locataire/demandes/$requestId';

    testWidgets('en-tête, élément concerné, photos et chronologie', (
      tester,
    ) async {
      await _open(tester, location: path);
      expect(find.text('Fuite sous l\'évier'), findsOneWidget);
      expect(find.text('INT-2026-0001'), findsOneWidget);
      expect(find.text('Élément concerné'), findsOneWidget);
      expect(find.text('Plomberie'), findsOneWidget);
      expect(find.text('Chronologie'), findsOneWidget);
      expect(find.text('Un plombier passera cette semaine.'), findsOneWidget);
    });

    testWidgets('commentaire envoyé avec le texte saisi', (tester) async {
      final app = await _open(tester, location: path);
      await tester.enterText(
        find.byType(TextField).last,
        'Merci de passer vite.',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Envoyer le commentaire'));
      await tester.pumpAndSettle();
      final post = app.api.calls.lastWhere((c) => c.method == 'POST');
      expect(post.path, '/tenant/interventions/$requestId/comments');
      expect(post.body, {'text': 'Merci de passer vite.'});
    });

    testWidgets('annulation confirmée : état du serveur affiché', (
      tester,
    ) async {
      final app = await _open(tester, location: path);
      await _tap(tester, 'Annuler la demande');
      expect(find.text('Annuler cette demande ?'), findsOneWidget);
      await tester.tap(find.text('Annuler la demande').last);
      await tester.pumpAndSettle();
      expect(
        app.api.calls.last.path,
        '/tenant/interventions/$requestId/cancel',
      );
      expect(find.text('Annulée'), findsWidgets);
    });

    testWidgets('demande refusée : jalon et motif sans doublon', (
      tester,
    ) async {
      await _open(
        tester,
        location: '/profil/locataire/demandes/$_declinedId',
        handler: (call) => call.path == '/tenant/interventions/$_declinedId'
            ? apiFixture('tenant/intervention_declined')
            : tenantApi(call),
      );
      expect(find.text('Demande signalée.'), findsOneWidget);
      expect(find.text('Annuler la demande'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('échec du chargement : message puis reprise', (tester) async {
      var fail = true;
      await _open(
        tester,
        location: path,
        handler: (call) =>
            call.path == '/tenant/interventions/$requestId' && fail
            ? networkFailure()
            : tenantApi(call),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await _tap(tester, 'Réessayer');
      expect(find.text('Chronologie'), findsOneWidget);
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await _open(
        tester,
        location: path,
        size: const Size(320, 2400),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
