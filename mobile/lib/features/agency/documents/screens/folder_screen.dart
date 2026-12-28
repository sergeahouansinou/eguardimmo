import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../models/deposit_models.dart';
import '../models/folder_models.dart';
import '../models/library_document.dart';
import '../models/subject_option.dart';
import '../viewmodels/library_viewmodel.dart';
import '../widgets/library_list.dart';

/// Dossier d'un bien, d'un bail, d'un locataire ou d'un mandat : ses pièces
/// et le dépôt avec le rattachement déjà choisi.
class const FolderScreen({super.key, required final FolderArgs args})
    extends StatelessWidget {
  Future<void> _deposit(BuildContext context, LibraryViewModel library) async {
    final type = args.subject.type;
    if (type == null) return;
    final done = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyDocumentUpload,
      arguments: DocumentUploadArgs(
        subject: SubjectOption(
          type: type,
          id: args.subject.id,
          label: args.label ?? type.label,
        ),
      ),
    );
    if (done == true) await library.load();
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryViewModel>();
    final access = context.watch<DocumentsAccessViewModel>();
    final display = context.read<ListDisplayController<LibraryDocument>>();
    final canDeposit =
        (access.state.dataOrNull?.write ?? false) && args.subject.type != null;
    return SubPageScaffold(
      title: args.label ?? args.subject.typeLabel,
      fallbackRoute: RouteName.agencyFolders,
      action: canDeposit
          ? AppIconButton(
              icon: Icons.upload_file_rounded,
              tooltip: 'Déposer dans ce dossier',
              onPressed: () => _deposit(context, library),
            )
          : null,
      bottom: UnderlineTabs(
        labels: const ['Actifs', 'Archivés'],
        selectedIndex: library.archived ? 1 : 0,
        onChanged: (index) => library.showArchived(index == 1),
      ),
      body: LibraryList(
        viewModel: library,
        display: display,
        showSubject: false,
        onReturned: library.load,
        emptyMessage: library.archived
            ? 'Aucune pièce archivée dans ce dossier.'
            : 'Ce dossier ne contient aucune pièce pour le moment.',
      ),
    );
  }
}
