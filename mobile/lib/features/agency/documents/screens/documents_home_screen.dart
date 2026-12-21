import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../models/deposit_models.dart';
import '../models/library_document.dart';
import '../viewmodels/library_viewmodel.dart';
import '../widgets/documents_notices.dart';
import '../widgets/library_list.dart';

class const DocumentsHomeScreen({super.key}) extends StatelessWidget {
  Future<void> _deposit(BuildContext context) async {
    final library = context.read<LibraryViewModel>();
    final overview = context.read<DocumentsOverviewViewModel>();
    final done = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyDocumentUpload,
      arguments: const DocumentUploadArgs(),
    );
    if (done == true) {
      await Future.wait([library.load(), overview.load()]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryViewModel>();
    final overview = context.watch<DocumentsOverviewViewModel>();
    final access = context.watch<DocumentsAccessViewModel>();
    final display = context.read<ListDisplayController<LibraryDocument>>();
    final counts = overview.state.dataOrNull;
    final canWrite = access.state.dataOrNull?.write ?? false;
    return SubPageScaffold(
      title: 'Documents',
      fallbackRoute: RouteName.agencyHome,
      footer: canWrite
          ? AppButton(
              label: 'Déposer une pièce',
              expanded: true,
              onPressed: () => _deposit(context),
            )
          : null,
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UnderlineTabs(
            labels: [
              counts == null ? 'Actifs' : 'Actifs · ${counts.active}',
              counts == null ? 'Archivés' : 'Archivés · ${counts.archived}',
            ],
            selectedIndex: library.archived ? 1 : 0,
            onChanged: (index) => library.showArchived(index == 1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenGutter,
              vertical: AppSpacing.xs,
            ),
            child: ActionRow(
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.agencyFolders,
                  ),
                  icon: const Icon(
                    Icons.folder_copy_outlined,
                    size: AppSpacing.icon,
                  ),
                  label: const Text('Dossiers'),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.agencyCompliance,
                  ),
                  icon: const Icon(
                    Icons.verified_outlined,
                    size: AppSpacing.icon,
                  ),
                  label: const Text('Conformité et diagnostics'),
                ),
              ],
            ),
          ),
          DocumentsNotices(
            access: access.state,
            onRetryAccess: access.load,
            overview: overview.state,
            onRetryOverview: overview.load,
          ),
        ],
      ),
      body: LibraryList(
        viewModel: library,
        display: display,
        overview: counts,
        onReturned: () => Future.wait([library.load(), overview.load()]),
        emptyMessage: library.archived
            ? 'Aucun document archivé.'
            : 'Aucun document pour le moment.',
      ),
    );
  }
}
