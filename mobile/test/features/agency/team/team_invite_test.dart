import 'package:eguardimmo/features/agency/team/screens/invite_screen.dart';
import 'package:eguardimmo/features/agency/team/screens/member_new_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'team_harness.dart';

const _body = {
  'email': 'aminata.sow@example.com',
  'first_name': 'Aminata',
  'last_name': 'Sow',
  'role': 'accountant',
  'scope': {'type': 'all'},
  'message': 'Voici votre accès',
};

Finder _input(int index) => find.byType(TextField).at(index);

Future<FakeApiClient> _inviteScreen(
  WidgetTester tester, {
  TeamBackend? backend,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) => pumpTeam(
  tester,
  backend ?? TeamBackend(),
  screen: const InviteScreen(),
  size: size,
  textScale: textScale,
);

Future<void> _fillInvite(WidgetTester tester) async {
  await tester.enterText(_input(0), '  Aminata.Sow@Example.com ');
  await tester.enterText(_input(1), 'Aminata');
  await tester.enterText(_input(2), 'Sow');
  await tapText(tester, 'Sélectionner un rôle');
  await tapText(tester, 'Comptable');
  await tester.enterText(_input(3), 'Voici votre accès');
}

Future<void> _send(WidgetTester tester) =>
    tapText(tester, 'Envoyer l’invitation');

void main() {
  group('AgInviter (169)', () {
    testWidgets('montre les champs, la note de places et les champs requis', (
      tester,
    ) async {
      await _inviteScreen(tester);
      expect(find.text('Inviter'), findsOneWidget);
      expect(find.text('Adresse e-mail\u00a0*'), findsOneWidget);
      expect(find.text('collaborateur@exemple.fr'), findsOneWidget);
      expect(find.text('Ex : Thomas'), findsOneWidget);
      expect(find.text('Ex : Girard'), findsOneWidget);
      expect(find.text('Sélectionner un rôle'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('champs requis'), findsOneWidget);
      expect(
        find.textContaining('Périmètre : tous les biens.'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Votre formule : 4 places sur 5 utilisées, 1 disponible.',
        ),
        findsOneWidget,
      );
      expect(find.text('0 / 500'), findsOneWidget);
    });

    testWidgets('envoie le corps exact, prévient puis vide le formulaire', (
      tester,
    ) async {
      final api = await _inviteScreen(tester);
      await _fillInvite(tester);
      expect(find.text('champs requis'), findsNothing);
      await _send(tester);
      final post = callsOf(api, 'POST').single;
      expect(post.path, membersPath);
      expect(post.body, _body);
      expect(find.text('Invitation envoyée'), findsOneWidget);
      expect(tester.widget<TextField>(_input(0)).controller?.text, isEmpty);
      expect(find.text('Sélectionner un rôle'), findsOneWidget);
    });

    testWidgets('sans message, le champ est omis du corps', (tester) async {
      final api = await _inviteScreen(tester);
      await tester.enterText(_input(0), 'sow@example.com');
      await tester.enterText(_input(1), 'Aminata');
      await tester.enterText(_input(2), 'Sow');
      await tapText(tester, 'Sélectionner un rôle');
      await tapText(tester, 'Gestionnaire');
      await _send(tester);
      final body = callsOf(api, 'POST').single.body! as Map<String, Object?>;
      expect(body['role'], 'manager');
      expect(body['message'], isNull);
    });

    testWidgets('le titulaire n’est pas proposé comme rôle', (tester) async {
      await _inviteScreen(tester);
      await tapText(tester, 'Sélectionner un rôle');
      expect(find.text('Titulaire'), findsNothing);
      expect(find.text('Administrateur'), findsOneWidget);
      expect(find.text('Gestionnaire'), findsOneWidget);
      expect(find.text('Comptable'), findsOneWidget);
    });

    testWidgets('une saisie invalide est refusée sans appel serveur', (
      tester,
    ) async {
      final api = await _inviteScreen(tester);
      await tester.enterText(_input(0), 'pas-un-email');
      await _send(tester);
      expect(find.text('Email invalide'), findsOneWidget);
      expect(find.text('Le prénom est obligatoire.'), findsOneWidget);
      expect(find.text('Le nom est obligatoire.'), findsOneWidget);
      expect(find.text('Veuillez sélectionner un rôle'), findsOneWidget);
      expect(callsOf(api, 'POST'), isEmpty);
    });

    testWidgets('un e-mail vide dit « Champ requis »', (tester) async {
      await _inviteScreen(tester);
      await _send(tester);
      expect(find.text('Champ requis'), findsOneWidget);
    });

    testWidgets('une adresse déjà membre est refusée avant l’envoi', (
      tester,
    ) async {
      final api = await _inviteScreen(tester);
      await tester.enterText(_input(0), 'MOUSSA.TRAORE@agence.bj');
      await tester.enterText(_input(1), 'Moussa');
      await tester.enterText(_input(2), 'Traoré');
      await tapText(tester, 'Sélectionner un rôle');
      await tapText(tester, 'Comptable');
      await _send(tester);
      expect(
        find.text('Cette adresse e-mail est déjà membre ou invitée.'),
        findsOneWidget,
      );
      expect(callsOf(api, 'POST'), isEmpty);
    });

    testWidgets('le quota de places ouvre « Passez au plan supérieur »', (
      tester,
    ) async {
      final backend = TeamBackend(
        overrides: {
          'POST $membersPath': apiProblem(
            'team/problem_plan_quota_reached',
            status: 409,
          ),
        },
      );
      await _inviteScreen(tester, backend: backend);
      await _fillInvite(tester);
      await _send(tester);
      expect(find.text('Passez au plan supérieur'), findsOneWidget);
      expect(
        find.textContaining('Limite de votre plan atteinte.'),
        findsOneWidget,
      );
      expect(find.textContaining('jusqu’à 5 utilisateurs'), findsOneWidget);
      expect(find.text('Invitation envoyée'), findsNothing);
      await tapText(tester, 'Plus tard');
      expect(find.text('Passez au plan supérieur'), findsNothing);
      expect(
        tester.widget<TextField>(_input(0)).controller?.text,
        '  Aminata.Sow@Example.com ',
      );
    });

    testWidgets('Voir les formules ouvre l’abonnement', (tester) async {
      final backend = TeamBackend(
        overrides: {
          'POST $membersPath': apiProblem(
            'team/problem_plan_quota_reached',
            status: 409,
          ),
        },
      );
      await _inviteScreen(tester, backend: backend);
      await _fillInvite(tester);
      await _send(tester);
      await tapText(tester, 'Voir les formules');
      expect(find.text('Passez au plan supérieur'), findsNothing);
    });

    testWidgets(
      'une adresse déjà membre côté serveur se corrige sous le champ',
      (tester) async {
        final backend = TeamBackend(
          overrides: {
            'POST $membersPath': apiProblem(
              'team/problem_already_member',
              status: 409,
            ),
          },
        );
        await _inviteScreen(tester, backend: backend);
        await _fillInvite(tester);
        await _send(tester);
        expect(
          find.text('Cette adresse e-mail est déjà membre ou invitée.'),
          findsOneWidget,
        );
        expect(find.text('Invitation envoyée'), findsNothing);
      },
    );

    testWidgets('une erreur de validation du serveur s’affiche sous le champ', (
      tester,
    ) async {
      final backend = TeamBackend(
        overrides: {
          'POST $membersPath': apiProblem(
            'team/problem_validation_email',
            status: 422,
          ),
        },
      );
      await _inviteScreen(tester, backend: backend);
      await _fillInvite(tester);
      await _send(tester);
      expect(
        find.text('Le champ email doit être une adresse e-mail valide.'),
        findsOneWidget,
      );
    });

    testWidgets('Coller remplit nom et e-mail, puis Annuler restaure', (
      tester,
    ) async {
      await _inviteScreen(tester);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData'
            ? <String, Object?>{'text': 'Aminata Sow <aminata.sow@example.com>'}
            : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tapText(tester, 'Coller');
      expect(find.text('Nom et e-mail trouvés.'), findsOneWidget);
      expect(
        tester.widget<TextField>(_input(0)).controller?.text,
        'aminata.sow@example.com',
      );
      expect(tester.widget<TextField>(_input(1)).controller?.text, 'Aminata');
      expect(tester.widget<TextField>(_input(2)).controller?.text, 'Sow');
      await tapText(tester, 'Annuler');
      expect(tester.widget<TextField>(_input(0)).controller?.text, isEmpty);
    });

    testWidgets('Coller sans adresse prévient sans rien remplir', (
      tester,
    ) async {
      await _inviteScreen(tester);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData'
            ? <String, Object?>{'text': 'bonjour'}
            : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tapText(tester, 'Coller');
      expect(
        find.text('Aucune adresse e-mail dans le presse-papiers.'),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(_input(0)).controller?.text, isEmpty);
    });

    testWidgets('Copier un accès reprend le rôle d’un collaborateur', (
      tester,
    ) async {
      await _inviteScreen(tester);
      await tapText(tester, 'Copier un accès');
      expect(find.text('Copier les accès de'), findsOneWidget);
      expect(find.text('Awa Diallo'), findsNothing);
      await tapText(tester, 'Moussa Traoré');
      expect(find.text('Mêmes accès que Moussa Traoré.'), findsOneWidget);
      expect(find.text('Administrateur'), findsOneWidget);
    });

    testWidgets('tient à 320 px et à 200 % de texte', (tester) async {
      await _inviteScreen(tester, size: const Size(320, 1800), textScale: 2);
      await _send(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('AgCollaborateurNouveau (167)', () {
    Future<FakeApiClient> pumpNew(
      WidgetTester tester, {
      TeamBackend? backend,
      Size size = const Size(390, 1800),
      double textScale = 1,
    }) => pumpTeam(
      tester,
      backend ?? TeamBackend(),
      screen: const MemberNewScreen(),
      size: size,
      textScale: textScale,
    );

    Future<void> fillIdentity(WidgetTester tester) async {
      await tester.enterText(_input(0), 'Aminata');
      await tester.enterText(_input(1), 'Sow');
      await tester.enterText(_input(2), 'Aminata.Sow@Example.com');
      await tapText(tester, 'Sélectionner un rôle');
      await tapText(tester, 'Comptable');
    }

    testWidgets('l’étape 1 refuse un formulaire incomplet', (tester) async {
      await pumpNew(tester);
      expect(find.text('Étape 1 / 2'), findsOneWidget);
      expect(find.text('Identité et rôle'), findsOneWidget);
      expect(find.text('email@exemple.fr'), findsOneWidget);
      await tapText(tester, 'Continuer');
      expect(find.text('Étape 1 / 2'), findsOneWidget);
      expect(find.text('Champ requis'), findsOneWidget);
      expect(find.text('Le prénom est obligatoire.'), findsOneWidget);
      expect(find.text('Veuillez sélectionner un rôle'), findsOneWidget);
    });

    testWidgets('les deux étapes mènent à l’invitation exacte', (tester) async {
      final api = await pumpNew(tester);
      await fillIdentity(tester);
      await tapText(tester, 'Continuer');
      expect(find.text('Étape 2 / 2'), findsOneWidget);
      expect(find.text('Accès et invitation'), findsOneWidget);
      expect(find.text('Aminata Sow'), findsOneWidget);
      expect(find.text('Droits du rôle'), findsOneWidget);
      expect(find.text('41 accès sur 66'), findsOneWidget);
      expect(find.text('Tous les biens'), findsOneWidget);
      await tester.enterText(_input(0), 'Voici votre accès');
      await _send(tester);
      final post = callsOf(api, 'POST').single;
      expect(post.path, membersPath);
      expect(post.body, _body);
      expect(find.text('Invitation envoyée'), findsOneWidget);
    });

    testWidgets('Retour revient à l’étape 1 en gardant la saisie', (
      tester,
    ) async {
      await pumpNew(tester);
      await fillIdentity(tester);
      await tapText(tester, 'Continuer');
      await tapText(tester, 'Retour');
      expect(find.text('Étape 1 / 2'), findsOneWidget);
      expect(tester.widget<TextField>(_input(0)).controller?.text, 'Aminata');
    });

    testWidgets('Personnaliser les accès ouvre la feuille d’édition', (
      tester,
    ) async {
      await pumpNew(tester);
      await fillIdentity(tester);
      await tapText(tester, 'Continuer');
      await tapText(tester, 'Personnaliser les accès');
      expect(find.text('Rôle : Comptable'), findsOneWidget);
      expect(find.text('Confirmer (41 accès)'), findsOneWidget);
    });

    testWidgets('le quota refuse l’envoi et propose le plan supérieur', (
      tester,
    ) async {
      final backend = TeamBackend(
        overrides: {
          'POST $membersPath': apiProblem(
            'team/problem_plan_quota_reached',
            status: 409,
          ),
        },
      );
      await pumpNew(tester, backend: backend);
      await fillIdentity(tester);
      await tapText(tester, 'Continuer');
      await _send(tester);
      expect(find.text('Passez au plan supérieur'), findsOneWidget);
      expect(find.text('Invitation envoyée'), findsNothing);
    });

    testWidgets('une adresse déjà membre ramène à l’étape 1', (tester) async {
      final backend = TeamBackend(
        overrides: {
          'POST $membersPath': apiProblem(
            'team/problem_already_member',
            status: 409,
          ),
        },
      );
      await pumpNew(tester, backend: backend);
      await fillIdentity(tester);
      await tapText(tester, 'Continuer');
      await _send(tester);
      expect(find.text('Étape 1 / 2'), findsOneWidget);
      expect(
        find.text('Cette adresse e-mail est déjà membre ou invitée.'),
        findsOneWidget,
      );
    });

    testWidgets('tient à 320 px et à 200 % de texte', (tester) async {
      await pumpNew(tester, size: const Size(320, 1800), textScale: 2);
      await tapText(tester, 'Continuer');
      expect(tester.takeException(), isNull);
    });
  });
}
