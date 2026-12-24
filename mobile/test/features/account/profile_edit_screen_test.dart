import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';

const _proof = {
  'data': {
    'method': 'password',
    'confirmed_at': '2026-11-15T12:00:00+00:00',
    'expires_at': '2026-11-15T12:10:00+00:00',
  },
};

const _codeSent = {
  'data': {'status': 'code_sent', 'expires_in_minutes': 15},
};

Map<String, Object?> _meWith({
  String? phone,
  String? email,
  String? name,
  String? avatar,
}) {
  final me = apiObject('account/me_with_history');
  final data = {...(me['data']! as Map<String, Object?>)};
  if (name != null) data['name'] = name;
  if (phone != null) data['phone'] = phone;
  if (email != null) data['email'] = email;
  if (avatar != null) data['avatar_url'] = avatar;
  return {'data': data};
}

class _Backend({final bool wrongPassword = false}) {
  Map<String, Object?> me = _meWith();

  Object? handle(RecordedCall call) {
    switch ((call.method, call.path)) {
      case ('GET', '/me'):
        return me;
      case ('POST', '/auth/reauthentication'):
        return wrongPassword
            ? problem(
                422,
                'reauthentication_invalid',
                'Information incorrecte ou déjà utilisée.',
              )
            : _proof;
      case ('PATCH', '/me'):
        final body = call.body! as Map<String, Object?>;
        return me = _meWith(name: body['name']! as String);
      case ('PUT', '/me/phone'):
        final body = call.body! as Map<String, Object?>;
        return me = _meWith(phone: body['phone'] as String?);
      case ('POST', '/me/email-change'):
        return _codeSent;
      case ('DELETE', '/me/email-change'):
        return null;
      case ('POST', '/me/email-change/confirmation'):
        final body = call.body! as Map<String, Object?>;
        return body['code'] == '123456'
            ? me = _meWith(email: 'nouveau@exemple.fr')
            : problem(
                422,
                'email_change_code_invalid',
                'Code incorrect ou expiré.',
              );
      case ('POST', '/me/avatar'):
        return me = _meWith(avatar: '/api/v1/me/avatar?v=file2');
      case ('DELETE', '/me/avatar'):
        return me = _meWith();
      case ('DOWNLOAD', _):
        return tinyPng;
    }
    return null;
  }
}

Future<Harness> _open(
  WidgetTester tester,
  _Backend backend, {
  Size size = const Size(390, 844),
  double textScale = 1,
  FakePhotoPicker? picker,
}) => pumpApp(
  tester,
  handler: backend.handle,
  location: RouteName.accountProfileEdit,
  size: size,
  textScale: textScale,
  photoPicker: picker,
);

Finder _field(int index) => find.byType(TextField).at(index);

Future<void> _type(WidgetTester tester, int index, String text) async {
  await tester.ensureVisible(_field(index));
  await tester.pump();
  await tester.tap(_field(index));
  await tester.pump();
  await tester.enterText(_field(index), text);
  await tester.pump();
}

String _text(WidgetTester tester, int index) =>
    tester.widget<TextField>(_field(index)).controller!.text;

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.text('Enregistrer'));
  await tester.pumpAndSettle();
}

Future<void> _provePassword(WidgetTester tester, String password) async {
  await tester.enterText(find.byType(TextField).last, password);
  await tester.tap(find.text('Confirmer'));
  await tester.pumpAndSettle();
}

List<RecordedCall> _writes(Harness app) => app.api.calls
    .where((c) => c.method != 'GET' && c.method != 'DOWNLOAD')
    .toList();

