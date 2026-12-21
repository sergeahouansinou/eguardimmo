import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../models/register_contact.dart';
import '../models/register_document.dart';
import '../models/register_insurance.dart';
import '../models/register_notice.dart';
import '../viewmodels/register_viewmodels.dart';
import 'register_detail_sheet.dart';
import 'register_insurance_summary.dart';
import 'register_paged_list.dart';
import 'register_rows.dart';

class const _ArchiveToggle({
  required final bool archived,
  required final String activeLabel,
  required final String archivedLabel,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screenGutter,
      AppSpacing.md,
      AppSpacing.screenGutter,
      0,
    ),
    child: Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        AppChoiceChip(
          label: activeLabel,
          selected: !archived,
          onSelected: () => onChanged(false),
        ),
        AppChoiceChip(
          label: archivedLabel,
          selected: archived,
          onSelected: () => onChanged(true),
        ),
      ],
    ),
  );
}

class const RegisterContactsView({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RegisterContactsViewModel>();
    return RegisterPagedList<RegisterContact>(
      viewModel: viewModel,
      controller: context.read<ListDisplayController<RegisterContact>>(),
      emptyMessage: viewModel.archived
          ? 'Aucun contact archivé.'
          : 'Aucun contact dans l’annuaire de l’agence.',
      header: [
        _ArchiveToggle(
          archived: viewModel.archived,
          activeLabel: 'Actifs',
          archivedLabel: 'Archivés',
          onChanged: (archived) => viewModel.showArchived(archived: archived),
        ),
      ],
      itemBuilder: (context, item, mode) => contactRow(
        context,
        item,
        mode,
        () => showContactDetail(context, item),
      ),
    );
  }
}

class const RegisterInsurancesView({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RegisterInsurancesViewModel>();
    final summary = context.watch<RegisterInsuranceSummaryViewModel>();
    return RegisterPagedList<RegisterInsurance>(
      viewModel: viewModel,
      controller: context.read<ListDisplayController<RegisterInsurance>>(),
      emptyMessage: 'Aucun bail en cours à suivre : l’assurance habitation ne concerne que les logements loués.',
      header: [
        if (viewModel.state is! Failed<List<RegisterInsurance>>)
          RegisterInsuranceSummaryStrip(summary: summary),
      ],
      itemBuilder: (context, item, mode) => insuranceRow(
        context,
        item,
        mode,
        () => showInsuranceDetail(context, item),
      ),
    );
  }
}

class const RegisterNoticesView({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RegisterNoticesViewModel>();
    return RegisterPagedList<RegisterNotice>(
      viewModel: viewModel,
      controller: context.read<ListDisplayController<RegisterNotice>>(),
      emptyMessage: 'Aucun préavis de congé enregistré.',
      itemBuilder: (context, item, mode) =>
          noticeRow(context, item, mode, () => showNoticeDetail(context, item)),
    );
  }
}

class const RegisterDocumentsView({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RegisterDocumentsViewModel>();
    return RegisterPagedList<RegisterDocument>(
      viewModel: viewModel,
      controller: context.read<ListDisplayController<RegisterDocument>>(),
      emptyMessage: viewModel.archived
          ? 'Aucun document archivé.'
          : 'Aucun document dans la bibliothèque de l’agence.',
      header: [
        _ArchiveToggle(
          archived: viewModel.archived,
          activeLabel: 'Actifs',
          archivedLabel: 'Archivés',
          onChanged: (archived) => viewModel.showArchived(archived: archived),
        ),
      ],
      itemBuilder: (context, item, mode) => documentRow(
        context,
        item,
        mode,
        () => showDocumentDetail(context, item),
      ),
    );
  }
}
