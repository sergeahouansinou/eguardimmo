import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import 'security_backend.dart';

Future<void> _fill(
  WidgetTester tester, {
  String current = goodPassword,
  String next = 'nouveau-secret',
  String? confirmation,
}) async {
  await typeInto(tester, fieldAt(0), current);
  await typeInto(tester, fieldAt(1), next);
  await typeInto(tester, fieldAt(2), confirmation ?? next);
}

Future<void> _submit(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Mettre à jour le mot de passe'));
  await tester.pump();
  await tester.tap(find.text('Mettre à jour le mot de passe'));
  await settle(tester);
}

void main() {
  testWidgets('présente le formulaire, la note et le lien d’oubli', (
    tester,
  ) async {
    await openAccount(tester, RouteName.accountPassword, SecurityBackend());
    expect(find.text('Changer mon mot de passe'), findsOneWidget);
    expect(
      find.text(
        'Choisissez un mot de passe unique, que vous n’utilisez nulle part ailleurs.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Mot de passe actuel'), findsOneWidget);
    expect(find.textContaining('Nouveau mot de passe'), findsOneWidget);
    expect(
      find.textContaining('Confirmer le nouveau mot de passe'),
      findsOneWidget,
    );
    expect(find.text('Mot de passe oublié ?'), findsOneWidget);
    expect(
      find.textContaining('vos autres appareils sont déconnectés'),
      findsOneWidget,
    );
  });

  testWidgets('les champs sont masqués, sans suggestion ni correction', (
    tester,
  ) async {
    await openAccount(tester, RouteName.accountPassword, SecurityBackend());
    for (var i = 0; i < 3; i++) {
      final field = tester.widget<TextField>(fieldAt(i));
      expect(field.obscureText, isTrue);
      expect(field.enableSuggestions, isFalse);
      expect(field.autocorrect, isFalse);
    }
    expect(
      tester.widget<TextField>(fieldAt(0)).autofillHints,
      contains(AutofillHints.password),
    );
    expect(
      tester.widget<TextField>(fieldAt(1)).autofillHints,
      contains(AutofillHints.newPassword),
    );
  });

  testWidgets('un seul œil affiche ou masque les trois champs', (tester) async {
    await openAccount(tester, RouteName.accountPassword, SecurityBackend());
    await tester.tap(find.byTooltip('Afficher le mot de passe'));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      expect(tester.widget<TextField>(fieldAt(i)).obscureText, isFalse);
    }
    expect(find.byTooltip('Masquer le mot de passe'), findsOneWidget);
  });

  testWidgets('les validations locales n’envoient rien', (tester) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountPassword, backend);
    await _submit(tester);
    expect(find.text('Saisissez votre mot de passe actuel.'), findsOneWidget);
    expect(find.text('Saisissez au moins 6 caractères.'), findsOneWidget);

    await _fill(tester, next: 'court');
    await _submit(tester);
    expect(find.text('Saisissez au moins 6 caractères.'), findsOneWidget);

    await _fill(tester, next: 'nouveau-secret', confirmation: 'autre-chose');
    await _submit(tester);
    expect(
      find.text('Les deux mots de passe ne correspondent pas.'),
      findsOneWidget,
    );

    await _fill(tester, next: goodPassword);
    await _submit(tester);
    expect(
      find.text('Le nouveau mot de passe doit être différent de l’actuel.'),
      findsOneWidget,
    );
    expect(backend.calls('PUT', '/me/password'), isEmpty);
    expect(backend.proofAttempts, 0);
  });

  testWidgets('chemin nominal : preuve par mot de passe puis mise à jour', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountPassword, backend);
    await _fill(tester);
    await _submit(tester);
    final proof = backend.calls('POST', '/auth/reauthentication').single;
    expect(proof.body, {'password': goodPassword});
    final put = backend.calls('PUT', '/me/password').single;
    expect(put.body, {
      'current_password': goodPassword,
      'password': 'nouveau-secret',
      'password_confirmation': 'nouveau-secret',
    });
    expect(
      find.text(
        'Mot de passe mis à jour. Les autres appareils sont déconnectés.',
      ),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(fieldAt(0)).controller!.text, isEmpty);
    expect(tester.widget<TextField>(fieldAt(1)).controller!.text, isEmpty);
  });

  testWidgets('un mot de passe actuel faux est refusé sans rien écrire', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountPassword, backend);
    await _fill(tester, current: 'mauvais-mot-de-passe');
    await _submit(tester);
    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    expect(backend.calls('PUT', '/me/password'), isEmpty);
  });

  testWidgets('avec la 2FA, un code est demandé puis l’écriture rejouée', (
    tester,
  ) async {
    final backend = SecurityBackend(twoFactor: true);
    await openAccount(tester, RouteName.accountPassword, backend);
    await _fill(tester);
    await _submit(tester);
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    expect(backend.calls('POST', '/auth/reauthentication'), isEmpty);
    await typeInto(tester, fieldAt(3), goodCode);
    await tester.tap(find.text('Confirmer'));
    await settle(tester);
    expect(backend.calls('POST', '/auth/reauthentication').single.body, {
      'code': goodCode,
    });
    expect(backend.calls('PUT', '/me/password'), hasLength(2));
    expect(find.textContaining('Mot de passe mis à jour'), findsOneWidget);
  });

  testWidgets('un code de preuve faux laisse la feuille ouverte', (
    tester,
  ) async {
    final backend = SecurityBackend(twoFactor: true);
    await openAccount(tester, RouteName.accountPassword, backend);
    await _fill(tester);
    await _submit(tester);
    await typeInto(tester, fieldAt(3), '000000');
    await tester.tap(find.text('Confirmer'));
    await settle(tester);
    expect(find.text('Code incorrect ou déjà utilisé.'), findsOneWidget);
    expect(backend.calls('PUT', '/me/password'), hasLength(1));
  });

  testWidgets('le lien d’oubli ouvre la réinitialisation', (tester) async {
    final harness = await openAccount(
      tester,
      RouteName.accountPassword,
      SecurityBackend(),
    );
    await tester.ensureVisible(find.text('Mot de passe oublié ?'));
    await tester.pump();
    await tester.tap(find.text('Mot de passe oublié ?'));
    await settle(tester);
    expect(harness.router.current.name, RouteName.forgotPassword);
  });

  testWidgets('chargement en erreur : réessayer', (tester) async {
    var failing = true;
    final backend = SecurityBackend();
    await pumpAccountWith(tester, RouteName.accountPassword, (call) {
      if (call.path == '/me/security' && failing) {
        return problem(403, 'forbidden', 'Accès refusé.');
      }
      return backend.handle(call);
    });
    await settle(tester);
    expect(find.text('Réessayer'), findsOneWidget);
    failing = false;
    await tester.tap(find.text('Réessayer'));
    await settle(tester);
    expect(find.textContaining('Mot de passe actuel'), findsOneWidget);
  });

  testWidgets('aucun débordement à 320 px, texte à 200 %', (tester) async {
    await openAccount(
      tester,
      RouteName.accountPassword,
      SecurityBackend(),
      size: const Size(320, 640),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
