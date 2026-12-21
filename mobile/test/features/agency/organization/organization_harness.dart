import 'package:eguardimmo/core/media/media_repository.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/organization/screens/organization_screen.dart';
import 'package:eguardimmo/features/agency/organization/services/organization_service.dart';
import 'package:eguardimmo/features/agency/organization/viewmodels/organization_viewmodel.dart';
import 'package:eguardimmo/features/profiles/services/profiles_service.dart';
import 'package:eguardimmo/features/profiles/viewmodels/profiles_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';

const orgId = '0193d2a0-0000-7000-8000-0000000000aa';
const logoVersion = '0198a1b2-0000-7000-8000-0000000000f1';
const base = '/org/$orgId';

/// Faux serveur de l'organisation : chaque route répond avec la réponse
/// réelle capturée (test/fixtures/api/organization), modifiable par test.
class OrgBackend({
  var String organization = 'organization',
  var String roles = 'roles_owner',
  var String? legal = 'legal_identity',
  var Object? Function(RecordedCall call)? onWrite,
}) {
  Object? handle(RecordedCall call) {
    final write = onWrite?.call(call);
    if (write != null) return write;
    switch ((call.method, call.path)) {
      case ('GET', base):
        return apiFixture('organization/$organization');
      case ('GET', '$base/roles'):
        return apiFixture('organization/$roles');
      case ('GET', '$base/legal-identity'):
        return legal == null
            ? apiProblem(
                'organization/problem_legal_identity_not_found',
                status: 404,
              )
            : apiFixture('organization/$legal');
      case ('PUT', '$base/legal-identity'):
        return apiFixture('organization/legal_identity');
      case ('GET', '/me/profiles'):
        return Fixtures.profiles([
          Fixtures.organizationProfile(kind: 'agency'),
        ]);
      case ('DOWNLOAD', _):
        return tinyPng;
    }
    return null;
  }
}

class OrgApp({
  required final FakeApiClient api,
  required final OrgBackend backend,
});

Future<OrgApp> pumpOrganization(
  WidgetTester tester, {
  OrgBackend? backend,
  Size size = const Size(390, 2600),
  double textScale = 1,
  PhotoPicker? photoPicker,
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final server = backend ?? OrgBackend();
  final api = FakeApiClient(server.handle);
  final repository = MediaRepository(api, MemoryMediaCache())..bind('user-1');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<MediaRepository>.value(value: repository),
        Provider<PhotoPicker>.value(value: photoPicker ?? FakePhotoPicker()),
        Provider<OrganizationService>.value(value: OrganizationService(api)),
        ChangeNotifierProvider<ProfilesViewModel>(
          lazy: false,
          create: (_) => ProfilesViewModel(ProfilesService(api))..load(),
        ),
        ChangeNotifierProvider<OrganizationViewModel>(
          create: (context) =>
              OrganizationViewModel(context.read<OrganizationService>(), orgId)
                ..load(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const OrganizationScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return OrgApp(api: api, backend: server);
}

Finder field(int index) => find.byType(TextFormField).at(index);
