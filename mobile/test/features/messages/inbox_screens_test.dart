import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/profile_harness.dart';
import 'messages_api.dart';

void main() {
  group('boîte du locataire', () {
    testWidgets('liste : contrepartie, objet, aperçu, non lu et support', (
      tester,
    ) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: tenantApi,
      );
      expect(find.text('Messages'), findsOneWidget);
      expect(find.text('Agence Lagune'), findsNWidgets(2));
      expect(find.text("Fuite sous l'évier"), findsOneWidget);
      expect(find.text('Quittance de septembre'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Non lue')), findsWidgets);
      expect(find.byTooltip('Nouvelle conversation'), findsOneWidget);
      expect(find.byTooltip('Actions pour Agence Lagune'), findsNWidgets(2));
      expect(find.text('Service client'), findsOneWidget);
      expect(find.textContaining('lecture seule'), findsNothing);
    });

    testWidgets('liste vide : message, bouton et recherche', (tester) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: (call) => call.path == '/tenant/conversations'
            ? apiFixture('messages/tenant_threads_empty')
            : null,
      );
      expect(find.text('Aucune conversation'), findsOneWidget);
      expect(find.text('Vos conversations apparaîtront ici.'), findsOneWidget);
      expect(find.text('Nouvelle conversation'), findsOneWidget);
    });

    testWidgets('toucher une ligne ouvre la conversation', (tester) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: tenantApi,
      );
      await tester.tap(find.text("Fuite sous l'évier"));
      await tester.pumpAndSettle();
      expect(harness.router.current.name, RouteName.conversation);
    });

    testWidgets('429 : message du serveur avec l’attente et reprise', (
      tester,
    ) async {
      var limited = true;
      await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: (call) {
          if (call.path == '/tenant/conversations') {
            return limited
                ? apiProblem('messages/problem_rate_limited', status: 429)
                : apiFixture('messages/tenant_threads');
          }
          return null;
        },
      );
      expect(
        find.text('Trop de requêtes envoyées. Réessayez dans 42 s.'),
        findsOneWidget,
      );
      limited = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text("Fuite sous l'évier"), findsOneWidget);
    });

    testWidgets('403 : message du serveur affiché', (tester) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: (call) => call.path == '/tenant/conversations'
            ? problem(
                403,
                'email_unverified',
                'Confirmez votre adresse e-mail pour accéder à cet espace.',
              )
            : null,
      );
      expect(
        find.text('Confirmez votre adresse e-mail pour accéder à cet espace.'),
        findsOneWidget,
      );
    });

    for (final (label, query) in [
      ('Non lues', {'unread': '1'}),
      ('À répondre', {'tab': 'awaiting'}),
      ('Envoyées', {'tab': 'sent'}),
      ('Archivées', {'tab': 'archived'}),
    ]) {
      testWidgets('filtre « $label » : requête $query', (tester) async {
        final harness = await pumpAsProfile(
          tester,
          profile: TestProfile.tenant,
          handler: tenantApi,
        );
        await tester.tap(find.text('Toutes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        final last = harness.api.calls.lastWhere(
          (c) => c.path == '/tenant/conversations',
        );
        for (final entry in query.entries) {
          expect(last.query?[entry.key], entry.value);
        }
        expect(find.text(label), findsOneWidget);
      });
    }

    testWidgets('recherche : paramètre search envoyé après la saisie', (
      tester,
    ) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: tenantApi,
      );
      await tester.enterText(find.byType(TextField), 'quittance');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      final last = harness.api.calls.lastWhere(
        (c) => c.path == '/tenant/conversations',
      );
      expect(last.query?['search'], 'quittance');
    });

    testWidgets('actions : marquer comme lu, archiver, ouvrir', (tester) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: (call) =>
            call.method == 'PATCH' ? <String, Object?>{} : tenantApi(call),
      );
      await tester.tap(find.byTooltip('Actions pour Agence Lagune').first);
      await tester.pumpAndSettle();
      expect(find.text('Ouvrir la conversation'), findsOneWidget);
      await tester.tap(find.text('Marquer comme lu'));
      await tester.pumpAndSettle();
      final read = harness.api.calls.singleWhere((c) => c.method == 'PATCH');
      expect(read.path, '/tenant/conversations/$threadId');
      expect(read.body, {'read': true});
      expect(find.text('Conversation marquée comme lue'), findsOneWidget);

      await tester.tap(find.byTooltip('Actions pour Agence Lagune').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archiver'));
      await tester.pumpAndSettle();
      expect(harness.api.calls.where((c) => c.method == 'PATCH').last.body, {
        'archived': true,
      });
      expect(find.text('Conversation archivée'), findsOneWidget);
    });

    testWidgets('actions : refus du serveur affiché, rien n’est annoncé', (
      tester,
    ) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: (call) => call.method == 'PATCH'
            ? problem(403, 'forbidden', 'Action refusée.')
            : tenantApi(call),
      );
      await tester.tap(find.byTooltip('Actions pour Agence Lagune').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archiver'));
      await tester.pumpAndSettle();
      expect(find.text('Action refusée.'), findsOneWidget);
      expect(find.text('Conversation archivée'), findsNothing);
    });

    testWidgets('« Afficher plus » charge la page suivante', (tester) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: (call) =>
            call.path == '/tenant/conversations' &&
                call.query?['cursor'] != null
            ? apiFixture('messages/tenant_threads_page2')
            : tenantApi(call),
      );
      await tester.ensureVisible(find.text('Afficher plus'));
      await tester.tap(find.text('Afficher plus'));
      await tester.pumpAndSettle();
      expect(harness.api.calls.any((c) => c.query?['cursor'] != null), isTrue);
    });

    testWidgets('interrogation toutes les 30 s tant que l’onglet est visible', (
      tester,
    ) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: tenantApi,
      );
      int lists() => harness.api.calls
          .where((c) => c.path == '/tenant/conversations')
          .length;
      final before = lists();
      await tester.pump(const Duration(seconds: 30));
      expect(lists(), before + 1);
    });

    testWidgets('320 px et texte x1,6 : aucun débordement', (tester) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.tenant,
        handler: tenantApi,
        size: const Size(320, 640),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('autres profils', () {
    testWidgets('voyageur : seul le support est proposé', (tester) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.traveler,
        handler: (_) => null,
      );
      expect(find.text('Aucune conversation'), findsOneWidget);
      expect(find.text('Service client'), findsOneWidget);
      expect(
        harness.api.calls.where((c) => c.path.contains('conversations')),
        isEmpty,
      );
    });

    testWidgets('mandant : lecture seule annoncée, pas de bouton d’écriture', (
      tester,
    ) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.owner,
        handler: (call) => call.path == '/owner/conversations'
            ? apiFixture('messages/tenant_threads')
            : null,
      );
      expect(find.textContaining('lecture seule'), findsOneWidget);
      expect(find.byTooltip('Nouvelle conversation'), findsNothing);
      expect(find.byTooltip('Actions pour Agence Lagune'), findsNWidgets(2));
    });

    testWidgets('agence : onglets locataires et mandants, réponse attendue', (
      tester,
    ) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.agency,
        handler: (call) => call.path.endsWith('/conversations')
            ? apiFixture('messages/staff_threads')
            : null,
      );
      expect(find.text('Locataires'), findsOneWidget);
      expect(find.text('Awa Kpossou'), findsOneWidget);
      expect(find.byTooltip('Nouvelle conversation'), findsOneWidget);
      await tester.tap(find.byTooltip('Type de conversation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mandants'));
      await tester.pumpAndSettle();
      final last = harness.api.calls.lastWhere(
        (c) => c.path.endsWith('/conversations'),
      );
      expect(last.query?['kind'], 'owner');
    });

    testWidgets('bailleur autonome : pas d’onglet mandants', (tester) async {
      await pumpAsProfile(
        tester,
        profile: TestProfile.landlord,
        handler: (call) => call.path.endsWith('/conversations')
            ? apiFixture('messages/staff_threads')
            : null,
      );
      await tester.tap(find.byTooltip('Type de conversation'));
      await tester.pumpAndSettle();
      expect(find.text('Équipe'), findsOneWidget);
      expect(find.text('Mandants'), findsNothing);
    });
  });
}
