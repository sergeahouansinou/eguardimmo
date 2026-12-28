import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/tab_bar/shell_tab_bar.dart';
import 'package:eguardimmo/features/account/screens/space_choice_screen.dart';
import 'package:eguardimmo/features/profiles/models/app_profile.dart';
import 'package:eguardimmo/features/profiles/viewmodels/profiles_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

final _agency = Fixtures.organizationProfile(kind: 'agency');

final _secondAgency = Fixtures.organizationProfile(
  kind: 'agency',
  name: 'Cabinet Bellevue Gestion',
  id: '0193d2a0-0000-7000-8000-0000000000bb',
);

Future<Harness> _openAs(
  WidgetTester tester,
  String label,
  List<Map<String, Object?>> profiles,
) async {
  final app = await pumpApp(
    tester,
    handler: (call) => call.path == '/me/profiles' ? null : _api(call),
    profiles: profiles,
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  return app;
}

Object? _api(RecordedCall call) => call.path.startsWith('/org/')
    ? problem(404, 'not_found', 'Introuvable.')
    : tenantApi(call);

AppProfile _active(WidgetTester tester) => Provider.of<ProfilesViewModel>(
  tester.element(find.byType(MaterialApp)),
  listen: false,
).active;

Finder _choice(String text) => find.descendant(
  of: find.byType(SpaceChoiceScreen),
  matching: find.text(text),
);

Future<void> _openDrawer(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: find.byType(ShellTabBar), matching: find.text('Plus')),
  );
  await tester.pumpAndSettle();
}

Future<void> _openAgencyFromDrawer(WidgetTester tester) async {
  await _openDrawer(tester);
  await tester.ensureVisible(find.text('Espace professionnel'));
  await tester.tap(find.text('Espace professionnel'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Tableau de bord'));
  await tester.tap(find.text('Tableau de bord'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('agence vers locataire depuis le menu de l’agence', (
    tester,
  ) async {
    final app = await _openAs(tester, 'Agence Rhône Immo', [
      _agency,
      Fixtures.tenantProfile(),
    ]);
    expect(app.router.current.name, RouteName.agencyHome);

    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Changer d’espace'));
    await tester.pumpAndSettle();
    await tester.tap(_choice('1 bail'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.tenantHome);
    expect(_active(tester).kind, ProfileKind.tenant);
    expect(find.text('Appartement · Résidence Roy'), findsOneWidget);
  });

  testWidgets('locataire vers agence depuis « Plus » : l’agence est activée', (
    tester,
  ) async {
    final app = await _openAs(tester, 'Locataire', [
      Fixtures.tenantProfile(),
      _agency,
    ]);

    await _openAgencyFromDrawer(tester);

    expect(app.router.current.name, RouteName.agencyHome);
    expect(_active(tester).label, 'Agence Rhône Immo');
    expect(find.text('Choisissez votre agence'), findsNothing);
  });

  testWidgets('locataire vers agence depuis « Changer d’espace »', (
    tester,
  ) async {
    final app = await _openAs(tester, 'Locataire', [
      Fixtures.tenantProfile(),
      _agency,
    ]);

    await _openDrawer(tester);
    await tester.tap(find.text('Changer d’espace'));
    await tester.pumpAndSettle();
    await tester.tap(_choice('Agence Rhône Immo'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.agencyHome);
    expect(_active(tester).kind, ProfileKind.agency);
  });

  testWidgets('« Plus » : le libellé est centré dans sa ligne', (tester) async {
    await _openAs(tester, 'Locataire', [Fixtures.tenantProfile(), _agency]);
    await _openDrawer(tester);
    final label = find.text('Changer d’espace');
    final row = find.ancestor(of: label, matching: find.byType(InkWell)).first;
    expect(
      tester.getCenter(label).dy,
      moreOrLessEquals(tester.getCenter(row).dy, epsilon: 1),
    );
  });

  testWidgets('l’icône de l’en-tête fait passer d’un espace à l’autre', (
    tester,
  ) async {
    final app = await _openAs(tester, 'Agence Rhône Immo', [
      _agency,
      Fixtures.tenantProfile(),
    ]);

    await tester.tap(find.byTooltip('Changer d’espace'));
    await tester.pumpAndSettle();
    await tester.tap(_choice('1 bail'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.tenantHome);
    expect(_active(tester).kind, ProfileKind.tenant);

    await tester.tap(find.byTooltip('Changer d’espace'));
    await tester.pumpAndSettle();
    await tester.tap(_choice('Agence Rhône Immo'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyHome);
    expect(_active(tester).kind, ProfileKind.agency);
  });

  testWidgets('plusieurs agences : l’utilisateur choisit', (tester) async {
    final app = await _openAs(tester, 'Locataire', [
      Fixtures.tenantProfile(),
      _agency,
      _secondAgency,
    ]);

    await _openAgencyFromDrawer(tester);
    expect(_active(tester).kind, ProfileKind.tenant);
    await tester.tap(_choice('Cabinet Bellevue Gestion'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.agencyHome);
    expect(_active(tester).label, 'Cabinet Bellevue Gestion');
  });

  testWidgets('agence suspendue : le tiroir ne l’ouvre pas', (tester) async {
    await _openAs(tester, 'Locataire', [
      Fixtures.tenantProfile(),
      Fixtures.organizationProfile(kind: 'agency', suspended: true),
    ]);

    await _openAgencyFromDrawer(tester);

    expect(_active(tester).kind, ProfileKind.tenant);
    expect(_choice('Suspendue'), findsOneWidget);
  });
}
