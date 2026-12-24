import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../tenants/models/tenant_summary.dart';
import '../../tenants/widgets/party_avatar.dart';
import '../viewmodels/tenant_search_viewmodel.dart';
import 'framed.dart';
import 'recovery_controls.dart';
import 'recovery_icons.dart';
import 'recovery_style.dart';

/// Étape 1 : choix du locataire par recherche de nom, ou rappel du locataire
/// choisi avec un bouton pour en changer.
class const TenantPicker({
  super.key,
  required final TenantSearchViewModel search,
  required final String? chosenName,
  required final ValueChanged<PartySummary> onPick,
  required final VoidCallback onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = chosenName;
    if (name != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: FramedBox(
          padding: const EdgeInsets.only(left: 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(name, style: RecoveryText.strongSmall(context)),
                ),
                AppIconButton(
                  icon: RecoveryIcons.close,
                  tooltip: 'Changer de locataire',
                  color: p.textSubtle,
                  onPressed: onClear,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ListenableBuilder(
      listenable: search,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          SearchBox(
            placeholder: 'Rechercher par prénom ou nom…',
            semanticLabel: 'Rechercher un locataire',
            initial: search.query,
            onChanged: search.search,
          ),
          if (!search.ready)
            Text(
              'Saisissez au moins ${TenantSearchViewModel.minLength} '
              'caractères.',
              style: RecoveryText.faint(context),
            )
          else
            _Results(state: search.state, onRetry: search.load, onPick: onPick),
        ],
      ),
    );
  }
}

class const _PartyRow({
  required final PartySummary party,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final subtitle = party.email ?? party.phone;
    return Semantics(
      button: true,
      container: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              spacing: 10,
              children: [
                PartyAvatar(name: party.name, size: 32),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        party.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyLarge!
                            .copyWith(fontWeight: FontWeight.w500),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RecoveryText.faint(context),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Results({
  required final LoadState<List<PartySummary>> state,
  required final VoidCallback onRetry,
  required final ValueChanged<PartySummary> onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final parties = state.dataOrNull;
    if (parties == null) {
      return switch (state) {
        Failed<List<PartySummary>>(:final message) => RefreshFailureBanner(
          message: message,
          onRetry: onRetry,
          padding: EdgeInsets.zero,
        ),
        _ => const SizedBox(
          height: 96,
          child: Skeleton(kind: SkeletonKind.compact),
        ),
      };
    }
    if (parties.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Center(
          child: Text(
            'Aucun locataire trouvé',
            style: RecoveryText.muted(context),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (state case Failed<List<PartySummary>>(:final message))
          RefreshFailureBanner(
            message: message,
            onRetry: onRetry,
            padding: EdgeInsets.zero,
          ),
        FramedRows(
          children: [
            for (final party in parties)
              _PartyRow(party: party, onTap: () => onPick(party)),
          ],
        ),
      ],
    );
  }
}
