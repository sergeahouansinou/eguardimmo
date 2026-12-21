import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';
import 'display/documents_display_specs.dart';
import 'models/deposit_models.dart';
import 'models/folder_models.dart';
import 'models/library_document.dart';
import 'screens/document_detail_screen.dart';
import 'screens/document_upload_screen.dart';
import 'screens/documents_home_screen.dart';
import 'screens/folder_screen.dart';
import 'screens/folders_screen.dart';
import 'services/agency_documents_service.dart';
import 'services/document_file_picker.dart';
import 'services/subject_search_service.dart';
import 'viewmodels/deposit_viewmodel.dart';
import 'viewmodels/document_viewmodel.dart';
import 'viewmodels/folders_viewmodel.dart';
import 'viewmodels/library_viewmodel.dart';

Widget _page({
  required List<SingleChildWidget> Function(
    AgencyDocumentsService service,
    String organization,
  )
  providers,
  required Widget child,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) {
      final service = AgencyDocumentsService(context.read<ApiClient>());
      return MultiProvider(
        key: ValueKey(organization),
        providers: [
          Provider<AgencyDocumentsService>.value(value: service),
          Provider<SubjectSearchService>(
            create: (c) => SubjectSearchService(c.read<ApiClient>()),
          ),
          Provider<DocumentFilePicker>(create: (_) => DocumentFilePicker()),
          ChangeNotifierProvider(
            create: (_) =>
                DocumentsAccessViewModel(service, organization)..load(),
          ),
          ...providers(service, organization),
        ],
        child: child,
      );
    },
  ),
);

Widget? agencyDocumentsPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyDocumentsHome => _page(
    providers: (service, organization) => [
      ChangeNotifierProvider(
        create: (_) => LibraryViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            DocumentsOverviewViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<LibraryDocument>(documentsDisplay)..load(),
      ),
    ],
    child: const DocumentsHomeScreen(),
  ),
  RouteName.agencyDocument => switch (arguments) {
    ItemArgs<LibraryDocument>(:final item) => _page(
      providers: (service, organization) => [
        ChangeNotifierProvider(
          create: (_) => DocumentViewModel(service, organization, item),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              DocumentsOverviewViewModel(service, organization)..load(),
        ),
      ],
      child: const DocumentDetailScreen(),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyDocumentUpload => _page(
    providers: (service, organization) => [
      ChangeNotifierProvider(
        create: (_) => DepositViewModel(
          service,
          organization,
          initialSubject: switch (arguments) {
            DocumentUploadArgs(:final subject) => subject,
            _ => null,
          },
        ),
      ),
    ],
    child: const DocumentUploadScreen(),
  ),
  RouteName.agencyFolders => _page(
    providers: (service, organization) => [
      ChangeNotifierProvider(
        create: (_) => FoldersViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<FolderGroup>(foldersDisplay)..load(),
      ),
    ],
    child: const FoldersScreen(),
  ),
  RouteName.agencyFolder => switch (arguments) {
    FolderArgs() => _page(
      providers: (service, organization) => [
        ChangeNotifierProvider(
          create: (_) => LibraryViewModel(
            service,
            organization,
            subject: arguments.subject,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<LibraryDocument>(folderDocumentsDisplay)
                ..load(),
        ),
      ],
      child: FolderScreen(args: arguments),
    ),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};
