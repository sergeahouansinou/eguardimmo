import 'package:eguardimmo/features/agency/settings/screens/general_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'settings_harness.dart';

void main() {
  Future<SettingsApp> pumpGeneral(
    WidgetTester tester, {
    SettingsBackend? backend,
    double textScale = 1,
    Size size = const Size(390, 844),
  }) => pumpSettings(
    tester,
    screen: const GeneralScreen(),
    backend: backend,
    textScale: textScale,
    size: size,
  );

  Future<String> valueOf(WidgetTester tester, String label) async {
    await scrollTo(tester, find.bySemanticsLabel(label));
    final field = find.descendant(
      of: find.bySemanticsLabel(label),
      matching: find.byType(EditableText),
    );
    return tester.widget<EditableText>(field.first).controller.text;
  }

  group('général 174', () {
    testWidgets('affiche l\'identité légale et les coordonnées vides', (
      tester,
    ) async {
      await pumpGeneral(tester);
      expect(find.text('Général'), findsWidgets);
      expect(find.text('Euro (EUR)'), findsOneWidget);
      expect(find.text('Français'), findsOneWidget);
      expect(find.text('Europe/Paris (UTC+1)'), findsOneWidget);
      expect(await valueOf(tester, 'Dénomination sociale'), 'Cabinet Delmas');
      expect(await valueOf(tester, 'SIREN'), '912345678');
      expect(await valueOf(tester, 'IBAN'), '');
    });

    testWidgets('sauvegarde la langue, l\'IBAN et l\'identité modifiée', (
      tester,
    ) async {
      final app = await pumpGeneral(tester);
      await tapText(tester, 'English');
      await typeIn(tester, 'Dénomination sociale', 'Agence du Port SAS');
      await typeIn(tester, 'Titulaire du compte', 'Agence du Port');
      await typeIn(tester, 'IBAN', 'fr76 3000 6000 0112 3456 7890 189');
      await typeIn(tester, 'BIC / SWIFT', 'agrifrpp');
      await save(tester);

      final identity = app.puts('$base/legal-identity').single.json;
      expect(identity['legal_name'], 'Agence du Port SAS');
      expect(identity['siren'], '912345678');
      expect(app.put('general').body, {
        'document_language': 'en',
        'bank_holder': 'Agence du Port',
        'iban': 'FR7630006000011234567890189',
        'bic': 'AGRIFRPP',
      });
      expect(find.text('Paramètres généraux sauvegardés'), findsOneWidget);
    });

    testWidgets('modifie le fuseau horaire', (tester) async {
      final app = await pumpGeneral(tester);
      await tapText(tester, 'Europe/Paris (UTC+1)');
      await tapText(tester, 'America/Toronto (UTC-5)');
      await save(tester);
      final patch = app.api.calls.singleWhere((c) => c.method == 'PATCH');
      expect(patch.path, base);
      expect(patch.body, {'timezone': 'America/Toronto'});
    });

    testWidgets('refuse les champs invalides sans rien envoyer', (
      tester,
    ) async {
      final app = await pumpGeneral(tester);
      await typeIn(tester, 'Dénomination sociale', '');
      await typeIn(tester, 'SIREN', '12345');
      await typeIn(tester, 'N° de TVA intracommunautaire', 'XX');
      await typeIn(tester, 'IBAN', 'FR76');
      await typeIn(tester, 'BIC / SWIFT', 'ABC');
      await save(tester);
      expect(app.writes(), isEmpty);
      expect(find.text('Champ requis'), findsOneWidget);
      expect(find.text('Le SIREN comporte 9 chiffres.'), findsOneWidget);
      expect(find.text('Format attendu : FR40812345678.'), findsOneWidget);
      expect(find.text('IBAN invalide.'), findsOneWidget);
      expect(find.text('BIC invalide : 8 ou 11 caractères.'), findsOneWidget);
      await scrollTo(tester, find.text('5 champs à corriger.'));
      expect(find.text('5 champs à corriger.'), findsOneWidget);
    });

    testWidgets('affiche le refus du serveur sans faux succès', (tester) async {
      final app = await pumpGeneral(
        tester,
        backend: SettingsBackend(
          onCall: (call) =>
              call.method == 'PUT' && call.path.endsWith('/general')
              ? apiProblem('settings/problem_role_forbidden', status: 403)
              : null,
        ),
      );
      await tapText(tester, 'English');
      await save(tester);
      await scrollTo(
        tester,
        find.text('Votre rôle ne permet pas cette action.'),
      );
      expect(
        find.text('Votre rôle ne permet pas cette action.'),
        findsOneWidget,
      );
      expect(find.text('Paramètres généraux sauvegardés'), findsNothing);
      expect(app.puts('$settingsPath/general'), hasLength(1));
    });

    testWidgets('lecture seule pour un gestionnaire', (tester) async {
      final app = await pumpGeneral(
        tester,
        backend: SettingsBackend(roles: 'organization/roles_manager'),
      );
      expect(
        find.text(
          'Seuls les titulaires et les administrateurs peuvent modifier ces paramètres.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Sauvegarder'));
      await tester.pumpAndSettle();
      expect(app.writes(), isEmpty);
    });

    testWidgets('échec du chargement puis reprise', (tester) async {
      var fail = true;
      await pumpGeneral(
        tester,
        backend: SettingsBackend(
          onCall: (call) => fail && call.path == settingsPath
              ? apiProblem('settings/problem_role_forbidden', status: 403)
              : null,
        ),
      );
      expect(find.text('Réessayer'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Dénomination sociale'), findsWidgets);
    });

    for (final size in [const Size(375, 812), const Size(320, 640)]) {
      testWidgets('sans débordement à ${size.width.toInt()} px, texte 200 %', (
        tester,
      ) async {
        await pumpGeneral(tester, size: size, textScale: 2);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
