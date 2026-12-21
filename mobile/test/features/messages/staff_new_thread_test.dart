import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/messages/models/messaging_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import 'staff_api.dart';

const _listPath = '/org/$org/reporting/tenants';

Finder _fields() => find.byType(TextField);

void main() {
  group('nouveau fil de l’agence', () {
    testWidgets('locataire : annuaire, bail unique, corps exact, fil ouvert', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: RouteName.newConversation,
      );
      final listing = harness.api.calls.firstWhere((c) => c.path == _listPath);
      expect(listing.query, {'page': 1, 'per_page': 20});
      expect(find.text('Awa Kpossou'), findsOneWidget);
      expect(find.text('Bail B-2026-014'), findsOneWidget);
      await choose(tester, 'Awa Kpossou');
      final leases = harness.api.calls.firstWhere(
        (c) => c.path == '/org/$org/reporting/leases',
      );
      expect(leases.query?['tenant'], tenantParty);
      expect(find.text('B-2026-014 · Résidence Lagune'), findsOneWidget);
      await fillForm(tester);
      await sendForm(tester);
      final body = Map<String, Object?>.of(
        lastPost(harness).body! as Map<String, Object?>,
      );
      expect(body.remove('client_id'), isNotEmpty);
      expect(body, {
        'kind': 'tenant',
        'party_id': tenantParty,
        'lease_id': leaseOne,
        'subject': 'Quittance',
        'body': 'Bonjour, voici votre quittance.',
      });
      expect(harness.router.current.name, RouteName.conversation);
    });

    testWidgets('recherche d’un locataire : q transmis à l’annuaire', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: RouteName.newConversation,
      );
      await tester.enterText(_fields().first, 'Kpossou');
      await tester.tap(find.byTooltip('Rechercher un destinataire'));
      await tester.pumpAndSettle();
      final last = harness.api.calls.lastWhere((c) => c.path == _listPath);
      expect(last.query?['q'], 'Kpossou');
    });

    testWidgets('plusieurs baux : le bail doit être choisi', (tester) async {
      final backend = StaffBackend()..leases = 'messages/directory_leases_two';
      final harness = await pumpAgency(
        tester,
        backend.handle,
        location: RouteName.newConversation,
      );
      await choose(tester, 'Awa Kpossou');
      await fillForm(tester);
      await sendForm(tester);
      expect(find.text('Choisissez le bail concerné.'), findsOneWidget);
      expect(
        harness.api.calls.where((c) => c.method == 'POST' && c.path == base),
        isEmpty,
      );
      await tester.tap(find.text('B-2026-027 · Résidence du Port'));
      await tester.pumpAndSettle();
      await sendForm(tester);
      expect(
        (lastPost(harness).body! as Map<String, Object?>)['lease_id'],
        '01a1ef80-1111-7000-8000-000000000b02',
      );
    });

    testWidgets('locataire sans bail : envoi impossible, motif affiché', (
      tester,
    ) async {
      final backend = StaffBackend()
        ..override = (call) => call.path == '/org/$org/reporting/leases'
            ? {
                'data': <Object?>[],
                'meta': {'page': 1, 'per_page': 20, 'total': 0, 'last_page': 1},
              }
            : null;
      await pumpAgency(
        tester,
        backend.handle,
        location: RouteName.newConversation,
      );
      await choose(tester, 'Koffi Mensah');
      expect(find.textContaining('aucun bail'), findsOneWidget);
    });

    testWidgets('propriétaire : fiche du mandant et mandat envoyés', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: RouteName.newConversation,
        arguments: ThreadKind.owner,
      );
      expect(find.text('Mandat M-2025-003'), findsOneWidget);
      await choose(tester, 'SCI Les Palmiers');
      expect(find.text('M-2025-003'), findsOneWidget);
      await fillForm(tester, subject: 'Compte rendu');
      await sendForm(tester);
      final body = Map<String, Object?>.of(
        lastPost(harness).body! as Map<String, Object?>,
      )..remove('client_id');
      expect(body, {
        'kind': 'owner',
        'party_id': ownerParty,
        'mandate_id': mandateId,
        'subject': 'Compte rendu',
        'body': 'Bonjour, voici votre quittance.',
      });
    });

    testWidgets('mandants hors forfait : message du serveur et reprise', (
      tester,
    ) async {
      final backend = StaffBackend()
        ..override = (call) => call.path == '/org/$org/reporting/mandants'
            ? problem(
                403,
                'feature_not_in_plan',
                'Cette fonction n’est pas incluse dans votre abonnement.',
              )
            : null;
      await pumpAgency(
        tester,
        backend.handle,
        location: RouteName.newConversation,
        arguments: ThreadKind.owner,
      );
      expect(
        find.text('Cette fonction n’est pas incluse dans votre abonnement.'),
        findsOneWidget,
      );
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('collègue : liste de l’équipe, fil interne créé', (
      tester,
    ) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: RouteName.newConversation,
        arguments: ThreadKind.internal,
      );
      expect(find.text('Awa Traoré'), findsOneWidget);
      expect(find.text('Gestionnaire'), findsOneWidget);
      await choose(tester, 'Awa Traoré');
      await fillForm(tester, subject: 'Planning des visites');
      await sendForm(tester);
      final body = Map<String, Object?>.of(
        lastPost(harness).body! as Map<String, Object?>,
      )..remove('client_id');
      expect(body, {
        'kind': 'internal',
        'recipient_id': colleagueId,
        'subject': 'Planning des visites',
        'body': 'Bonjour, voici votre quittance.',
      });
      expect(harness.router.current.name, RouteName.conversation);
      expect(find.text('Peux-tu faire la visite de 14 h ?'), findsOneWidget);
    });

    testWidgets('destinataire sans compte : 422 affiché, même clé au renvoi', (
      tester,
    ) async {
      var refuse = true;
      final backend = StaffBackend()
        ..override = (call) =>
            call.method == 'POST' && call.path == base && refuse
            ? apiProblem('messages/problem_recipient_not_found', status: 422)
            : null;
      final harness = await pumpAgency(
        tester,
        backend.handle,
        location: RouteName.newConversation,
      );
      await choose(tester, 'Awa Kpossou');
      await fillForm(tester);
      await sendForm(tester);
      expect(
        find.text(
          'Ce destinataire n’a pas de compte joignable : le message ne peut pas lui être remis.',
        ),
        findsOneWidget,
      );
      expect(harness.router.current.name, RouteName.newConversation);
      refuse = false;
      await sendForm(tester);
      final ids = harness.api.calls
          .where((c) => c.method == 'POST' && c.path == base)
          .map((c) => (c.body! as Map<String, Object?>)['client_id'])
          .toSet();
      expect(ids, hasLength(1));
      expect(harness.router.current.name, RouteName.conversation);
    });

    testWidgets('rôle sans droit : refus du serveur affiché', (tester) async {
      final backend = StaffBackend()
        ..override = (call) => call.method == 'POST' && call.path == base
            ? problem(
                403,
                'role_forbidden',
                'Votre rôle ne permet pas cette action.',
              )
            : null;
      await pumpAgency(
        tester,
        backend.handle,
        location: RouteName.newConversation,
      );
      await choose(tester, 'Awa Kpossou');
      await fillForm(tester);
      await sendForm(tester);
      expect(
        find.text('Votre rôle ne permet pas cette action.'),
        findsOneWidget,
      );
    });

    testWidgets('erreur de champ du serveur sur l’objet', (tester) async {
      final backend = StaffBackend()
        ..override = (call) => call.method == 'POST' && call.path == base
            ? problem(
                422,
                'validation_failed',
                'Les données sont invalides.',
                fieldErrors: {
                  'subject': ['L’objet ne peut pas dépasser 140 caractères.'],
                },
              )
            : null;
      await pumpAgency(
        tester,
        backend.handle,
        location: RouteName.newConversation,
      );
      await choose(tester, 'Awa Kpossou');
      await fillForm(tester);
      await sendForm(tester);
      expect(
        find.text('L’objet ne peut pas dépasser 140 caractères.'),
        findsOneWidget,
      );
    });

    testWidgets('sans destinataire : aucun appel d’écriture', (tester) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: RouteName.newConversation,
      );
      await fillForm(tester);
      await sendForm(tester);
      expect(find.text('Choisissez un locataire.'), findsOneWidget);
      expect(harness.api.calls.where((c) => c.method == 'POST'), isEmpty);
    });
  });
}
