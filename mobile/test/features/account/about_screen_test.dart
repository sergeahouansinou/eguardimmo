import 'package:eguardimmo/core/config/app_config.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';

Object? _api(RecordedCall call) => switch (call.path) {
  '/privacy/requests' => apiFixture('account/privacy_requests'),
  '/support/status' => apiFixture('support/status_online'),
  '/support/tickets' => apiFixture('support/tickets_empty'),
  _ => null,
};

Future<Harness> _open(
  WidgetTester tester, {
  FakePhoneLauncher? phones,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: _api,
  location: RouteName.accountAbout,
  phones: phones,
  size: size,
  textScale: textScale,
);

Future<void> _scrollTo(WidgetTester tester, Finder target) => tester
    .scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).first);

void main() {
  const config = AppConfig.current;

  testWidgets('présente eGuardImmo, sa mission et ses contacts', (
    tester,
  ) async {
    await _open(tester);

    expect(find.text('À propos de nous'), findsOneWidget);
    expect(find.text('eGuardImmo'), findsOneWidget);
    expect(find.text('Version ${config.appVersion}'), findsOneWidget);
    expect(
      find.textContaining(
        'Bienvenue sur eGuardImmo, votre compagnon intelligent',
      ),
      findsOneWidget,
    );
    expect(find.text('Notre mission'), findsOneWidget);
    expect(
      find.textContaining(
        'Notre mission est de simplifier la façon dont vous explorez',
      ),
      findsOneWidget,
    );

    await _scrollTo(tester, find.text('Service client'));
    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('Téléphone'), findsOneWidget);
    expect(find.text(config.contactPhone), findsOneWidget);
    expect(find.text('E-mail'), findsOneWidget);
    expect(find.text(config.contactEmail), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Site web'), findsOneWidget);
    expect(find.text('Appeler'), findsOneWidget);
    expect(find.text('Politique de confidentialité'), findsOneWidget);
    expect(find.text('Service client'), findsOneWidget);
    expect(
      find.text('© 2026 eGuardImmo · Tous droits réservés'),
      findsOneWidget,
    );
  });

  testWidgets('WhatsApp ouvre la conversation avec le numéro de contact', (
    tester,
  ) async {
    final app = await _open(tester);
    await _scrollTo(tester, find.text('WhatsApp'));

    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();

    expect(app.opener.opened, [
      Uri.https('wa.me', '/${config.contactPhoneDigits}'),
    ]);
    expect(
      find.text('Ouverture de WhatsApp dans le navigateur'),
      findsOneWidget,
    );
  });

  testWidgets('le site web s’ouvre dans le navigateur', (tester) async {
    final app = await _open(tester);
    await _scrollTo(tester, find.text('Site web'));

    await tester.tap(find.text('Site web'));
    await tester.pumpAndSettle();

    expect(app.opener.opened, [Uri.parse(config.websiteUrl)]);
    expect(
      find.text('Ouverture du site eGuardImmo dans le navigateur'),
      findsOneWidget,
    );
  });

  testWidgets('Appeler compose le numéro de contact', (tester) async {
    final phones = FakePhoneLauncher();
    await _open(tester, phones: phones);
    await _scrollTo(tester, find.text('Appeler'));

    await tester.tap(find.text('Appeler'));
    await tester.pumpAndSettle();

    expect(phones.called, [config.contactPhone]);
    expect(find.text('Appel vers ${config.contactPhone}'), findsOneWidget);
  });

  testWidgets('un lien ou un appel impossible est dit, sans faux succès', (
    tester,
  ) async {
    final phones = FakePhoneLauncher(opens: false);
    final app = await _open(tester, phones: phones);
    app.opener.opens = false;
    await _scrollTo(tester, find.text('WhatsApp'));

    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp n’a pas pu être ouvert.'), findsOneWidget);
    expect(find.text('Ouverture de WhatsApp dans le navigateur'), findsNothing);

    await tester.tap(find.text('Site web'));
    await tester.pumpAndSettle();
    expect(find.text('Le site n’a pas pu être ouvert.'), findsOneWidget);

    await tester.tap(find.text('Appeler'));
    await tester.pumpAndSettle();
    expect(find.text('L’appel n’a pas pu être lancé.'), findsOneWidget);
  });

  testWidgets('la confidentialité et le service client ont leurs écrans', (
    tester,
  ) async {
    final app = await _open(tester);
    await _scrollTo(tester, find.text('Service client'));

    await tester.tap(find.text('Politique de confidentialité'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.accountPrivacy);
    app.router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Service client'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.support);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(tester, size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
