import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:eguardimmo/features/messages/models/messaging_scope.dart';
import 'package:eguardimmo/features/profiles/models/profile_space.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/profile_harness.dart';
import 'messages_api.dart';
import 'staff_api.dart';

Finder _inSheet(Finder finder) =>
    find.descendant(of: find.byType(PlancheSheetPanel), matching: finder);

Future<void> _pick(WidgetTester tester, String name) async {
  await tester.tap(_inSheet(find.text(name)));
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester, {String subject = 'Quittance'}) async {
  final fields = _inSheet(find.byType(TextField));
  await tester.enterText(fields.at(0), subject);
  await tester.enterText(fields.at(1), 'Bonjour, voici votre quittance.');
  await tester.pump();
}

Future<void> _start(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Démarrer la conversation'));
  await tester.tap(find.text('Démarrer la conversation'));
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Nouvelle conversation'));
  await tester.pumpAndSettle();
}

void main() {
  group('feuille « Nouvelle conversation » de l’équipe', () {
    testWidgets('type de destinataire, choix, démarrage, toast et fil', (
      tester,
    ) async {
      final harness = await pumpAgency(tester, StaffBackend().handle);
      await _openSheet(tester);
      expect(find.text('Rechercher un utilisateur…'), findsOneWidget);
      expect(find.text('Locataire'), findsWidgets);
      await tester.tap(find.byType(PlancheSelectField<ThreadKind>));
      await tester.pumpAndSettle();
      expect(find.text('Mandant'), findsWidgets);
      expect(find.text('Équipe'), findsWidgets);
      await tester.tap(find.text('Locataire').last);
      await tester.pumpAndSettle();
      await _pick(tester, 'Awa Kpossou');
      await _fill(tester);
      await _start(tester);
      expect(lastPost(harness).body, containsPair('kind', 'tenant'));
      expect(find.text('Conversation démarrée'), findsOneWidget);
      expect(harness.router.current.name, RouteName.conversation);
    });

    testWidgets('« Changer » rouvre la recherche du destinataire', (
      tester,
    ) async {
      await pumpAgency(tester, StaffBackend().handle);
      await _openSheet(tester);
      await _pick(tester, 'Awa Kpossou');
      expect(find.text('Rechercher un utilisateur…'), findsNothing);
      await tester.tap(find.text('Changer'));
      await tester.pumpAndSettle();
      expect(find.text('Rechercher un utilisateur…'), findsOneWidget);
    });

    testWidgets('moins de deux caractères : consigne, aucun appel', (
      tester,
    ) async {
      final harness = await pumpAgency(tester, StaffBackend().handle);
      await _openSheet(tester);
      final before = harness.api.calls.length;
      await tester.enterText(_inSheet(find.byType(TextField)).first, 'A');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(find.text('Tapez au moins 2 caractères'), findsOneWidget);
      expect(harness.api.calls.length, before);
    });

    testWidgets('objet et message vides : consignes, aucun envoi', (
      tester,
    ) async {
      final harness = await pumpAgency(tester, StaffBackend().handle);
      await _openSheet(tester);
      await _pick(tester, 'Awa Kpossou');
      await _start(tester);
      expect(find.textContaining('L’objet est obligatoire'), findsOneWidget);
      expect(find.text('Le message ne peut pas être vide.'), findsOneWidget);
      expect(harness.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    testWidgets('« Annuler » ferme la feuille sans rien créer', (tester) async {
      final harness = await pumpAgency(tester, StaffBackend().handle);
      await _openSheet(tester);
      await tester.ensureVisible(find.text('Annuler'));
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.text('Rechercher un utilisateur…'), findsNothing);
      expect(harness.router.current.name, RouteName.messages);
      expect(harness.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });

    for (final size in const [Size(320, 640), Size(375, 667)]) {
      testWidgets('${size.width.toInt()} px, texte x1,6 : aucun débordement', (
        tester,
      ) async {
        await pumpAgency(
          tester,
          StaffBackend().handle,
          size: size,
          textScale: 1.6,
        );
        await _openSheet(tester);
        await _pick(tester, 'Awa Kpossou');
        await tester.enterText(
          _inSheet(find.byType(TextField)).first,
          'x' * 60,
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('feuille « Nouvelle conversation » du locataire', () {
    testWidgets('agence du bail, démarrage, toast et fil', (tester) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: (call) =>
            call.path == '/tenant/conversations' && call.method == 'POST'
            ? apiFixture('messages/tenant_thread')
            : tenantApi(call),
      );
      await _openSheet(tester);
      expect(find.text('Bail B-2026-014'), findsOneWidget);
      expect(find.textContaining('ni un congé'), findsOneWidget);
      await _fill(tester, subject: 'Fuite');
      await _start(tester);
      final post = harness.api.calls.firstWhere(
        (c) => c.method == 'POST' && c.path == '/tenant/conversations',
      );
      expect(post.body, containsPair('subject', 'Fuite'));
      expect(find.text('Conversation démarrée'), findsOneWidget);
      expect(harness.router.current.name, RouteName.conversation);
    });

    testWidgets('aucun bail : explication, pas de formulaire', (tester) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: (call) => call.path == '/tenant/conversations/options'
            ? {'data': <Object?>[]}
            : tenantApi(call),
      );
      await _openSheet(tester);
      expect(find.text('Aucun bail ne permet d’écrire'), findsOneWidget);
      expect(find.text('Démarrer la conversation'), findsNothing);
    });

    testWidgets('options indisponibles : erreur et reprise', (tester) async {
      var broken = true;
      await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: (call) =>
            call.path == '/tenant/conversations/options' && broken
            ? problem(503, 'service_unavailable', 'Service indisponible.')
            : tenantApi(call),
      );
      await _openSheet(tester);
      expect(find.text('Service indisponible.'), findsOneWidget);
      broken = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Démarrer la conversation'), findsOneWidget);
    });

    for (final size in const [Size(320, 640), Size(375, 667)]) {
      testWidgets('${size.width.toInt()} px, texte x1,6 : aucun débordement', (
        tester,
      ) async {
        await pumpAsProfile(
          tester,
          profile: TestProfile.tenant,
          handler: tenantApi,
          size: size,
          textScale: 1.6,
        );
        await _openSheet(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('MessagingScope : seul le locataire et l’équipe écrivent', (
    tester,
  ) async {
    await pumpAsProfile(
      tester,
      profile: TestProfile.owner,
      handler: (_) => null,
    );
    expect(find.byTooltip('Nouvelle conversation'), findsNothing);
    expect(const MessagingScope(space: SpaceKind.owner).canAttach, isFalse);
  });
}
