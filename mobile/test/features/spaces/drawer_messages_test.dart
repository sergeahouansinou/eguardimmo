import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/tab_bar/shell_tab_bar.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/profile_harness.dart';
import '../../helpers/tenant_api.dart';
import '../owner/owner_finance_api.dart';

Object? _withThreads(RecordedCall call, FakeHandler next) =>
    call.path.contains('threads') ? Fixtures.page([]) : next(call);

Future<void> _openMessagesFromDrawer(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: find.byType(ShellTabBar), matching: find.text('Plus')),
  );
  await tester.pumpAndSettle();
  if (find.text('Messages').evaluate().isEmpty) {
    await tester.ensureVisible(find.text('Espace locataire'));
    await tester.tap(find.text('Espace locataire'));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.text('Messages'));
  await tester.tap(find.text('Messages'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('« Plus » › Messages empile la messagerie et garde l’espace', (
    tester,
  ) async {
    final app = await pumpAsProfile(
      tester,
      profile: TestProfile.tenant,
      handler: (call) => _withThreads(call, tenantApi),
      location: RouteName.tenantRequests,
    );

    await _openMessagesFromDrawer(tester);
    expect(app.router.stack, const [
      AppLocation(RouteName.tenantRequests),
      AppLocation(RouteName.agencyMessages),
    ]);

    await tester.tap(find.bySemanticsLabel('Retour'));
    await tester.pumpAndSettle();
    expect(app.router.stack, const [AppLocation(RouteName.tenantRequests)]);
    expect(find.byType(ShellTabBar), findsOneWidget);
  });

  testWidgets('depuis un autre espace : retour sur l’espace locataire', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: (call) => call.path.startsWith('/owner')
          ? ownerFinanceApi(call)
          : _withThreads(call, tenantApi),
      location: RouteName.ownerProperties,
      profiles: [Fixtures.ownerProfile(), Fixtures.tenantProfile()],
    );

    await _openMessagesFromDrawer(tester);
    expect(app.router.stack, const [
      AppLocation(RouteName.tenantHome),
      AppLocation(RouteName.agencyMessages),
    ]);
  });
}
