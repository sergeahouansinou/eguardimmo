import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:eguardimmo/features/auth/models/auth_country.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/harness.dart';

Future<Harness> _open(
  WidgetTester tester, {
  Map<String, Object> preferences = const {},
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: (_) => null,
  location: RouteName.accountCountry,
  preferences: preferences,
  size: size,
  textScale: textScale,
);

Future<void> _search(WidgetTester tester, String text) async {
  await tester.tap(find.byType(TextField));
  await tester.pump();
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

void main() {
  testWidgets('la recherche reste fixe, hors du défilement', (tester) async {
    await _open(tester);
    expect(
      find.ancestor(
        of: find.byType(PlancheSearchField),
        matching: find.byType(Scrollable),
      ),
      findsNothing,
    );
  });

  testWidgets('affiche le pays actuel, la note et la liste des pays', (
    tester,
  ) async {
    await _open(tester);

    expect(find.text('Pays'), findsOneWidget);
    expect(find.text('Pays actuel'), findsOneWidget);
    expect(find.text('France · EUR'), findsOneWidget);
    expect(find.text('+33'), findsOneWidget);
    expect(
      find.text(
        'Le pays détermine la devise affichée, l’indicatif téléphonique et le régime des baux proposés.',
      ),
      findsOneWidget,
    );
    expect(find.text('Rechercher un pays…'), findsOneWidget);
    expect(find.text('Veuillez choisir votre pays'), findsOneWidget);
    expect(find.text('Indicatif +33'), findsOneWidget);
    expect(find.text('Indicatif +32'), findsOneWidget);
    expect(find.text('Belgique'), findsOneWidget);
    expect(find.byIcon(PlancheIcons.checkmarkCircleFill), findsOneWidget);
  });

  testWidgets('le pays enregistré sur l’appareil est repris', (tester) async {
    await _open(tester, preferences: {'auth.country': 'BJ'});

    expect(find.text('Bénin · XOF'), findsOneWidget);
    expect(find.text('+229'), findsOneWidget);
  });

  testWidgets('choisir un pays l’enregistre et l’annonce', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Belgique'));
    await tester.pumpAndSettle();

    expect(find.text('Pays enregistré : Belgique (EUR)'), findsOneWidget);
    expect(find.text('Belgique · EUR'), findsOneWidget);
    expect(find.text('+32'), findsOneWidget);
    final stored = await SharedPreferences.getInstance();
    expect(stored.getString('auth.country'), 'BE');
  });

  testWidgets(
    'la recherche ignore accents et casse, et couvre indicatif et devise',
    (tester) async {
      await _open(tester);

      await _search(tester, 'COTE');
      expect(find.text('Côte d’Ivoire'), findsOneWidget);
      expect(find.text('France'), findsNothing);

      await _search(tester, '+229');
      expect(find.text('Bénin'), findsOneWidget);
      expect(find.text('Côte d’Ivoire'), findsNothing);

      await _search(tester, 'xof');
      expect(find.text('Bénin'), findsOneWidget);
      expect(find.text('Togo'), findsOneWidget);
      expect(find.text('Belgique'), findsNothing);
    },
  );

  testWidgets('une recherche sans résultat affiche l’état vide', (
    tester,
  ) async {
    await _open(tester);

    await _search(tester, 'zzzz');

    expect(find.text('Aucun pays trouvé'), findsOneWidget);
    expect(find.text('Modifiez votre recherche.'), findsOneWidget);
    expect(find.text('Indicatif +33'), findsNothing);

    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();
    expect(find.text('Aucun pays trouvé'), findsNothing);
    expect(find.text('Indicatif +33'), findsOneWidget);
  });

  testWidgets('tous les pays de l’application sont proposés', (tester) async {
    await _open(tester);
    final scrollable = find.byType(Scrollable).first;

    for (final country in AuthCountries.all) {
      await tester.scrollUntilVisible(
        find.text(country.name),
        120,
        scrollable: scrollable,
      );
      expect(find.text(country.name), findsOneWidget, reason: country.code);
    }
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(tester, size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
      await _search(tester, 'zzzz');
      expect(tester.takeException(), isNull);
    });
  }
}
