import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/messages/screens/new_staff_thread_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'staff_api.dart';

void main() {
  group('pièces jointes du nouveau fil', () {
    testWidgets('multipart : champs du message et attachments[]', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: RouteName.newConversation,
        picks: [pdf()],
      );
      await choose(tester, 'Awa Kpossou');
      await fillForm(tester);
      await tester.ensureVisible(find.text('Joindre un fichier'));
      await tester.tap(find.text('Joindre un fichier'));
      await tester.pumpAndSettle();
      expect(find.textContaining('quittance.pdf'), findsOneWidget);
      await sendForm(tester);
      final form = lastPost(harness).body! as FormData;
      final fields = {for (final e in form.fields) e.key: e.value};
      expect(fields['kind'], 'tenant');
      expect(fields['party_id'], tenantParty);
      expect(fields['lease_id'], leaseOne);
      expect(fields['client_id'], isNotEmpty);
      expect(form.files.map((e) => e.key), ['attachments[]']);
      expect(form.files.single.value.filename, 'quittance.pdf');
      expect(form.files.single.value.contentType.toString(), 'application/pdf');
    });

    testWidgets('retrait d’un fichier : le corps repasse en JSON', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: RouteName.newConversation,
        picks: [pdf()],
      );
      await choose(tester, 'Awa Kpossou');
      await fillForm(tester);
      await tester.ensureVisible(find.text('Joindre un fichier'));
      await tester.tap(find.text('Joindre un fichier'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Retirer quittance.pdf'));
      await tester.pumpAndSettle();
      expect(find.textContaining('quittance.pdf'), findsNothing);
      await sendForm(tester);
      expect(lastPost(harness).body, isA<Map<String, Object?>>());
    });

    testWidgets('plus de cinq fichiers : refus avant tout envoi', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: RouteName.newConversation,
        picks: [for (var i = 0; i < 6; i++) pdf('piece-$i.pdf')],
      );
      await tester.ensureVisible(find.text('Joindre un fichier'));
      await tester.tap(find.text('Joindre un fichier'));
      await tester.pumpAndSettle();
      expect(
        find.text('Cinq pièces jointes au plus par message.'),
        findsOneWidget,
      );
      expect(find.textContaining('piece-0.pdf'), findsNothing);
      expect(harness.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('fichier de plus de 10 Mo : refusé avec son nom', (
      tester,
    ) async {
      await pumpAgency(
        tester,
        StaffBackend().handle,
        location: RouteName.newConversation,
        picks: [
          (
            bytes: Uint8List(10 * 1024 * 1024 + 1),
            name: 'plan.pdf',
            mimeType: 'application/pdf',
          ),
        ],
      );
      await tester.ensureVisible(find.text('Joindre un fichier'));
      await tester.tap(find.text('Joindre un fichier'));
      await tester.pumpAndSettle();
      expect(find.textContaining('« plan.pdf » dépasse 10 Mo'), findsOneWidget);
    });
  });

  group('mise en page', () {
    for (final size in const [Size(320, 640), Size(375, 667)]) {
      testWidgets('${size.width.toInt()} px, texte x1,6 : aucun débordement', (
        tester,
      ) async {
        await pumpAgency(
          tester,
          StaffBackend().handle,
          location: RouteName.newConversation,
          size: size,
          textScale: 1.6,
          picks: [pdf('un-nom-de-fichier-vraiment-tres-long-pour-le-test.pdf')],
        );
        await choose(tester, 'Awa Kpossou');
        await tester.scrollUntilVisible(
          find.text('Joindre un fichier'),
          200,
          scrollable: find
              .descendant(
                of: find.byType(NewStaffThreadScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(find.text('Joindre un fichier'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
