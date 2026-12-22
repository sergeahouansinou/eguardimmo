import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../../../core/utils/formatters.dart';
import '../../../../../../../core/widgets/inline_message.dart';
import '../../../../../../../core/widgets/ruled.dart';
import '../../models/regularization_lookup.dart';
import '../../viewmodels/regularization_form_viewmodel.dart';
import '../shared/reg_error.dart';
import '../shared/reg_section_title.dart';
import '../shared/regularization_icons.dart';

/// Étape 2 : bail du locataire retenu.
class const LeaseStep({
  super.key,
  required final RegularizationFormViewModel viewModel,
  required final bool showErrors,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tenant = viewModel.tenant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        const RegSectionTitle('2. Bail'),
        if (tenant == null)
          Text(
            'Sélectionnez d’abord un locataire',
            style: theme.textTheme.bodySmall,
          )
        else if (viewModel.loadingLeases)
          const Center(child: CircularProgressIndicator())
        else if (viewModel.leaseError case final message?)
          InlineMessage(message: message)
        else if (viewModel.leases.isEmpty)
          Text('Aucun bail pour ce locataire', style: theme.textTheme.bodySmall)
        else
          RuledGroup(
            children: [
              for (final lease in viewModel.leases)
                _LeaseTile(
                  lease: lease,
                  selected: viewModel.lease?.id == lease.id,
                  onTap: () => viewModel.toggleLease(lease),
                ),
            ],
          ),
        if (showErrors && viewModel.leaseMissing != null)
          RegError(viewModel.leaseMissing!),
        if (showErrors &&
            viewModel.lease != null &&
            viewModel.lease!.propertyId == null)
          const RegError(
            'Ce bail n’a pas de bien principal : il ne peut pas être régularisé.',
          ),
      ],
    );
  }
}

class const _LeaseTile({
  required final LeaseChoice lease,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final since = 'depuis le ${Formatters.dateLong(lease.since)}';
    final sub = lease.endsOn == null
        ? since
        : '$since, jusqu’au ${Formatters.dateLong(lease.endsOn!)}';
    return Semantics(
      button: true,
      selected: selected,
      label: '${lease.label ?? lease.reference}, $sub',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.control + 12),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg - 2,
              vertical: AppSpacing.sm + 2,
            ),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Icon(
                  selected ? RegIcons.checkCircle : RegIcons.ring,
                  size: 20,
                  color: p.primary,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lease.label ?? lease.reference,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        'Bail ${lease.reference} · $sub',
                        style: theme.textTheme.labelSmall,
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
