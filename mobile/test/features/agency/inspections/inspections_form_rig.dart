import 'dart:async';

import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/inspections/screens/inspection_form_screen.dart';
import 'package:eguardimmo/features/agency/inspections/services/agency_inspections_service.dart';
import 'package:eguardimmo/features/agency/inspections/services/inspection_pdf_picker.dart';
import 'package:eguardimmo/features/agency/inspections/viewmodels/inspection_composer_viewmodel.dart';
import 'package:eguardimmo/features/agency/services/agency_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import 'inspections_api.dart';

class FormRig({
  required final FakeApiClient api,
  required final InspectionsApi server,
  required final InspectionComposerViewModel viewModel,
}) {}

/// L'écran de création seul, avec un sélecteur de PDF simulé.
Future<FormRig> pumpForm(
  WidgetTester tester, {
  InspectionsApi? server,
  PlatformPdfPick? pick,
  FakePhotoPicker? photoPicker,
  String? leaseId,
  Size size = const Size(390, 2200),
  double textScale = 1,
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = server ?? InspectionsApi();
  final fake = FakeApiClient(api.call);
  final viewModel = InspectionComposerViewModel(
    AgencyInspectionsService(fake),
    AgencyService(fake),
    agencyOrgId,
  );
  unawaited(viewModel.load());
  addTearDown(viewModel.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: fake),
        Provider<AppClock>.value(value: AppClock(read: () => Fixtures.today)),
        Provider<PhotoPicker>.value(value: photoPicker ?? FakePhotoPicker()),
        ChangeNotifierProvider<InspectionComposerViewModel>.value(
          value: viewModel,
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
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => Scaffold(body: Text('route:${settings.name}')),
        ),
        home: InspectionFormScreen(
          leaseId: leaseId,
          pdfPicker: InspectionPdfPicker(pick: pick),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return FormRig(api: fake, server: api, viewModel: viewModel);
}
