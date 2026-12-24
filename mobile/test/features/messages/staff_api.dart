import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:eguardimmo/features/profiles/models/app_profile.dart';
import 'package:eguardimmo/features/profiles/viewmodels/profiles_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

const org = '0193d2a0-0000-7000-8000-0000000000aa';
const staffThreadId = '01a1ef81-0000-7000-8000-000000000001';
const internalThreadId = '01a1ef81-0000-7000-8000-000000000011';
const tenantParty = '01a1ef80-2222-7000-8000-0000000000c1';
const ownerParty = '01a1ef80-2222-7000-8000-0000000000d1';
const mandateId = '01a1ef80-6666-7000-8000-000000000a01';
const leaseOne = '01a1ef80-1111-7000-8000-000000000b01';
const colleagueId = '01a1ef80-3333-7000-8000-000000000d02';
const base = '/org/$org/conversations';

/// Réponses de l'agence : boîte, fils, annuaire du reporting, droits.
class StaffBackend() {
  String roles = 'messages/roles_owner';
  String leases = 'messages/directory_leases_one';
  Object? Function(RecordedCall call)? override;

  Object? handle(RecordedCall call) {
    final custom = override?.call(call);
    if (custom != null) return custom;
    final path = call.path;
    switch ((call.method, path)) {
      case ('GET', '/org/$org/roles'):
        return apiFixture(roles);
      case ('GET', base):
        return apiFixture(
          call.query?['kind'] == 'internal'
              ? 'messages/internal_threads'
              : 'messages/staff_threads',
        );
      case ('GET', '$base/unread'):
        return apiFixture('messages/staff_unread');
      case ('GET', '$base/external'):
        return apiFixture('messages/staff_search');
      case ('GET', '$base/recipients'):
        return apiFixture('messages/staff_recipients');
      case ('GET', '/org/$org/reporting/tenants'):
        return apiFixture('messages/directory_tenants');
      case ('GET', '/org/$org/reporting/leases'):
        return apiFixture(leases);
      case ('GET', '/org/$org/reporting/mandants'):
        return apiFixture('messages/directory_mandants');
      case ('POST', base):
        final body = call.body;
        return body is Map<String, Object?> && body['kind'] == 'internal'
            ? apiFixture('messages/internal_thread_created')
            : apiFixture('messages/staff_thread');
      case ('GET', '$base/$staffThreadId'):
        return apiFixture('messages/staff_thread');
      case ('GET', '$base/$internalThreadId'):
        return apiFixture('messages/internal_thread');
      case ('GET', '$base/$staffThreadId/messages'):
        return apiFixture('messages/tenant_messages_after_empty');
      case ('POST', '$base/$staffThreadId/messages'):
        return apiFixture('messages/staff_message_posted');
      case ('POST', '$base/$internalThreadId/messages'):
        return apiFixture('messages/internal_thread_replied');
      case ('PATCH', _):
        return apiFixture('messages/staff_thread');
    }
    return null;
  }
}

/// Ouvre l'application avec le profil agence actif (rôle propriétaire du
/// compte) puis va à [location].
Future<Harness> pumpAgency(
  WidgetTester tester,
  FakeHandler handler, {
  String location = RouteName.messages,
  Size size = const Size(390, 844),
  double textScale = 1,
  List<PickedAttachment> picks = const [],
  PhotoPicker? photoPicker,
  Object? arguments,
}) async {
  final harness = await pumpApp(
    tester,
    handler: handler,
    size: size,
    textScale: textScale,
    attachmentPicker: FakeAttachmentPicker(picks),
    photoPicker: photoPicker,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
  final profiles = Provider.of<ProfilesViewModel>(
    tester.element(find.byType(MaterialApp)),
    listen: false,
  );
  profiles.select(
    profiles.profiles.firstWhere((p) => p.kind == ProfileKind.agency),
  );
  harness.router.go(location, arguments: arguments);
  await tester.pumpAndSettle();
  return harness;
}

PickedAttachment pdf([String name = 'quittance.pdf']) => (
  bytes: Uint8List.fromList('%PDF-1.4 test'.codeUnits),
  name: name,
  mimeType: 'application/pdf',
);

Future<void> fillForm(
  WidgetTester tester, {
  String subject = 'Quittance',
}) async {
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(fields.evaluate().length - 2), subject);
  await tester.enterText(fields.last, 'Bonjour, voici votre quittance.');
  await tester.pump();
}

Future<void> sendForm(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Démarrer la conversation'));
  await tester.tap(find.text('Démarrer la conversation'));
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

RecordedCall lastPost(Harness harness) =>
    harness.api.calls.lastWhere((c) => c.method == 'POST' && c.path == base);

Future<void> sendText(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).last, text);
  await tester.pump();
  await tester.tap(find.byIcon(PlancheIcons.arrowUp));
  await tester.pumpAndSettle();
}

Future<void> attachPdf(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Joindre une photo ou un fichier'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Document PDF'));
  await tester.pumpAndSettle();
}
