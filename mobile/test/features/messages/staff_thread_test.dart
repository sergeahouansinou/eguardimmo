import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/profile_harness.dart';
import 'messages_api.dart';
import 'staff_api.dart';

const _external = '/messages/conversations/$staffThreadId';
const _internal = '/messages/conversations/$internalThreadId';

void main() {
  group('fil interne', () {
    testWidgets('lecture, réponse : le fil entier revient du serveur', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: _internal,
      );
      expect(find.text('Peux-tu faire la visite de 14 h ?'), findsOneWidget);
      expect(find.text('Awa Traoré'), findsWidgets);
      expect(find.byTooltip('Actions de la conversation'), findsNothing);
      await sendText(tester, "Merci, à tout à l'heure.");
      final post = harness.api.calls.lastWhere(
        (c) =>
            c.method == 'POST' && c.path == '$base/$internalThreadId/messages',
      );
      expect(
        (post.body! as Map<String, Object?>)['body'],
        "Merci, à tout à l'heure.",
      );
      expect(find.text("Merci, à tout à l'heure."), findsOneWidget);
    });

    testWidgets('interrogation : le fil est relu, aucune route de messages', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: _internal,
      );
      final before = harness.api.calls
          .where((c) => c.path == '$base/$internalThreadId')
          .length;
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      expect(
        harness.api.calls.where((c) => c.path == '$base/$internalThreadId'),
        hasLength(before + 1),
      );
      expect(
        harness.api.calls.where(
          (c) =>
              c.path == '$base/$internalThreadId/messages' && c.method == 'GET',
        ),
        isEmpty,
      );
    });

    testWidgets('nouveau message de l’équipe à l’interrogation', (
      tester,
    ) async {
      var fresh = false;
      final backend = StaffBackend()
        ..override = (call) =>
            fresh &&
                call.method == 'GET' &&
                call.path == '$base/$internalThreadId'
            ? apiFixture('messages/internal_thread_replied')
            : null;
      await pumpAgency(tester, backend.handle, location: _internal);
      expect(find.text("Merci, à tout à l'heure."), findsNothing);
      fresh = true;
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      expect(find.text("Merci, à tout à l'heure."), findsOneWidget);
    });
  });

  group('pièces jointes à l’envoi', () {
    testWidgets('réponse multipart : body, client_id et attachments[]', (
      tester,
    ) async {
      final backend = StaffBackend()
        ..override = (call) =>
            call.method == 'POST' &&
                call.path == '$base/$staffThreadId/messages'
            ? apiFixture('messages/staff_message_posted_attachment')
            : null;
      final harness = await pumpAgency(
        tester,
        backend.handle,
        location: _external,
        picks: [pdf()],
      );
      await attachPdf(tester);
      expect(find.byTooltip('quittance.pdf'), findsOneWidget);
      await sendText(tester, 'Nous passons demain.');
      final form =
          harness.api.calls
                  .lastWhere(
                    (c) => c.method == 'POST' && c.path.endsWith('/messages'),
                  )
                  .body!
              as FormData;
      final fields = {for (final e in form.fields) e.key: e.value};
      expect(fields['body'], 'Nous passons demain.');
      expect(fields['client_id'], isNotEmpty);
      expect(form.files.map((e) => e.key), ['attachments[]']);
      expect(form.files.single.value.filename, 'quittance.pdf');
      expect(find.byTooltip('quittance.pdf'), findsNothing);
      expect(find.text('Nous passons demain.'), findsOneWidget);
    });

    testWidgets('sans fichier, la réponse reste du JSON', (tester) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: _external,
      );
      await sendText(tester, 'Nous passons demain.');
      final post = harness.api.calls.lastWhere(
        (c) => c.method == 'POST' && c.path.endsWith('/messages'),
      );
      expect(post.body, isA<Map<String, Object?>>());
    });

    testWidgets('pièce jointe de l’agence en échec : texte et fichier gardés', (
      tester,
    ) async {
      final backend = StaffBackend()
        ..override = (call) =>
            call.method == 'POST' &&
                call.path == '$base/$staffThreadId/messages'
            ? problem(
                409,
                'conversation_storage_full',
                'Le volume de pièces jointes de ce fil est atteint.',
              )
            : null;
      await pumpAgency(
        tester,
        backend.handle,
        location: _external,
        picks: [pdf()],
      );
      await attachPdf(tester);
      await sendText(tester, 'Nous passons demain.');
      expect(
        find.text('Le volume de pièces jointes de ce fil est atteint.'),
        findsOneWidget,
      );
      expect(find.byTooltip('quittance.pdf'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Nous passons demain.',
      );
    });

    testWidgets('le locataire n’a pas de bouton Joindre', (tester) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: tenantApi,
        location: '/messages/conversations/$threadId',
      );
      expect(find.byIcon(PlancheIcons.arrowUp), findsOneWidget);
      expect(find.byTooltip('Joindre une photo ou un fichier'), findsOneWidget);
    });

    testWidgets('mandant : ni saisie ni bouton Joindre', (tester) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.owner,
        handler: (call) {
          if (call.path == '/owner/conversations/$threadId') {
            return apiFixture('messages/tenant_thread');
          }
          return call.path.endsWith('/messages')
              ? apiFixture('messages/tenant_messages_after_empty')
              : null;
        },
        location: '/messages/conversations/$threadId',
      );
      expect(find.byTooltip('Joindre une photo ou un fichier'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('photo de la galerie : jointe en JPEG puis retirée', (
      tester,
    ) async {
      final photos = FakePhotoPicker((
        bytes: Uint8List.fromList(List.filled(32, 1)),
        name: 'fuite.jpg',
      ));
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: _external,
        photoPicker: photos,
      );
      await tester.tap(find.byTooltip('Joindre une photo ou un fichier'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Photos et captures d’écran'));
      await tester.pumpAndSettle();
      expect(photos.sources, [PhotoSource.gallery]);
      expect(find.byTooltip('fuite.jpg'), findsOneWidget);
      await tester.tap(find.byTooltip('Retirer fuite.jpg'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('fuite.jpg'), findsNothing);
      await sendText(tester, 'Nous passons demain.');
      expect(
        harness.api.calls
            .lastWhere(
              (c) => c.method == 'POST' && c.path.endsWith('/messages'),
            )
            .body,
        isA<Map<String, Object?>>(),
      );
    });

    testWidgets('pièces sans texte : envoi refusé et explication', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: _external,
        picks: [pdf()],
      );
      await attachPdf(tester);
      await tester.tap(find.byIcon(PlancheIcons.arrowUp));
      await tester.pumpAndSettle();
      expect(
        find.text('Ajoutez un message pour accompagner vos pièces jointes.'),
        findsOneWidget,
      );
      expect(
        harness.api.calls.where(
          (c) => c.method == 'POST' && c.path.endsWith('/messages'),
        ),
        isEmpty,
      );
    });

    testWidgets('plus de cinq pièces : cinq gardées et prévenu', (
      tester,
    ) async {
      await pumpAgency(
        tester,
        StaffBackend().handle,
        location: _external,
        picks: [for (var i = 0; i < 6; i++) pdf('piece-$i.pdf')],
      );
      await attachPdf(tester);
      expect(find.text('5 fichiers au plus par message'), findsOneWidget);
      expect(find.byTooltip('piece-4.pdf'), findsOneWidget);
      expect(find.byTooltip('piece-5.pdf'), findsNothing);
    });

    testWidgets('fichier de plus de 10 Mo : refusé avec son nom', (
      tester,
    ) async {
      await pumpAgency(
        tester,
        StaffBackend().handle,
        location: _external,
        picks: [
          (
            bytes: Uint8List(10 * 1024 * 1024 + 1),
            name: 'plan.pdf',
            mimeType: 'application/pdf',
          ),
        ],
      );
      await attachPdf(tester);
      expect(find.textContaining('« plan.pdf » dépasse'), findsOneWidget);
      expect(find.byTooltip('plan.pdf'), findsNothing);
    });
  });

  group('mise en page du fil', () {
    for (final size in const [Size(320, 640), Size(375, 667)]) {
      testWidgets('${size.width.toInt()} px, texte x1,6 : aucun débordement', (
        tester,
      ) async {
        final backend = StaffBackend()
          ..override = (call) =>
              call.method == 'GET' && call.path == '$base/$staffThreadId'
              ? apiFixture('messages/staff_thread_own_message')
              : null;
        await pumpAgency(
          tester,
          backend.handle,
          location: _external,
          size: size,
          textScale: 1.6,
          picks: [pdf('un-nom-de-fichier-vraiment-tres-long-pour-le-test.pdf')],
        );
        await attachPdf(tester);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Actions de la conversation'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
