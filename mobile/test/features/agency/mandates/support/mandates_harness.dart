import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/features/agency/kit/kit_fields.dart';
import 'package:eguardimmo/features/agency/kit/kit_overlays.dart';
import 'package:eguardimmo/features/agency/mandates/services/mandate_files_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import '../../documents/support/fake_platform_file.dart';
import 'mandates_api.dart';

/// Ouvre l'espace agence puis la page demandée, avec le serveur simulé des
/// mandats. `arguments` ouvre une fiche (`ResourceArgs`).
Future<(Harness, MandatesApi)> openMandates(
  WidgetTester tester, {
  MandatesApi? server,
  String route = RouteName.agencyMandatesHome,
  Object? arguments,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) async {
  final api = server ?? MandatesApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  if (arguments == null) {
    RouterManager.go(app.router.navigator!, route);
  } else {
    app.router.go(route, arguments: arguments);
  }
  await tester.pumpAndSettle();
  return (app, api);
}

Future<(Harness, MandatesApi)> openMandate(
  WidgetTester tester, {
  MandatesApi? server,
  String id = activeId,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) {
  final api = (server ?? MandatesApi())..mandateId = id;
  return openMandates(
    tester,
    server: api,
    route: RouteName.agencyMandate,
    arguments: ResourceArgs(id),
    size: size,
    textScale: textScale,
  );
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> tapLast(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> pickToday(WidgetTester tester) async {
  await tapText(tester, 'Choisir une date');
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> pickDate(WidgetTester tester, String label) async {
  final field = pickField(label);
  await tester.ensureVisible(field.first);
  await tester.tap(field.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Finder pickField(String label) => find.byWidgetPredicate(
  (widget) => widget is KitPickField && widget.semanticLabel == label,
);

Finder fieldLabel(String text) => find.descendant(
  of: find.byType(KitSheetBody),
  matching: find.textContaining(text, findRichText: true),
);

Finder sheetFields() => find.descendant(
  of: find.byType(KitSheetBody),
  matching: find.byType(TextField),
);

class FakeMandatePicker({final FakePlatformFile? file})
    extends MandateFilePicker {
  @override
  Future<PickedFile?> pick() async {
    final chosen = file;
    if (chosen == null) return null;
    return MandateFilePicker.check(
      chosen.name,
      await chosen.length(),
      chosen.readAsBytes,
    );
  }
}
