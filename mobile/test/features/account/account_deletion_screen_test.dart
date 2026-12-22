import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'security_backend.dart';

Future<void> _tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pump();
  await tester.tap(find.text(label));
  await settle(tester);
}

Future<void> _fill(
  WidgetTester tester, {
  String? password = goodPassword,
  String word = 'SUPPRIMER',
  bool understood = true,
}) async {
  var next = 0;
  if (password != null) await typeInto(tester, fieldAt(next++), password);
  await typeInto(tester, fieldAt(next), word);
  if (understood) {
    await tester.ensureVisible(
      find.text('Je comprends que mon compte ne pourra pas être récupéré.'),
    );
    await tester.pump();
    await tester.tap(
      find.text('Je comprends que mon compte ne pourra pas être récupéré.'),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets('présente les conséquences et les champs de confirmation', (
    tester,
  ) async {
    await openAccount(tester, RouteName.accountDeletion, SecurityBackend());
    for (final text in [
      'Cette action est irréversible',
      'Votre compte est fermé et vos appareils connectés sont déconnectés.',
      'Votre adresse e-mail est libérée : vous pourrez vous réinscrire plus tard.',
      'Les quittances et factures déjà émises restent conservées par les agences pendant la durée légale.',
      'Si vous gérez une agence, transférez-en la propriété avant de continuer.',
      'Exporter mes données avant de partir',
      'Supprimer définitivement',
      'Annuler',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    final password = tester.widget<TextField>(fieldAt(0));
    expect(password.obscureText, isTrue);
    expect(password.enableSuggestions, isFalse);
    expect(password.autocorrect, isFalse);
    final word = tester.widget<TextField>(fieldAt(1));
    expect(word.textCapitalization, TextCapitalization.characters);
    expect(word.autocorrect, isFalse);
  });

  testWidgets('chaque confirmation manquante est signalée sans rien envoyer', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountDeletion, backend);
    await _tapText(tester, 'Supprimer définitivement');
    expect(
      find.text('Saisissez votre mot de passe pour confirmer.'),
      findsOneWidget,
    );
    expect(find.text('Tapez le mot SUPPRIMER en majuscules.'), findsOneWidget);
    expect(find.text('Cochez la case pour continuer.'), findsOneWidget);

    await _fill(tester, word: 'supprimer', understood: false);
    await _tapText(tester, 'Supprimer définitivement');
    expect(find.text('Tapez le mot SUPPRIMER en majuscules.'), findsOneWidget);
    expect(find.text('Cochez la case pour continuer.'), findsOneWidget);
    await tester.tap(
      find.text('Je comprends que mon compte ne pourra pas être récupéré.'),
    );
    await _tapText(tester, 'Supprimer définitivement');
    expect(find.text('Tapez le mot SUPPRIMER en majuscules.'), findsOneWidget);
    expect(find.text('Cochez la case pour continuer.'), findsNothing);
    expect(backend.calls('DELETE', '/me'), isEmpty);
    expect(backend.proofAttempts, 0);
  });

  testWidgets('chemin nominal : preuve, suppression, écran final', (
    tester,
  ) async {
    final backend = SecurityBackend();
    final harness = await openAccount(
      tester,
      RouteName.accountDeletion,
      backend,
    );
    await _fill(tester);
    await _tapText(tester, 'Supprimer définitivement');
    expect(backend.calls('POST', '/auth/reauthentication').single.body, {
      'password': goodPassword,
    });
    final delete = backend.calls('DELETE', '/me').single;
    expect(delete.body, isNull);
    expect(backend.deleted, isTrue);
    expect(find.text('Compte supprimé'), findsOneWidget);
    expect(
      find.text(
        'Vos accès ont été révoqués. Merci d’avoir utilisé eGuardImmo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Votre compte a été supprimé'), findsOneWidget);
    expect(harness.tokens.token, isNull);
    await tester.tap(find.text('Retour à l’accueil'));
    await settle(tester);
    expect(harness.router.current.name, RouteName.explore);
  });

  testWidgets('un mot de passe faux ne supprime rien', (tester) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountDeletion, backend);
    await _fill(tester, password: 'mauvais');
    await _tapText(tester, 'Supprimer définitivement');
    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    expect(backend.calls('DELETE', '/me'), isEmpty);
    expect(backend.deleted, isFalse);
    expect(find.text('Compte supprimé'), findsNothing);
  });

  testWidgets('avec la 2FA, pas de mot de passe : un code est exigé', (
    tester,
  ) async {
    final backend = SecurityBackend(twoFactor: true);
    await openAccount(tester, RouteName.accountDeletion, backend);
    expect(find.text('Mot de passe'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    await _fill(tester, password: null);
    await _tapText(tester, 'Supprimer définitivement');
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    expect(backend.deleted, isFalse);
    await typeInto(tester, fieldAt(1), goodCode);
    await tester.tap(find.text('Confirmer'));
    await settle(tester);
    expect(backend.calls('POST', '/auth/reauthentication').single.body, {
      'code': goodCode,
    });
    expect(backend.calls('DELETE', '/me'), hasLength(1));
    expect(backend.deleted, isTrue);
    expect(find.text('Compte supprimé'), findsOneWidget);
  });

  testWidgets('une preuve récente ne dispense pas du code (2FA)', (
    tester,
  ) async {
    final backend = SecurityBackend(twoFactor: true, proven: true);
    await openAccount(tester, RouteName.accountDeletion, backend);
    await _fill(tester, password: null);
    await _tapText(tester, 'Supprimer définitivement');
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    expect(backend.calls('DELETE', '/me'), isEmpty);
    await typeInto(tester, fieldAt(1), '000000');
    await tester.tap(find.text('Confirmer'));
    await settle(tester);
    expect(find.text('Code incorrect ou déjà utilisé.'), findsOneWidget);
    expect(backend.calls('DELETE', '/me'), isEmpty);
    expect(backend.deleted, isFalse);
    await typeInto(tester, fieldAt(1), goodCode);
    await tester.tap(find.text('Confirmer'));
    await settle(tester);
    final log = [for (final call in backend.log) '${call.method} ${call.path}'];
    expect(log.where((entry) => entry == 'DELETE /me'), hasLength(1));
    expect(
      log.lastIndexOf('POST /auth/reauthentication'),
      lessThan(log.indexOf('DELETE /me')),
    );
    expect(backend.deleted, isTrue);
  });

  testWidgets('une preuve récente ne dispense pas du mot de passe', (
    tester,
  ) async {
    final backend = SecurityBackend(proven: true);
    await openAccount(tester, RouteName.accountDeletion, backend);
    await _fill(tester, password: 'mauvais');
    await _tapText(tester, 'Supprimer définitivement');
    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    expect(backend.calls('DELETE', '/me'), isEmpty);
    expect(backend.deleted, isFalse);
  });

  testWidgets('le champ du code de secours coupe correction et suggestions', (
    tester,
  ) async {
    await openAccount(
      tester,
      RouteName.accountDeletion,
      SecurityBackend(twoFactor: true),
    );
    await _fill(tester, password: null);
    await _tapText(tester, 'Supprimer définitivement');
    await tester.tap(find.text('Code de secours'));
    await tester.pump();
    final field = tester.widget<TextField>(fieldAt(1));
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
  });

  testWidgets('renoncer à la preuve laisse le compte intact', (tester) async {
    final backend = SecurityBackend(twoFactor: true);
    await openAccount(tester, RouteName.accountDeletion, backend);
    await _fill(tester, password: null);
    await _tapText(tester, 'Supprimer définitivement');
    await tester.tap(find.text('Annuler').last);
    await settle(tester);
    expect(backend.deleted, isFalse);
    expect(find.text('Supprimer définitivement'), findsOneWidget);
  });

  testWidgets('l’export avant de partir ouvre la confidentialité', (
    tester,
  ) async {
    final harness = await openAccount(
      tester,
      RouteName.accountDeletion,
      SecurityBackend(),
    );
    await _tapText(tester, 'Exporter mes données avant de partir');
    expect(harness.router.current.name, RouteName.accountPrivacy);
  });

  testWidgets('aucun débordement à 320 px, texte à 200 %, y compris à la fin', (
    tester,
  ) async {
    await openAccount(
      tester,
      RouteName.accountDeletion,
      SecurityBackend(),
      size: const Size(320, 640),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    await _fill(tester);
    await _tapText(tester, 'Supprimer définitivement');
    expect(find.text('Compte supprimé'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
