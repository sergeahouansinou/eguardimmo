import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'campaigns_backend.dart';
import 'campaigns_harness.dart';

Future<Harness> _open(
  WidgetTester tester,
  CampaignsBackend backend, {
  String id = draftId,
  Size size = const Size(390, 844),
  double textScale = 1,
  List<PickedAttachment> files = const [],
}) => pumpCampaigns(
  tester,
  handler: backend.handle,
  location: RouteName.agencyCampaign,
  arguments: ResourceArgs(id),
  size: size,
  textScale: textScale,
  pickable: files,
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _prove(WidgetTester tester) async {
  await tester.pumpAndSettle();
  expect(find.text('Confirmez votre identité'), findsOneWidget);
  await tester.enterText(find.byType(TextFormField).last, '123456');
  await tester.tap(find.text('Confirmer'));
  await tester.pumpAndSettle();
}

Iterable<RecordedCall> _posts(CampaignsBackend backend, String suffix) =>
    backend.log.where(
      (c) => c.method == 'POST' && c.path == '$campaignsPath$suffix',
    );

final _pdf = (
  bytes: Uint8List.fromList('%PDF-1.4 avis'.codeUnits),
  name: 'avis.pdf',
  mimeType: 'application/pdf',
);

void main() {
  testWidgets('le brouillon montre contenu, audience et actions', (
    tester,
  ) async {
    await _open(tester, CampaignsBackend());
    expect(find.text('Coupure d\'eau mardi'), findsOneWidget);
    expect(find.text('Brouillon'), findsOneWidget);
    expect(
      find.text(
        'Bonjour {{ Prénom }}, l\'eau sera coupée mardi pour {{ Bien }}.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tous les locataires'), findsOneWidget);
    expect(find.text('Tous les immeubles'), findsOneWidget);
    expect(find.text('Aucune pièce jointe.'), findsOneWidget);
    expect(find.text('Modifier'), findsOneWidget);
    expect(find.text('Envoyer un test'), findsOneWidget);
    expect(find.text('Programmer l’envoi'), findsOneWidget);
    expect(find.text('Envoyer maintenant'), findsOneWidget);
  });

  testWidgets('une diffusion envoyée montre ses résultats, sans action', (
    tester,
  ) async {
    await _open(tester, CampaignsBackend(), id: sentId);
    expect(find.text('Résultats'), findsOneWidget);
    expect(find.text('19 (50 %)'), findsOneWidget);
    expect(find.text('convocation.pdf'), findsOneWidget);
    expect(find.text('Tous les mandants'), findsOneWidget);
    expect(find.text('Immeubles'), findsNothing);
    expect(find.text('Envoyer maintenant'), findsNothing);
    expect(find.byTooltip('Retirer convocation.pdf'), findsNothing);
    expect(find.text('Joindre un PDF'), findsNothing);
  });

  testWidgets('l’envoi demande une preuve à deux facteurs puis rejoue', (
    tester,
  ) async {
    final backend = CampaignsBackend();
    final harness = await _open(tester, backend);
    await tester.tap(find.text('Envoyer maintenant'));
    await tester.pumpAndSettle();
    expect(find.text('Envoyer maintenant ?'), findsOneWidget);
    await tester.tap(find.text('Envoyer'));
    await _prove(tester);
    expect(_posts(backend, '/$draftId/send'), hasLength(2));
    final proof = harness.api.calls.singleWhere(
      (c) => c.path == '/auth/reauthentication',
    );
    expect(proof.body, {'code': '123456'});
    expect(find.text('Envoi en cours'), findsOneWidget);
    expect(find.text('Envoyer maintenant'), findsNothing);
  });

  testWidgets('renoncer à la confirmation n’envoie rien', (tester) async {
    final backend = CampaignsBackend();
    await _open(tester, backend);
    await tester.tap(find.text('Envoyer maintenant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pas maintenant'));
    await tester.pumpAndSettle();
    expect(_posts(backend, '/$draftId/send'), isEmpty);
    expect(find.text('Brouillon'), findsOneWidget);
  });

  testWidgets('sans 2FA, un message mène à l’activation dans le compte', (
    tester,
  ) async {
    final backend = CampaignsBackend()..twoFactor = false;
    final harness = await _open(tester, backend);
    await tester.tap(find.text('Envoyer maintenant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Envoyer'));
    await tester.pumpAndSettle();
    expect(find.text('Double authentification requise'), findsOneWidget);
    expect(find.textContaining('site'), findsNothing);
    expect(find.textContaining('espace web'), findsNothing);
    expect(
      harness.api.calls.any((c) => c.path == '/auth/reauthentication'),
      isFalse,
    );
    await tester.tap(find.text('Activer la double authentification'));
    await tester.pumpAndSettle();
    expect(harness.router.current.name, RouteName.accountTwoFactor);
  });

  testWidgets('la programmation envoie l’instant choisi après preuve', (
    tester,
  ) async {
    final backend = CampaignsBackend();
    await _open(tester, backend);
    await _tap(tester, find.text('Programmer l’envoi'));
    await tester.pumpAndSettle();
    expect(find.text('Heure : 09:00'), findsOneWidget);
    await tester.tap(find.text('Programmer'));
    await _prove(tester);
    final sent = _posts(backend, '/$draftId/schedule');
    expect(sent, hasLength(2));
    expect(sent.last.body, {
      'scheduled_at': DateTime(2026, 11, 16, 9).toUtc().toIso8601String(),
    });
    expect(find.text('Programmée'), findsOneWidget);
    expect(find.text('Annuler la programmation'), findsOneWidget);
  });

  testWidgets('le serveur reste juge d’une programmation trop proche', (
    tester,
  ) async {
    final backend = CampaignsBackend()..scheduleTooSoon = true;
    await _open(tester, backend);
    await _tap(tester, find.text('Programmer l’envoi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Programmer'));
    await _prove(tester);
    expect(
      find.text(
        'La programmation doit être au moins 15 minutes dans le futur.',
      ),
      findsOneWidget,
    );
    expect(_posts(backend, '/$draftId/schedule'), hasLength(2));
    expect(find.text('Envoyer maintenant'), findsOneWidget);
  });

  testWidgets('un test part à l’adresse de l’auteur', (tester) async {
    final backend = CampaignsBackend();
    await _open(tester, backend);
    await _tap(tester, find.text('Envoyer un test'));
    await tester.pumpAndSettle();
    final test = _posts(backend, '/test').single;
    expect(test.body, {
      'subject': 'Coupure d\'eau mardi',
      'body': 'Bonjour {{ Prénom }}, l\'eau sera coupée mardi pour {{ Bien }}.',
      'audience': 'tenants',
    });
    expect(find.text('Test envoyé à awa@agence.bj.'), findsOneWidget);
  });

  testWidgets('une diffusion programmée s’annule après confirmation', (
    tester,
  ) async {
    final backend = CampaignsBackend();
    await _open(tester, backend, id: scheduledId);
    await _tap(tester, find.text('Annuler la programmation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler la diffusion'));
    await tester.pumpAndSettle();
    expect(_posts(backend, '/$scheduledId/cancel'), hasLength(1));
    expect(find.text('Annulée'), findsOneWidget);
    expect(find.text('Envoyer maintenant'), findsNothing);
  });

  testWidgets('un PDF se joint puis se retire', (tester) async {
    final backend = CampaignsBackend();
    final harness = await _open(tester, backend, files: [_pdf]);
    await _tap(tester, find.text('Joindre un PDF'));
    await tester.pumpAndSettle();
    final upload = _posts(backend, '/$draftId/attachments').single;
    final form = upload.body! as FormData;
    expect(form.files.single.key, 'file');
    expect(form.files.single.value.filename, 'avis.pdf');
    expect(find.text('avis.pdf'), findsOneWidget);
    expect(find.text('Pièces jointes (1/3)'), findsOneWidget);
    await tester.tap(find.byTooltip('Retirer avis.pdf'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retirer'));
    await tester.pumpAndSettle();
    expect(
      harness.api.calls.any(
        (c) =>
            c.method == 'DELETE' &&
            c.path == '$campaignsPath/$draftId/attachments/$attachmentId',
      ),
      isTrue,
    );
    expect(find.text('Aucune pièce jointe.'), findsOneWidget);
  });

  testWidgets('un PDF de plus de 5 Mo est refusé sans appel serveur', (
    tester,
  ) async {
    final backend = CampaignsBackend();
    await _open(
      tester,
      backend,
      files: [
        (
          bytes: Uint8List(5 * 1024 * 1024 + 1),
          name: 'gros.pdf',
          mimeType: 'application/pdf',
        ),
      ],
    );
    await _tap(tester, find.text('Joindre un PDF'));
    await tester.pumpAndSettle();
    expect(find.text('Ce PDF dépasse 5 Mo.'), findsOneWidget);
    expect(_posts(backend, '/$draftId/attachments'), isEmpty);
  });

  testWidgets('à 320 px le détail et la feuille de programmation tiennent', (
    tester,
  ) async {
    await _open(
      tester,
      CampaignsBackend(),
      size: const Size(320, 640),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
    final footer = find.widgetWithText(FilledButton, 'Envoyer maintenant');
    expect(tester.getSize(footer).height, lessThanOrEqualTo(40));
    await _tap(tester, find.text('Programmer l’envoi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