void main() {
  testWidgets('le formulaire reprend le compte et explique la preuve', (
    tester,
  ) async {
    await _open(tester, _Backend());

    expect(find.text('Éditer mon profil'), findsOneWidget);
    expect(find.text('KA'), findsOneWidget);
    expect(
      find.text(
        'Votre identité apparaît dans les messages, les baux et les quittances.',
      ),
      findsOneWidget,
    );
    expect(_text(tester, 0), 'Koffi Adjovi');
    expect(_text(tester, 1), '+33612345678');
    expect(_text(tester, 2), 'koffi.adjovi@exemple.fr');
    expect(
      find.text(
        'Changer d’e-mail ou de téléphone demande votre mot de passe. Le nouvel e-mail doit être confirmé par code.',
      ),
      findsOneWidget,
    );
    expect(find.text('Enregistrer'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
    expect(find.text('Changement d’adresse à confirmer'), findsNothing);
  });

  testWidgets('aucune erreur avant le premier essai, puis chaque champ', (
    tester,
  ) async {
    final app = await _open(tester, _Backend());

    await _type(tester, 0, 'A');
    await _type(tester, 1, 'abc');
    await _type(tester, 2, 'pas-une-adresse');
    await tester.pump();
    expect(find.textContaining('2 caractères minimum'), findsNothing);

    await _save(tester);

    expect(
      find.text('Saisissez votre nom complet (2 caractères minimum).'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Numéro invalide (32 caractères maximum, chiffres et + uniquement).',
      ),
      findsOneWidget,
    );
    expect(find.text('Saisissez une adresse e-mail valide.'), findsOneWidget);
    expect(_writes(app), isEmpty);
    expect(find.text('Confirmez votre identité'), findsNothing);
  });

  testWidgets('un nom avec des signes interdits est refusé', (tester) async {
    final app = await _open(tester, _Backend());

    await _type(tester, 0, 'Koffi <b>');
    await _save(tester);

    expect(
      find.text('Ce nom contient des caractères non autorisés.'),
      findsOneWidget,
    );
    expect(_writes(app), isEmpty);
  });

  testWidgets('le nom seul s’enregistre sans preuve d’identité', (
    tester,
  ) async {
    final app = await _open(tester, _Backend());

    await _type(tester, 0, 'Koffi Adjovi-Martin');
    await _save(tester);

    expect(find.text('Confirmez votre identité'), findsNothing);
    final writes = _writes(app);
    expect(writes, hasLength(1));
    expect(writes.single.method, 'PATCH');
    expect(writes.single.path, '/me');
    expect(writes.single.body, {'name': 'Koffi Adjovi-Martin'});
    expect(find.text('Profil enregistré'), findsOneWidget);
    expect(find.text('KA'), findsOneWidget);
  });

  testWidgets('rien n’est envoyé quand rien n’a changé', (tester) async {
    final app = await _open(tester, _Backend());

    await _save(tester);

    expect(_writes(app), isEmpty);
    expect(find.text('Profil enregistré'), findsOneWidget);
  });

  testWidgets('le téléphone demande le mot de passe puis est enregistré', (
    tester,
  ) async {
    final app = await _open(tester, _Backend());

    await _type(tester, 1, '+33 6 98 76 54 32');
    await _save(tester);

    expect(find.text('Confirmez votre identité'), findsOneWidget);
    expect(
      find.text(
        'Pour modifier votre téléphone ou votre e-mail, saisissez votre mot de passe.',
      ),
      findsOneWidget,
    );
    expect(_writes(app), isEmpty);

    await _provePassword(tester, 'secret-de-test');

    final writes = _writes(app);
    expect(writes.map((c) => '${c.method} ${c.path}'), [
      'POST /auth/reauthentication',
      'PUT /me/phone',
    ]);
    expect(writes.first.body, {'password': 'secret-de-test'});
    expect(writes.last.body, {'phone': '+33 6 98 76 54 32'});
    expect(find.text('Confirmez votre identité'), findsNothing);
    expect(find.text('Profil enregistré'), findsOneWidget);
  });

  testWidgets('effacer le téléphone envoie une valeur nulle', (tester) async {
    final app = await _open(tester, _Backend());

    await _type(tester, 1, '');
    await _save(tester);
    await _provePassword(tester, 'secret-de-test');

    expect(_writes(app).last.body, {'phone': null});
  });

  testWidgets('le mot de passe est requis dans la feuille de preuve', (
    tester,
  ) async {
    final app = await _open(tester, _Backend());

    await _type(tester, 1, '+33 6 98 76 54 32');
    await _save(tester);
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();

    expect(find.text('Mot de passe requis.'), findsOneWidget);
    expect(_writes(app), isEmpty);
  });

  testWidgets('un mauvais mot de passe laisse la feuille ouverte', (
    tester,
  ) async {
    final app = await _open(tester, _Backend(wrongPassword: true));

    await _type(tester, 1, '+33 6 98 76 54 32');
    await _save(tester);
    await _provePassword(tester, 'mauvais');

    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    expect(_writes(app).map((c) => c.path), ['/auth/reauthentication']);
  });

  testWidgets('renoncer à la preuve n’écrit rien', (tester) async {
    final app = await _open(tester, _Backend());

    await _type(tester, 1, '+33 6 98 76 54 32');
    await _save(tester);
    await tester.tap(find.text('Annuler').last);
    await tester.pumpAndSettle();

    expect(find.text('Confirmez votre identité'), findsNothing);
    expect(_writes(app), isEmpty);
    expect(find.text('Profil enregistré'), findsNothing);
  });

  testWidgets('un refus du serveur est affiché et rien n’est dit enregistré', (
    tester,
  ) async {
    final backend = _Backend();
    final app = await _open(tester, backend);
    app.api.handler = (call) => call.method == 'PUT' && call.path == '/me/phone'
        ? problem(422, 'phone_invalid', 'Ce numéro de téléphone est invalide.')
        : backend.handle(call);

    await _type(tester, 1, '+33 6 98 76 54 32');
    await _save(tester);
    await _provePassword(tester, 'secret-de-test');

    expect(find.text('Ce numéro de téléphone est invalide.'), findsWidgets);
    expect(find.text('Profil enregistré'), findsNothing);
  });

  testWidgets('un nouvel e-mail demande un code et reste en attente', (
    tester,
  ) async {
    final app = await _open(tester, _Backend());

    await _type(tester, 2, 'nouveau@exemple.fr');
    await _save(tester);
    await _provePassword(tester, 'secret-de-test');

    final writes = _writes(app);
    expect(writes.last.method, 'POST');
    expect(writes.last.path, '/me/email-change');
    expect(writes.last.body, {'email': 'nouveau@exemple.fr'});
    expect(
      find.text('Profil enregistré. Un code de confirmation a été envoyé.'),
      findsOneWidget,
    );
    expect(find.text('Changement d’adresse à confirmer'), findsOneWidget);
    expect(
      find.textContaining('Un code a été envoyé à nouveau@exemple.fr.'),
      findsOneWidget,
    );
    expect(_text(tester, 2), 'koffi.adjovi@exemple.fr');
  });

  testWidgets('la demande d’e-mail en attente peut être annulée', (
    tester,
  ) async {
    final app = await _open(tester, _Backend());
    await _type(tester, 2, 'nouveau@exemple.fr');
    await _save(tester);
    await _provePassword(tester, 'secret-de-test');

    await tester.tap(find.text('Annuler la demande'));
    await tester.pumpAndSettle();

    expect(
      app.api.calls.where(
        (c) => c.method == 'DELETE' && c.path == '/me/email-change',
      ),
      hasLength(1),
    );
    expect(find.text('Changement d’adresse à confirmer'), findsNothing);
    expect(find.text('Demande de changement d’e-mail annulée'), findsOneWidget);
  });

  testWidgets('le code reçu confirme la nouvelle adresse', (tester) async {
    final app = await _open(tester, _Backend());
    await _type(tester, 2, 'nouveau@exemple.fr');
    await _save(tester);
    await _provePassword(tester, 'secret-de-test');

    await tester.tap(find.text('Saisir le code'));
    await tester.pumpAndSettle();
    expect(find.text('Code de confirmation'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '12');
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(find.text('Saisissez les 6 chiffres du code.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '000000');
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(find.text('Code incorrect ou expiré.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();

    expect(
      app.api.calls
          .where((c) => c.path == '/me/email-change/confirmation')
          .last
          .body,
      {'code': '123456'},
    );
    expect(find.text('Code de confirmation'), findsNothing);
    expect(find.text('Changement d’adresse à confirmer'), findsNothing);
    expect(find.text('Adresse e-mail modifiée'), findsOneWidget);
    expect(_text(tester, 2), 'nouveau@exemple.fr');
  });

  testWidgets('« Annuler » quitte le formulaire sans écrire', (tester) async {
    final app = await _open(tester, _Backend());

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, isNot(RouteName.accountProfileEdit));
    expect(_writes(app), isEmpty);
  });

  testWidgets('la photo se change depuis l’avatar', (tester) async {
    final picker = FakePhotoPicker((bytes: pngHeader(), name: 'photo.png'));
    final app = await _open(tester, _Backend(), picker: picker);

    await tester.tap(find.bySemanticsLabel('Modifier la photo de profil'));
    await tester.pumpAndSettle();
    expect(find.text('Photo de profil'), findsOneWidget);
    expect(find.text('Ajouter une photo'), findsOneWidget);
    expect(find.text('Retirer la photo'), findsNothing);

    await tester.tap(find.text('Galerie'));
    await tester.pumpAndSettle();

    expect(
      app.api.calls.where((c) => c.method == 'POST' && c.path == '/me/avatar'),
      hasLength(1),
    );
    expect(find.text('Photo de profil'), findsNothing);
  });

  testWidgets('la photo existante peut être retirée après confirmation', (
    tester,
  ) async {
    final backend = _Backend()
      ..me = _meWith(avatar: '/api/v1/me/avatar?v=file1');
    final app = await _open(tester, backend);

    await tester.tap(find.bySemanticsLabel('Modifier la photo de profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retirer la photo'));
    await tester.pumpAndSettle();
    expect(find.text('Retirer la photo ?'), findsOneWidget);
    await tester.tap(find.text('Retirer'));
    await tester.pumpAndSettle();

    expect(
      app.api.calls.where(
        (c) => c.method == 'DELETE' && c.path == '/me/avatar',
      ),
      hasLength(1),
    );
    expect(find.text('Photo de profil'), findsNothing);
    expect(find.text('KA'), findsOneWidget);
  });

  testWidgets('déconnecté, la connexion est demandée', (tester) async {
    await pumpApp(
      tester,
      handler: _Backend().handle,
      location: RouteName.accountProfileEdit,
      signedIn: false,
    );

    expect(find.text('Connexion requise'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(tester, _Backend(), size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('aucun débordement des erreurs de saisie à 320 px, texte ×2', (
    tester,
  ) async {
    await _open(tester, _Backend(), size: const Size(320, 700), textScale: 2);
    await _type(tester, 0, 'A');
    await _type(tester, 1, 'abc');
    await _type(tester, 2, 'x');
    await _save(tester);
    expect(tester.takeException(), isNull);
  });
}
