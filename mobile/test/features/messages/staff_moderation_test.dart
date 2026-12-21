import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import 'staff_api.dart';

const _external = '/messages/conversations/$staffThreadId';
const _mute = '$base/$staffThreadId/mute';
const _ownMessage = '01a1ef82-0000-7000-8000-000000000002';

Map<String, Object?> _proof() => {
  'data': {
    'method': 'password',
    'confirmed_at': '2026-11-15T12:00:00+00:00',
    'expires_at': '2026-11-15T12:10:00+00:00',
  },
};

Future<void> _proveWith(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  expect(find.text('Confirmez votre identité'), findsOneWidget);
  await tester.tap(find.text('Mot de passe').last);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.enterText(find.byType(TextFormField).last, 'secret-de-test');
  await tester.tap(find.text('Confirmer'));
  await tester.pumpAndSettle();
}

Future<void> _fillRestriction(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Restreindre la contrepartie'));
  await tester.pumpAndSettle();
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, 'Messages répétés hors sujet');
  await tester.pump();
}

Future<void> sendText(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).last, text);
  await tester.pump();
  await tester.tap(find.byTooltip('Envoyer le message'));
  await tester.pumpAndSettle();
}

void main() {
  group('restriction de la contrepartie', () {
    testWidgets('sous preuve : refus 403, preuve, rejeu, bandeau', (
      tester,
    ) async {
      var proven = false;
      final backend = StaffBackend()
        ..override = (call) {
          if (call.path == '/auth/reauthentication') {
            proven = true;
            return _proof();
          }
          if (call.method == 'POST' && call.path == _mute) {
            return proven
                ? apiFixture('messages/staff_thread_muted')
                : apiProblem(
                    'messages/problem_reauthentication_required',
                    status: 403,
                  );
          }
          return null;
        };
      final harness = await pumpAgency(
        tester,
        backend.handle,
        location: _external,
      );
      expect(find.textContaining('Contrepartie restreinte'), findsNothing);
      await _fillRestriction(tester);
      await tester.tap(find.text('Restreindre'));
      await _proveWith(tester);
      final mutes = harness.api.calls.where(
        (c) => c.method == 'POST' && c.path == _mute,
      );
      expect(mutes, hasLength(2));
      expect(mutes.last.body, {
        'days': 30,
        'reason': 'Messages répétés hors sujet',
      });
      expect(
        harness.api.calls.where((c) => c.path == '/auth/reauthentication'),
        hasLength(1),
      );
      expect(
        find.textContaining('Contrepartie restreinte jusqu’au'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Messages répétés hors sujet'),
        findsOneWidget,
      );
      expect(find.byTooltip('Rétablir la contrepartie'), findsOneWidget);
    });

    testWidgets('preuve abandonnée : rien n’est restreint', (tester) async {
      final backend = StaffBackend()
        ..override = (call) => call.method == 'POST' && call.path == _mute
            ? apiProblem(
                'messages/problem_reauthentication_required',
                status: 403,
              )
            : null;
      final harness = await pumpAgency(
        tester,
        backend.handle,
        location: _external,
      );
      await _fillRestriction(tester);
      await tester.tap(find.text('Restreindre'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(
        harness.api.calls.where((c) => c.method == 'POST' && c.path == _mute),
        hasLength(1),
      );
      expect(
        find.textContaining('Contrepartie restreinte jusqu’au'),
        findsNothing,
      );
    });

    testWidgets('sans 2FA : message clair et chemin vers la sécurité', (
      tester,
    ) async {
      final backend = StaffBackend()
        ..override = (call) => call.method == 'POST' && call.path == _mute
            ? apiProblem('messages/problem_two_factor_required', status: 403)
            : null;
      final harness = await pumpAgency(
        tester,
        backend.handle,
        location: _external,
      );
      await _fillRestriction(tester);
      await tester.tap(find.text('Restreindre'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('demande la double authentification'),
        findsOneWidget,
      );
      await tester.tap(find.text('Activer la double authentification'));
      await tester.pumpAndSettle();
      expect(harness.router.current.name, RouteName.accountTwoFactor);
    });

    testWidgets('motif trop court : refusé sans appel serveur', (tester) async {
      final harness = await pumpAgency(
        tester,
        StaffBackend().handle,
        location: _external,
      );
      await tester.tap(find.byTooltip('Restreindre la contrepartie'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'abc');
      await tester.tap(find.text('Restreindre'));
      await tester.pumpAndSettle();
      expect(
        find.text('Le motif compte au moins 5 caractères'),
        findsOneWidget,
      );
      expect(
        harness.api.calls.where((c) => c.method == 'POST' && c.path == _mute),
        isEmpty,
      );
    });

    testWidgets('rétablissement : DELETE puis bandeau retiré', (tester) async {
      final backend = StaffBackend()
        ..override = (call) {
          if (call.method == 'DELETE' && call.path == _mute) {
            return apiFixture('messages/staff_thread');
          }
          if (call.method == 'GET' && call.path == '$base/$staffThreadId') {
            return apiFixture('messages/staff_thread_muted');
          }
          return null;
        };
      final harness = await pumpAgency(
        tester,
        backend.handle,
        location: _external,
      );
      expect(
        find.textContaining('Contrepartie restreinte jusqu’au'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Rétablir la contrepartie'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rétablir'));
      await tester.pumpAndSettle();
      expect(
        harness.api.calls.where((c) => c.method == 'DELETE' && c.path == _mute),
        hasLength(1),
      );
      expect(
        find.textContaining('Contrepartie restreinte jusqu’au'),
        findsNothing,
      );
      expect(find.byTooltip('Restreindre la contrepartie'), findsOneWidget);
    });

    testWidgets('gestionnaire : action non proposée', (tester) async {
      final backend = StaffBackend()..roles = 'agency/roles_manager';
      await pumpAgency(tester, backend.handle, location: _external);
      expect(find.byTooltip('Restreindre la contrepartie'), findsNothing);
      expect(find.byTooltip('Fermer la conversation'), findsOneWidget);
    });

    testWidgets('rôle illisible : action non proposée, fil lisible', (
      tester,
    ) async {
      final backend = StaffBackend()
        ..override = (call) => call.path == '/org/$org/roles'
            ? problem(500, 'server_error', 'Erreur du serveur.')
            : null;
      await pumpAgency(tester, backend.handle, location: _external);
      expect(find.byTooltip('Restreindre la contrepartie'), findsNothing);
      expect(
        find.text("Bonjour, il y a une fuite sous l'évier."),
        findsOneWidget,
      );
    });
  });

  group('retrait d’un message', () {
    StaffBackend withOwnMessage() => StaffBackend()
      ..override = (call) =>
          call.method == 'GET' && call.path == '$base/$staffThreadId'
          ? apiFixture('messages/staff_thread_own_message')
          : null;

    testWidgets('confirmation puis retrait du message', (tester) async {
      final backend = withOwnMessage();
      final inner = backend.override!;
      backend.override = (call) =>
          call.method == 'POST' &&
              call.path ==
                  '$base/$staffThreadId/messages/$_ownMessage/redaction'
          ? apiFixture('messages/staff_message_redacted')
          : inner(call);
      final harness = await pumpAgency(
        tester,
        backend.handle,
        location: _external,
      );
      expect(find.text('Nous passons demain.'), findsOneWidget);
      await tester.tap(find.text('Retirer ce message'));
      await tester.pumpAndSettle();
      expect(find.text('Retirer ce message ?'), findsOneWidget);
      await tester.tap(find.text('Retirer le message'));
      await tester.pumpAndSettle();
      expect(
        harness.api.calls.where((c) => c.path.endsWith('/redaction')),
        hasLength(1),
      );
      expect(find.text('Message retiré.'), findsOneWidget);
      expect(find.text('Nous passons demain.'), findsNothing);
      expect(find.text('Retirer ce message'), findsNothing);
    });

    testWidgets('« Conserver » : aucun appel', (tester) async {
      final harness = await pumpAgency(
        tester,
        withOwnMessage().handle,
        location: _external,
      );
      await tester.tap(find.text('Retirer ce message'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Conserver'));
      await tester.pumpAndSettle();
      expect(
        harness.api.calls.where((c) => c.path.endsWith('/redaction')),
        isEmpty,
      );
      expect(find.text('Nous passons demain.'), findsOneWidget);
    });

    testWidgets('délai dépassé : message du serveur affiché', (tester) async {
      final backend = withOwnMessage();
      final inner = backend.override!;
      backend.override = (call) => call.path.endsWith('/redaction')
          ? problem(
              409,
              'message_redaction_expired',
              'Le délai de retrait de 15 minutes est dépassé.',
            )
          : inner(call);
      await pumpAgency(tester, backend.handle, location: _external);
      await tester.tap(find.text('Retirer ce message'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retirer le message'));
      await tester.pumpAndSettle();
      expect(
        find.text('Le délai de retrait de 15 minutes est dépassé.'),
        findsOneWidget,
      );
      expect(find.text('Nous passons demain.'), findsOneWidget);
    });

    testWidgets('message d’autrui ou fil interne : pas de retrait', (
      tester,
    ) async {
      await pumpAgency(tester, StaffBackend().handle, location: _external);
      expect(find.text('Retirer ce message'), findsNothing);
    });
  });
}
