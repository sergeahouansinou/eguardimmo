import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/supplier_party.dart';
import '../services/supplier_parties_service.dart';
import '../viewmodels/party_search_viewmodel.dart';

/// Recherche et choix d'un contact de l'annuaire.
class const ExistingPartyPicker({
  super.key,
  required final PartyHit? selected,
  required final ValueChanged<PartyHit> onSelect,
}) extends StatefulWidget {
  @override
  State<ExistingPartyPicker> createState() => _ExistingPartyPickerState();
}

class _ExistingPartyPickerState() extends State<ExistingPartyPicker> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(
      () => context.read<PartySearchViewModel>().search(_query.text),
    );
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PartySearchViewModel>();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        AppTextField(
          label: 'Rechercher un contact',
          placeholder: 'Nom, société (2 caractères minimum)',
          controller: _query,
        ),
        if (!viewModel.ready)
          Text(
            'Saisissez au moins ${SupplierPartiesService.minQueryLength} '
            'caractères pour chercher dans l’annuaire.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
        if (viewModel.ready)
          _Outcome(
            viewModel: viewModel,
            selected: widget.selected,
            onSelect: widget.onSelect,
          ),
        if (widget.selected case final picked?)
          InlineMessage(
            message:
                'Contact choisi : ${picked.name}. Identité et coordonnées '
                'proviennent de l’annuaire ; modifiez-les depuis la fiche du '
                'contact.',
            tone: PillTone.success,
          ),
      ],
    );
  }
}

class const _Outcome({
  required final PartySearchViewModel viewModel,
  required final PartyHit? selected,
  required final ValueChanged<PartyHit> onSelect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final results = viewModel.state.dataOrNull;
    if (results == null) {
      return switch (viewModel.state) {
        Failed<PartyResults>(:final message) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InlineMessage(message: message),
            AppButton(
              label: 'Réessayer',
              style: AppButtonStyle.ghost,
              onPressed: viewModel.load,
            ),
          ],
        ),
        _ => const LinearProgressIndicator(minHeight: 3),
      };
    }
    if (results.hits.isEmpty) {
      return Text(
        'Aucun contact ne correspond à cette recherche.',
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }
    return _Results(
      results: results,
      viewModel: viewModel,
      selected: selected,
      onSelect: onSelect,
    );
  }
}

class const _Results({
  required final PartyResults results,
  required final PartySearchViewModel viewModel,
  required final PartyHit? selected,
  required final ValueChanged<PartyHit> onSelect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        RuledGroup(
          children: [
            for (final hit in results.hits)
              InfoCard(
                onTap: () => onSelect(hit),
                semanticLabel: hit.name,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(hit.name, style: theme.textTheme.labelLarge),
                          Text(
                            hit.detail,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: context.palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hit.id == selected?.id)
                      Icon(
                        Icons.check_rounded,
                        color: context.palette.link,
                        size: AppSpacing.icon,
                      ),
                  ],
                ),
              ),
          ],
        ),
        if (viewModel.moreError case final message?)
          InlineMessage(message: message),
        if (results.hasMore)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Afficher plus',
              style: AppButtonStyle.ghost,
              loading: viewModel.loadingMore,
              onPressed: viewModel.showMore,
            ),
          ),
      ],
    );
  }
}
