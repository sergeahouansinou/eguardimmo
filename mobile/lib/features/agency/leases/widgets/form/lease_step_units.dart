import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../forms/date_field.dart';
import '../../../forms/select_field.dart';
import '../../../forms/toggle_field.dart';
import '../../../shared/lookup_models.dart';
import '../../../shared/remote_picker.dart';
import '../../models/lease_draft.dart';
import '../../models/lease_enums.dart';
import '../../models/lease_regime.dart';
import '../../services/lease_errors.dart';
import '../../viewmodels/lease_form_viewmodel.dart';
import 'lease_pickers.dart';
import 'lease_text_field.dart';

class const LeaseStepUnits({
  super.key,
  required final LeaseFormViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final organization = viewModel.organization;
    final main = draft.mainUnit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        RemotePickerField<UnitOption>(
          label: 'Lot principal',
          placeholder: 'Rechercher un lot',
          valueLabel: main?.unit.title,
          errorText: viewModel.errorOf('units'),
          search: unitSearch(context, organization),
          onChanged: (option) {
            if (option != null) viewModel.setMainUnit(option.value);
          },
        ),
        _Regime(viewModel: viewModel),
        _OtherUnits(viewModel: viewModel),
        _Parties(viewModel: viewModel, role: PartyRole.tenant),
        _Parties(viewModel: viewModel, role: PartyRole.guarantor),
        _Parties(viewModel: viewModel, role: PartyRole.occupant),
      ],
    );
  }
}

class const _Regime({required final LeaseFormViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    if (draft.mainUnit == null) return const SizedBox.shrink();
    if (viewModel.regimesLoading) {
      return const Skeleton(
        kind: SkeletonKind.compact,
        label: 'Chargement des régimes',
      );
    }
    if (viewModel.jurisdictionUnsupported) {
      return const InlineMessage(message: LeaseErrors.jurisdictionUnsupported);
    }
    if (viewModel.regimesError case final message?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InlineMessage(message: message),
          TextButton(
            onPressed: viewModel.reloadRegimes,
            child: const Text('Réessayer'),
          ),
        ],
      );
    }
    final regime = draft.regime;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        SelectField<Regime>(
          label: 'Régime du bail',
          options: [
            for (final option in viewModel.regimes)
              SelectOption(value: option, label: option.label),
          ],
          value: regime == null
              ? null
              : viewModel.regimes.where((r) => r.key == regime.key).firstOrNull,
          errorText: viewModel.errorOf('regime_key'),
          onChanged: (value) {
            if (value != null) viewModel.chooseRegime(value);
          },
        ),
        if (regime != null)
          Text(
            [
              'Durée par défaut : ${regime.defaults.durationMonths} mois',
              if (regime.defaults.depositCapMonths case final cap?)
                cap == 0
                    ? 'dépôt de garantie interdit'
                    : 'dépôt de garantie : $cap mois de loyer au plus',
              'devise : ${regime.currency}',
            ].join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
      ],
    );
  }
}

class const _OtherUnits({required final LeaseFormViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final others = [
      for (final line in draft.units)
        if (!line.isMain) line,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Autres lots'),
        if (others.isNotEmpty)
          RuledGroup(
            children: [
              for (final line in others)
                RegisterRow(
                  title: line.unit.title,
                  status: TextButton(
                    onPressed: () => viewModel.update(
                      (d) => d.units = [
                        for (final unit in d.units)
                          if (unit != line) unit,
                      ],
                    ),
                    child: const Text('Retirer'),
                  ),
                ),
            ],
          ),
        ActionRow(
          alignment: WrapAlignment.start,
          children: [
            TextButton(
              onPressed: () async {
                final unit = await pickUnit(
                  context,
                  viewModel.organization,
                  title: 'Ajouter un lot',
                );
                if (unit == null) return;
                if (draft.units.any((line) => line.unit.id == unit.id)) return;
                viewModel.update(
                  (d) => d.units = [...d.units, DraftUnit(unit: unit)],
                );
              },
              child: const Text('Ajouter un lot'),
            ),
          ],
        ),
      ],
    );
  }
}

class const _Parties({
  required final LeaseFormViewModel viewModel,
  required final PartyRole role,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final lines = [
      for (var i = 0; i < draft.parties.length; i++)
        if (draft.parties[i].role == role) (i, draft.parties[i]),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        SectionLabel(title: role.plural),
        for (final (index, party) in lines)
          _PartyBlock(
            key: ValueKey('${party.party.id}|${role.key}'),
            viewModel: viewModel,
            party: party,
            index: index,
          ),
        ActionRow(
          alignment: WrapAlignment.start,
          children: [
            TextButton(
              onPressed: () async {
                final picked = await pickParty(
                  context,
                  viewModel.organization,
                  title: 'Ajouter : ${role.label.toLowerCase()}',
                );
                if (picked == null) return;
                viewModel.update(
                  (d) => d.parties = [
                    ...d.parties,
                    DraftParty(
                      party: picked,
                      role: role,
                      jointLiability: role == PartyRole.tenant,
                    ),
                  ],
                  clears: 'parties',
                );
              },
              child: Text('Ajouter : ${role.label.toLowerCase()}'),
            ),
          ],
        ),
      ],
    );
  }
}

class const _PartyBlock({
  super.key,
  required final LeaseFormViewModel viewModel,
  required final DraftParty party,
  required final int index,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    final theme = Theme.of(context);
    final tenants = draft.tenants;
    final prefix = 'parties.$index';
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: context.palette.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            ActionRow(
              children: [
                Text(party.party.name, style: theme.textTheme.labelLarge),
                TextButton(
                  onPressed: () => viewModel.update(
                    (d) => d.parties = [
                      for (final line in d.parties)
                        if (line != party) line,
                    ],
                    clears: 'parties',
                  ),
                  child: const Text('Retirer'),
                ),
              ],
            ),
            if (viewModel.errorOf('$prefix.party_id') case final message?)
              StatusPill(label: message, tone: PillTone.danger),
            if (party.role == PartyRole.tenant && tenants.length > 1)
              ToggleField(
                label: 'Solidairement responsable du loyer',
                value: party.jointLiability,
                onChanged: (value) =>
                    viewModel.update((_) => party.jointLiability = value),
              ),
            if (party.role == PartyRole.guarantor) ...[
              SelectField<String>(
                label: 'Locataire garanti',
                options: [
                  for (final tenant in tenants)
                    SelectOption(
                      value: tenant.party.id,
                      label: tenant.party.name,
                    ),
                ],
                value: party.guaranteesPartyId,
                errorText: viewModel.errorOf('$prefix.guarantees_party_id'),
                onChanged: (value) =>
                    viewModel.update((_) => party.guaranteesPartyId = value),
              ),
              LeaseTextField(
                label:
                    'Plafond de la garantie (${draft.regime?.currency ?? ''})',
                placeholder: '5000',
                initial: party.limitText,
                keyboardType: decimalKeyboard,
                errorText: viewModel.errorOf('$prefix.guarantee_limit_amount'),
                onChanged: (value) => party.limitText = value,
              ),
              DateField(
                label: 'Fin de la garantie (facultatif)',
                value: party.guaranteeEndsOn,
                clearable: true,
                errorText: viewModel.errorOf('$prefix.guarantee_ends_on'),
                onChanged: (value) =>
                    viewModel.update((_) => party.guaranteeEndsOn = value),
              ),
            ],
            if (viewModel.errorOf('$prefix.role') case final message?)
              StatusPill(label: message, tone: PillTone.danger),
          ],
        ),
      ),
    );
  }
}
