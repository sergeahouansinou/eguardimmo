import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/invitations/models/received_invitation.dart';
import 'package:eguardimmo/features/invitations/services/invitations_service.dart';
import 'package:eguardimmo/features/invitations/viewmodels/invitations_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import 'invitations_backend.dart';

Future<Harness> _open(
  WidgetTester tester,
  InvitationsBackend backend, {
  bool signedIn = true,
  Size size = const Size(390, 1400),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: (call) => backend.handle(call),
  location: RouteName.invitations,
  signedIn: signedIn,
  size: size,
  textScale: textScale,
  now: pumpNow,
  disableAnimations: true,
);

InvitationsBackend _all({bool requiresTwoFactor = false}) =>
    InvitationsBackend([
      teamInvitation(requiresTwoFactor: requiresTwoFactor),
      ownerInvitation(),
      tenantInvitation(),
    ]);

void main() {
  testWidgets('affiche les trois sortes d’invitation avec leur validité', (
    tester,
  ) async {
    await _open(tester, _all());

    expect(find.text('Mes invitations'), findsOneWidget);
    expect(find.text('Agence Mandat Sud'), findsOneWidget);
    expect(find.text('par Cédric Kirk'), findsOneWidget);
    expect(find.text('Équipe'), findsOneWidget);
    expect(find.text('Gestionnaire'), findsOneWidget);
    expect(find.text('Tous les biens'), findsOneWidget);
    expect(find.text('Expire dans 6 jours'), findsOneWidget);
    expect(
      find.text('« Bienvenue, vous gérez le secteur Boissy-Saint-Léger. »'),
      findsOneWidget,
    );
    expect(find.text('Bois Fleuri'), findsOneWidget);
    expect(find.text('Propriétaire'), findsOneWidget);
    expect(find.text('Titulaire'), findsOneWidget);
    expect(find.text('Les biens de votre mandat'), findsOneWidget);
    expect(find.text('Expire dans 2 jours'), findsOneWidget);
    expect(find.text('UNS Immobilier'), findsOneWidget);
    expect(find.text('Locataire'), findsOneWidget);
    expect(find.text('Espace locataire'), findsOneWidget);
    expect(find.text('Expirée le 10 nov. 2026'), findsOneWidget);
    expect(
      find.text(
        'Cette invitation a expiré. Demandez à l’agence de la renvoyer.',
      ),
      findsOneWidget,
    );
    expect(find.text('Masquer'), findsOneWidget);
    expect(find.text('Accepter'), findsNWidgets(2));
    expect(find.text('Refuser'), findsNWidgets(2));
    expect(find.text('Double authentification requise'), findsNothing);
  });

  testWidgets(
    'rappel de double authentification seulement si exigée et absente',
    (tester) async {
      final app = await _open(tester, _all(requiresTwoFactor: true));

      expect(find.text('Double authentification requise'), findsOneWidget);
      expect(
        find.text('Elle est exigée pour rejoindre une agence.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Double authentification requise'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.accountTwoFactor);
    },
  );

  testWidgets('pas de rappel quand la double authentification est active', (
    tester,
  ) async {
    await _open(
      tester,
      InvitationsBackend([
        teamInvitation(requiresTwoFactor: true),
      ], twoFactor: true),
    );

    expect(find.text('Agence Mandat Sud'), findsOneWidget);
    expect(find.text('Double authentification requise'), findsNothing);
  });

  testWidgets('aucune invitation : état vide et Actualiser recharge', (
    tester,
  ) async {
    final backend = InvitationsBackend(const []);
    await _open(tester, backend);

    expect(find.text('Aucune invitation en attente'), findsOneWidget);
    expect(
      find.text('Les invitations reçues par e-mail apparaissent ici.'),
      findsOneWidget,
    );
    final before = backend.reads;
    await tester.tap(find.text('Actualiser'));
    await tester.pumpAndSettle();
    expect(backend.reads, before + 1);
  });

  testWidgets('échec de chargement : message et Réessayer', (tester) async {
    final backend = InvitationsBackend(
      const [],
    )..failures['list'] = problem(500, 'server_error', 'Service indisponible.');
    await _open(tester, backend);

    expect(find.text('Service indisponible.'), findsOneWidget);
    backend.failures.clear();
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune invitation en attente'), findsOneWidget);
  });

  testWidgets('accepte une invitation d’équipe sans consentement', (
    tester,
  ) async {
    final backend = _all();
    await _open(tester, backend);

    await tester.tap(find.text('Accepter').first);
    await tester.pumpAndSettle();

    expect(backend.writes.single.path, '/me/invitations/$teamId/acceptance');
    expect(backend.writes.single.body, <String, Object?>{});
    expect(
      find.text(
        'Invitation acceptée ! Sélectionnez l’agence dans vos espaces de travail.',
      ),
      findsOneWidget,
    );
    expect(find.text('Agence Mandat Sud'), findsNothing);
    expect(find.text('Bois Fleuri'), findsOneWidget);
  });

  testWidgets('accepte une invitation locataire avec consentement', (
    tester,
  ) async {
    final backend = InvitationsBackend([tenantInvitation(expired: false)]);
    await _open(tester, backend);

    await tester.tap(find.text('Accepter'));
    await tester.pumpAndSettle();

    expect(backend.writes.single.body, {'consent': true});
    expect(
      find.text('Invitation acceptée ! Votre espace locataire est prêt.'),
      findsOneWidget,
    );
    expect(find.text('Aucune invitation en attente'), findsOneWidget);
  });

  testWidgets(
    'invitation propriétaire : code d’appariement exigé, erreur affichée',
    (tester) async {
      final backend = InvitationsBackend([ownerInvitation()])
        ..failures['acceptance'] = problem(
          422,
          'owner_invitation_code_invalid',
          'Code incorrect. Il reste 4 essais.',
        );
      await _open(tester, backend);

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();
      expect(find.text('Code d’appariement'), findsOneWidget);
      expect(backend.writes, isEmpty);

      await tester.tap(find.text('Accepter').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Saisissez les 6 chiffres du code reçu.'),
        findsOneWidget,
      );
      expect(backend.writes, isEmpty);

      await tester.enterText(find.byType(TextField), '000000');
      await tester.tap(find.text('Accepter').last);
      await tester.pumpAndSettle();
      expect(find.text('Code incorrect. Il reste 4 essais.'), findsOneWidget);
      expect(find.text('Code d’appariement'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.text('Accepter').last);
      await tester.pumpAndSettle();

      expect(backend.writes.last.path, '/me/invitations/$ownerId/acceptance');
      expect(backend.writes.last.body, {'consent': true, 'code': '123456'});
      expect(find.text('Code d’appariement'), findsNothing);
      expect(
        find.text('Invitation acceptée ! Votre espace propriétaire est prêt.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('refuse une invitation puis masque une invitation expirée', (
    tester,
  ) async {
    final backend = _all();
    await _open(tester, backend);

    await tester.tap(find.text('Refuser').first);
    await tester.pumpAndSettle();
    expect(backend.writes, isEmpty);
    await tester.tap(find.text('Oui, refuser'));
    await tester.pumpAndSettle();
    expect(backend.writes.single.path, '/me/invitations/$teamId/refusal');
    expect(find.text('Invitation refusée.'), findsOneWidget);
    expect(find.text('Agence Mandat Sud'), findsNothing);

    await tester.tap(find.text('Masquer'));
    await tester.pumpAndSettle();
    expect(backend.writes.last.path, '/me/invitations/$tenantId/dismissal');
    expect(find.text('Invitation masquée.'), findsOneWidget);
    expect(find.text('UNS Immobilier'), findsNothing);
  });

  testWidgets(
    'invitation déjà traitée : message du serveur et liste rechargée',
    (tester) async {
      final backend = InvitationsBackend([teamInvitation()])
        ..failures['acceptance'] = problem(
          404,
          'received_invitation_not_found',
          'Cette invitation n’existe plus.',
        );
      await _open(tester, backend);
      final before = backend.reads;

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();

      expect(find.text('Cette invitation n’existe plus.'), findsOneWidget);
      expect(backend.reads, before + 1);
    },
  );

  testWidgets(
    'double authentification exigée par l’organisation : refus expliqué',
    (tester) async {
      final backend =
          InvitationsBackend([teamInvitation(requiresTwoFactor: true)])
            ..failures['acceptance'] = problem(
              403,
              'two_factor_required',
              'Cette organisation exige la double authentification.',
            );
      await _open(tester, backend);

      await tester.tap(find.text('Accepter'));
      await tester.pumpAndSettle();

      expect(
        find.text('Cette organisation exige la double authentification.'),
        findsOneWidget,
      );
      expect(find.text('Agence Mandat Sud'), findsOneWidget);
    },
  );

  testWidgets('invité non connecté : invitation à se connecter', (
    tester,
  ) async {
    final backend = _all();
    await _open(tester, backend, signedIn: false);

    expect(
      find.text('Connectez-vous pour voir vos invitations.'),
      findsOneWidget,
    );
    expect(backend.reads, 0);
  });

  for (final width in [375.0, 320.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'sans débordement à ${width.toInt()} px, texte ×${scale.toInt()}',
        (tester) async {
          await _open(
            tester,
            _all(requiresTwoFactor: true),
            size: Size(width, 2600),
            textScale: scale,
          );

          expect(find.text('Agence Mandat Sud'), findsOneWidget);
          expect(find.text('Masquer'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  test(
    'le modèle lit la réponse réelle et le chargement passe par Loading',
    () async {
      final api = FakeApiClient(
        (call) => invitationList([teamInvitation(), tenantInvitation()]),
      );
      final viewModel = InvitationsViewModel(InvitationsService(api));

      final pending = viewModel.load();
      expect(viewModel.state.isLoading, isTrue);
      await pending;

      final list = viewModel.state.dataOrNull!;
      expect(list.invitations.map((item) => item.kind), [
        InvitationKind.team,
        InvitationKind.tenant,
      ]);
      expect(list.invitations.first.roleLabel, 'Gestionnaire');
      expect(list.invitations.last.expired, isTrue);
      expect(list.twoFactorEnabled, isFalse);
      expect(list.needsTwoFactor, isFalse);
    },
  );
}
