import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/agency/properties/properties_api.dart';
import 'agency_api.dart';
import 'agency_people_api.dart';
import 'agency_tenants_api.dart';
import 'api_fixtures.dart';
import 'fakes.dart';
import 'fixtures.dart';
import 'harness.dart';

Object? _tools(String name) => apiFixture('agency/tenant_tools/$name');

/// Serveur simulé des outils locataires (import, solde d'ouverture, choix du
/// bien) : les lectures viennent des domaines locataires et biens, les
/// écritures répondent comme leurs Resources. `script` impose la réponse
/// suivante d'une route (`METHODE /chemin` relatif à l'organisation).
class ToolsApi() {
  final PeopleApi people = TenantsApi();
  final PropertiesApi properties = PropertiesApi();
  final Map<String, List<Object?>> script = {};
  final List<RecordedCall> imports = [];

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    if (call.method == 'POST' && rest == '/parties/import') {
      imports.add(call);
      return _tools('import_created');
    }
    if (call.method == 'POST' && rest.endsWith('/opening-balance')) {
      return _tools('opening_created');
    }
    if (call.method == 'GET' &&
        (rest.startsWith('/properties') ||
            rest.startsWith('/units') ||
            rest == '/leases/occupancy')) {
      return properties.call(call);
    }
    return people.call(call);
  }
}

Future<(Harness, ToolsApi)> openTools(
  WidgetTester tester, {
  required String path,
  Object? arguments,
  ToolsApi? server,
  Size size = const Size(390, 3600),
  double textScale = 1,
  List<PickedAttachment> picks = const [],
}) async {
  final api = server ?? ToolsApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    attachmentPicker: FakeAttachmentPicker(picks),
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  RouterManager.go(app.router.navigator!, path, arguments: arguments);
  await tester.pumpAndSettle();
  return (app, api);
}

PickedAttachment csvFile(String text, {String name = 'locataires.csv'}) => (
  bytes: Uint8List.fromList(utf8.encode(text)),
  name: name,
  mimeType: 'text/csv',
);

PickedAttachment fileFrom(String path, {required String mimeType}) => (
  bytes: File(path).readAsBytesSync(),
  name: path.split('/').last,
  mimeType: mimeType,
);

String topRoute(WidgetTester tester) {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
  var name = '';
  navigator.popUntil((route) {
    name = route.settings.name ?? '';
    return true;
  });
  return name;
}

Future<void> tapLabel(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<RecordedCall> writesOf(Harness app) =>
    app.api.calls.where((c) => c.method != 'GET').toList();
