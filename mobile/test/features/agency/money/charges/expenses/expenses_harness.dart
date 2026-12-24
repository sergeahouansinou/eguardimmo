import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/fixtures.dart';
import '../../../../../helpers/harness.dart';
import 'expenses_fixtures.dart';

/// Ouvre une route de dépenses dans l'application réelle : profil d'agence
/// choisi, route enregistrée par le routeur, serveur [server].
Future<(Harness, ExpensesApi)> openExpenses(
  WidgetTester tester,
  String route, {
  Object? arguments,
  ExpensesApi? server,
  Size size = const Size(320, 1400),
  double textScale = 1,
  PhotoPicker? photoPicker,
  AttachmentPicker? attachmentPicker,
}) async {
  final api = server ?? ExpensesApi();
  final app = await pumpApp(
    tester,
    handler: (call) => api.call(call) ?? agencyApi(call),
    size: size,
    textScale: textScale,
    photoPicker: photoPicker,
    attachmentPicker: attachmentPicker,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  RouterManager.go(app.router.navigator!, route, arguments: arguments);
  await tester.pumpAndSettle();
  return (app, api);
}
