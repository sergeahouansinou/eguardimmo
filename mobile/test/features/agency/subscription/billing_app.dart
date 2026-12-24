import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/security/payment_redirect_policy.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/url_opener.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/services/agency_access_service.dart';
import 'package:eguardimmo/features/agency/subscription/subscription_providers.dart';
import 'package:eguardimmo/features/agency/subscription/widgets/plan_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import '../../../helpers/fakes.dart';

const organizationId = '0193d2a0-0000-7000-8000-0000000000aa';
const base = '/org/$organizationId';

class BillingApp({
  required final FakeApiClient api,
  required final FakeUrlOpener opener,
}) {}

Future<BillingApp> pumpBilling(
  WidgetTester tester, {
  required FakeHandler handler,
  required Widget Function(String organization) page,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = FakeApiClient(handler);
  final opener = FakeUrlOpener();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<AppClock>.value(
          value: AppClock(read: () => DateTime(2026, 12, 21, 12)),
        ),
        Provider<UrlOpener>.value(value: opener),
        Provider<PaymentRedirectPolicy>.value(
          value: const PaymentRedirectPolicy({
            'checkout.stripe.com',
            'billing.stripe.com',
          }),
        ),
        Provider<AgencyAccessService>.value(value: AgencyAccessService(api)),
        ...subscriptionProviders,
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routes: {
          RouteName.accountTwoFactor: (_) =>
              const Scaffold(body: Text('Écran de double authentification')),
          RouteName.agencySettingsGeneral: (_) =>
              const Scaffold(body: Text('Écran des paramètres généraux')),
        },
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: page(organizationId),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return BillingApp(api: api, opener: opener);
}

Finder get mainScrollable => find.byType(Scrollable).first;

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: mainScrollable);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> proveIdentity(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  expect(find.text('Confirmez votre identité'), findsOneWidget);
  await tester.enterText(find.byType(TextFormField).last, '123456');
  await tester.tap(find.text('Confirmer'));
  await tester.pumpAndSettle();
}

Future<void> tapPlan(WidgetTester tester, String name) async {
  final row = find.descendant(
    of: find.byType(PlanPicker),
    matching: find.text(name),
  );
  await scrollTo(tester, row);
  await tester.tap(row);
  await tester.pumpAndSettle();
}
