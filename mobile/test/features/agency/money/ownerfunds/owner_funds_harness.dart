import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/money/ownerfunds/ownerfunds_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'owner_funds_fixtures.dart';

typedef Opened = ({
  FakeApiClient api,
  OwnerFundsApi server,
  FakeFileSharer sharer,
});

Future<Opened> openScreen(
  WidgetTester tester,
  String route, {
  Object? arguments,
  OwnerFundsApi? server,
  Size size = const Size(320, 1800),
  double textScale = 1,
}) async {
  final backend = server ?? OwnerFundsApi();
  final api = FakeApiClient(backend.call);
  final sharer = FakeFileSharer();
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Route<Object?> generate(RouteSettings settings) => MaterialPageRoute<Object?>(
    settings: settings,
    builder: (_) =>
        ownerFundsPageWith(
          settings.name,
          settings.arguments,
          ({required providers, required child}) => Builder(
            builder: (context) => MultiProvider(
              providers: providers(context, agencyOrgId),
              child: child,
            ),
          ),
        ) ??
        const SizedBox.shrink(),
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<FileSharer>.value(value: sharer),
        Provider<MediaCache>.value(value: MemoryMediaCache()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        initialRoute: route,
        onGenerateInitialRoutes: (_) => [
          generate(RouteSettings(name: route, arguments: arguments)),
        ],
        onGenerateRoute: generate,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (api: api, server: backend, sharer: sharer);
}
