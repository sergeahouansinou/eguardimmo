import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/folder_models.dart';
import '../services/subject_search_service.dart';
import '../viewmodels/folders_viewmodel.dart';
import '../widgets/folder_row.dart';
import '../widgets/subject_picker_sheet.dart';

class const FoldersScreen({super.key}) extends StatelessWidget {
  void _open(BuildContext context, FolderArgs args) =>
      Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyFolder,
        arguments: args,
      );

  Future<void> _openAny(
    BuildContext context,
    FoldersViewModel viewModel,
  ) async {
    final picked = await showSubjectPicker(
      context,
      service: context.read<SubjectSearchService>(),
      organization: viewModel.organization,
      types: SubjectSearchService.searchable,
    );
    if (picked == null || !context.mounted) return;
    _open(context, FolderArgs(subject: picked.subject, label: picked.label));
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<FoldersViewModel>();
    final display = context.read<ListDisplayController<FolderGroup>>();
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Dossiers',
      fallbackRoute: RouteName.agencyDocumentsHome,
      action: AppIconButton(
        icon: Icons.create_new_folder_outlined,
        tooltip: 'Ouvrir un dossier',
        onPressed: () => _openAny(context, viewModel),
      ),
      body: DisplayListView<FolderGroup>(
        controller: display,
        state: viewModel.state.map((data) => data.groups),
        onRefresh: viewModel.load,
        emptyMessage: 'Aucun dossier pour le moment. Déposez une pièce rattachée à un lot, un bail, un locataire ou un mandat, ou ouvrez un dossier vide.',
        noMatchMessage: 'Aucun dossier ne correspond à ces critères.',
        header: [if (data != null) ..._notices(data)],
        itemBuilder: (context, group, mode) => FolderRow(
          group: group,
          mode: mode,
          onTap: () => _open(
            context,
            FolderArgs(subject: group.subject, label: group.label),
          ),
        ),
      ),
    );
  }

  List<Widget> _notices(FoldersData data) => [
    if (data.truncated)
      InlineMessage(
        message:
            'Liste partielle : les dossiers portent sur les ${data.total} documents les plus récents.',
        tone: PillTone.warning,
      ),
    if (!data.labelsAvailable)
      const InlineMessage(
        message: 'Les noms des dossiers sont momentanément indisponibles. Tirez pour actualiser.',
        tone: PillTone.warning,
      ),
    if (data.unattached > 0)
      InlineMessage(
        message:
            '${data.unattached} document${data.unattached > 1 ? 's' : ''} sans rattachement : ${data.unattached > 1 ? 'ils sont' : 'il est'} dans la bibliothèque, hors dossier.',
        tone: PillTone.info,
      ),
  ];
}
