import 'dart:typed_data';

import 'package:eguardimmo/core/documents/pdf_renderer.dart';
import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/media/media_repository.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/compliance/compliance_providers.dart';
import 'package:eguardimmo/features/agency/compliance/models/attachment.dart';
import 'package:eguardimmo/features/agency/compliance/models/compliance_args.dart';
import 'package:eguardimmo/features/agency/compliance/screens/certificate_detail_screen.dart';
import 'package:eguardimmo/features/agency/compliance/screens/certificate_form_screen.dart';
import 'package:eguardimmo/features/agency/compliance/screens/compliance_screen.dart';
import 'package:eguardimmo/features/agency/compliance/services/attachment_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'compliance_api.dart';

final clock = DateTime(2026, 12, 21, 9);

class SilentPdfRenderer() extends PdfRenderer {
  @override
  Future<PdfFile> open(Uint8List bytes) async => const PdfFile(
    path: '/fake.pdf',
    pageCount: 1,
    pageSizes: [Size(595, 842)],
  );

  @override
  Future<Uint8List> renderPage(
    PdfFile pdf,
    int page, {
    required int width,
  }) async => tinyPng;

  @override
  Future<void> close(PdfFile pdf) async {}
}

class FakeAttachmentPicker([var Attachment? next, var Exception? failure])
    implements AttachmentFilePicker {
  int picks = 0;

  @override
  Future<Attachment?> pick() async {
    picks++;
    if (failure case final error?) throw error;
    return next;
  }
}

class Rig({
  required final FakeApiClient api,
  required final ComplianceApi server,
  required final FakePhotoPicker photos,
  required final FakeAttachmentPicker files,
  required final GlobalKey<NavigatorState> navigator,
}) {
  Object? get currentArguments {
    Object? arguments;
    navigator.currentState!.popUntil((route) {
      arguments = route.settings.arguments;
      return true;
    });
    return arguments;
  }

  String? get currentRoute {
    String? name;
    navigator.currentState!.popUntil((route) {
      name = route.settings.name;
      return true;
    });
    return name;
  }
}

Widget? _page(String? name, Object? arguments) {
  final organization = agencyOrgId;
  return switch (name) {
    RouteName.agencyCompliance => MultiProvider(
      providers: complianceBoardProviders(organization),
      child: const ComplianceScreen(),
    ),
    RouteName.agencyCertificate when arguments is ResourceArgs => MultiProvider(
      key: ValueKey(arguments.id),
      providers: certificateDetailProviders(organization, arguments.id),
      child: const CertificateDetailScreen(),
    ),
    RouteName.agencyCertificateNew => MultiProvider(
      providers: certificateFormProviders(
        organization,
        renewingId: arguments is ResourceArgs ? arguments.id : null,
        preset: arguments is NewCertificateArgs ? arguments : null,
      ),
      child: const CertificateFormScreen(),
    ),
    final other? => Scaffold(body: Text('page:$other')),
    _ => null,
  };
}

/// Les trois écrans de conformité sous un navigateur nommé, sans la garde de
/// profil (couverte par le test de routage) : le sélecteur de fichiers et la
/// caméra sont simulés.
Future<Rig> pumpCompliance(
  WidgetTester tester, {
  String route = RouteName.agencyCompliance,
  Object? arguments,
  ComplianceApi? server,
  Size size = const Size(390, 1800),
  double textScale = 1,
  Attachment? file,
  PickedPhoto? photo,
  Exception? fileFailure,
  Map<String, Object> preferences = const {},
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = server ?? ComplianceApi();
  final fake = FakeApiClient(api.call);
  final photos = FakePhotoPicker(photo);
  final files = FakeAttachmentPicker(file, fileFailure);
  attachmentFilePicker = files;
  addTearDown(() => attachmentFilePicker = const SystemAttachmentPicker());
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: fake),
        Provider<AppClock>.value(value: AppClock(read: () => clock)),
        Provider<PhotoPicker>.value(value: photos),
        Provider<PdfRenderer>.value(value: SilentPdfRenderer()),
        Provider<MediaCache>.value(value: MemoryMediaCache()),
        Provider<MediaRepository>(
          create: (c) => MediaRepository(fake, c.read<MediaCache>()),
        ),
      ],
      child: MaterialApp(
        navigatorKey: navigator,
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        initialRoute: route,
        onGenerateRoute: (settings) {
          final isInitial =
              settings.name == route && settings.arguments == null;
          final page = _page(
            settings.name,
            isInitial ? arguments : settings.arguments,
          );
          if (page == null) return null;
          return MaterialPageRoute<Object?>(
            settings: settings,
            builder: (_) => page,
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return Rig(
    api: fake,
    server: api,
    photos: photos,
    files: files,
    navigator: navigator,
  );
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder, warnIfMissed: false);
  await tester.pumpAndSettle();
}
