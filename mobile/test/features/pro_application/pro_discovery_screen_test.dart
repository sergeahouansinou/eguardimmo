import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

Future<Harness> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: tenantApi,
  location: RouteName.proDiscovery,
  size: size,
  textScale: textScale,
);

void main() {
  testWidgets('présente le niveau Pro, ses sept avantages et l’essai gratuit', (
    tester,
  ) async {
    await _open(tester, size: const Size(390, 2400));

    expect(find.text('Devenir Pro'), findsNWidgets(2));
    expect(find.text('PRO'), findsOneWidget);
    expect(find.text('Passez au niveau Pro'), findsOneWidget);
    expect(
      find.text(
        'Gérez votre agence immobilière en toute simplicité et gagnez la confiance de milliers de clients.',
      ),
      findsOneWidget,
    );
    for (final title in [
      'Publiez vos annonces',
      'Gestion locative complète',
      'Réservations en ligne',
      'États des lieux',
      'Comptabilité et banque',
      'Collaborez en équipe',
      'Notifications intelligentes',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(
      find.text('Essai gratuit de 15 jours · Réponse sous 24 à 48 h'),
      findsOneWidget,
    );
  });

  testWidgets('« Devenir Pro » ouvre l’assistant', (tester) async {
    final app = await _open(tester);

    await tester.tap(find.widgetWithText(GestureDetector, 'Devenir Pro').last);
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.proAssistant);
    expect(find.text('Étape 1 sur 5'), findsOneWidget);
  });

  testWidgets('le retour ramène au compte', (tester) async {
    final app = await _open(tester);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.account);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(tester, size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}
