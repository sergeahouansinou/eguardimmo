import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/register_row.dart';
import '../../../core/widgets/ruled.dart';
import '../models/messaging_scope.dart';
import '../models/team_recipient.dart';
import '../viewmodels/new_staff_thread_viewmodel.dart';

/// Choix du destinataire d'un nouveau fil : recherche d'une fiche (locataire
/// ou mandant) puis bail, ou liste de l'équipe.
class const RecipientPicker({
  super.key,
  required final NewStaffThreadViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (viewModel.kind == ThreadKind.internal) {
      return _TeamList(viewModel: viewModel);
    }
    if (viewModel.recipient != null) return _Chosen(viewModel: viewModel);
    return _Search(viewModel: viewModel);
  }
}

class const _Search({required final NewStaffThreadViewModel viewModel})
    extends StatefulWidget {
  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState() extends State<_Search> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final owner = viewModel.kind == ThreadKind.owner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          textInputAction: TextInputAction.search,
          onSubmitted: viewModel.search,
          decoration: InputDecoration(
            hintText: owner
                ? 'Rechercher un propriétaire, ex. SCI Les Palmiers'
                : 'Rechercher un locataire, ex. Awa Kpossou',
            suffixIcon: AppIconButton(
              icon: Icons.search_rounded,
              tooltip: 'Rechercher un destinataire',
              onPressed: () => viewModel.search(_controller.text),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (viewModel.resultsError case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Réessayer',
            style: AppButtonStyle.outline,
            onPressed: () => viewModel.search(viewModel.query),
          ),
        ] else if (viewModel.loadingResults)
          const _Loading()
        else if (viewModel.results.isEmpty)
          Text(
            owner
                ? 'Aucun propriétaire ne correspond.'
                : 'Aucun locataire ne correspond.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.palette.textMuted),
          )
        else ...[
          for (final choice in viewModel.results) ...[
            RegisterRow(
              title: choice.name,
              subtitle: choice.detail,
              onTap: () => viewModel.choose(choice),
              semanticLabel: 'Choisir ${choice.name}',
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (viewModel.hasMore)
            AppButton(
              label: 'Afficher plus',
              style: AppButtonStyle.outline,
              loading: viewModel.loadingMore,
              onPressed: viewModel.loadMore,
            ),
        ],
      ],
    );
  }
}

class const _Chosen({required final NewStaffThreadViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final recipient = viewModel.recipient!;
    final tenant = viewModel.kind == ThreadKind.tenant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RuledColumn(
          children: [
            KeyValueRow(label: 'À', value: recipient.name),
            if (recipient.mandateReference case final reference? when !tenant)
              KeyValueRow(label: 'Mandat', value: reference),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: 'Changer de destinataire',
            style: AppButtonStyle.ghost,
            onPressed: viewModel.clearRecipient,
          ),
        ),
        if (tenant) _Leases(viewModel: viewModel),
      ],
    );
  }
}

class const _Leases({required final NewStaffThreadViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (viewModel.loadingLeases) return const _Loading();
    if (viewModel.leaseError case final message?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Réessayer',
            style: AppButtonStyle.outline,
            onPressed: viewModel.loadLeases,
          ),
        ],
      );
    }
    final leases = viewModel.leases;
    if (leases.isEmpty) {
      return const InlineMessage(
        message: 'Ce locataire n’a aucun bail : un message locataire est toujours rattaché à un bail.',
      );
    }
    if (leases.length == 1) {
      return KeyValueRow(label: 'Bail', value: leases.first.label);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Bail concerné'),
        for (final lease in leases) ...[
          RegisterRow(
            title: lease.label,
            icon: viewModel.lease == lease
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_unchecked_rounded,
            onTap: () => viewModel.chooseLease(lease),
            semanticLabel: 'Bail ${lease.label}',
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class const _TeamList({required final NewStaffThreadViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (viewModel.resultsError case final message?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Réessayer',
            style: AppButtonStyle.outline,
            onPressed: viewModel.start,
          ),
        ],
      );
    }
    if (viewModel.loadingResults) return const _Loading();
    final team = viewModel.team;
    if (team.isEmpty) {
      return const InlineMessage(
        message: 'Aucun autre membre dans l’équipe : invitez un collègue depuis la rubrique Équipe.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final TeamRecipient member in team) ...[
          RegisterRow(
            title: member.name,
            subtitle: member.roleLabel,
            icon: viewModel.colleague == member
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_unchecked_rounded,
            onTap: () => viewModel.chooseColleague(member),
            semanticLabel: 'Écrire à ${member.name}',
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class const _Loading() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(AppSpacing.lg),
    child: Center(child: CircularProgressIndicator()),
  );
}
