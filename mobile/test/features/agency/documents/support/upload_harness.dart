import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/documents/models/subject_option.dart';
import 'package:eguardimmo/features/agency/documents/screens/document_upload_screen.dart';
import 'package:eguardimmo/features/agency/documents/services/agency_documents_service.dart';
import 'package:eguardimmo/features/agency/documents/services/document_file_picker.dart';
import 'package:eguardimmo/features/agency/documents/services/subject_search_service.dart';
import 'package:eguardimmo/features/agency/documents/viewmodels/deposit_viewmodel.dart';
import 'package:eguardimmo/features/agency/documents/viewmodels/library_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/fixtures.dart';
import 'documents_api.dart';

class UploadRig({
  required final FakeApiClient api,
  required final DocumentsApi server,
  required final NavigatorState navigator,
  required final DepositViewModel viewModel,
  required final Future<Object?> result,
}) {}

/// L'écran de dépôt seul, posé sur une route de base : un sélecteur de
/// fichiers simulé remplace celui du système.
Future<UploadRig> pumpUpload(
  WidgetTester tester, {
  DocumentsApi? server,
  PlatformPick? file,
  PhotoPicker? photoPicker,
  SubjectOption? subject,
  Size size = const Size(390, 1800),
  double textScale = 1,
  FakeApiClient? client,
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = server ?? DocumentsApi();
  final fake = client ?? FakeApiClient(api.call);
  final service = AgencyDocumentsService(fake);
  final viewModel = DepositViewModel(
    service,
    agencyOrgId,
    initialSubject: subject,
  );
  addTearDown(viewModel.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: fake),
        Provider<AppClock>.value(value: AppClock(read: () => Fixtures.today)),
        Provider<PhotoPicker>.value(value: photoPicker ?? FakePhotoPicker()),
        Provider<DocumentFilePicker>.value(
          value: DocumentFilePicker(pick: file),
        ),
        Provider<SubjectSearchService>.value(value: SubjectSearchService(fake)),
        ChangeNotifierProvider<DepositViewModel>.value(value: viewModel),
        ChangeNotifierProvider<DocumentsAccessViewModel>(
          create: (_) => DocumentsAccessViewModel(service, agencyOrgId)..load(),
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
        home: const Scaffold(body: SizedBox()),
      ),
    ),
  );
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  final result = navigator.push<Object?>(
    MaterialPageRoute<Object?>(builder: (_) => const DocumentUploadScreen()),
  );
  await tester.pumpAndSettle();
  return UploadRig(
    api: fake,
    server: api,
    navigator: navigator,
    viewModel: viewModel,
    result: result,
  );
}
