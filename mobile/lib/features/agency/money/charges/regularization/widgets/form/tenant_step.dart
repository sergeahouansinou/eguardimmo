import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_radius.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../../../core/utils/initials.dart';
import '../../../../../../../core/widgets/app_icon_button.dart';
import '../../../../../../../core/widgets/inline_message.dart';
import '../../../../../../../core/widgets/ruled.dart';
import '../../models/regularization_lookup.dart';
import '../../viewmodels/regularization_form_viewmodel.dart';
import '../shared/reg_section_title.dart';
import '../shared/regularization_icons.dart';

/// Étape 1 : recherche d'un locataire, puis locataire retenu.
class const TenantStep({
  super.key,
  required final RegularizationFormViewModel viewModel,
  required final TextEditingController controller,
  required final ValueChanged<String> onSearch,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final tenant = viewModel.tenant;
    final border = OutlineInputBorder(
      borderRadius: AppRadius.field,
      borderSide: BorderSide(color: p.border),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        const RegSectionTitle('1. Locataire'),
        if (tenant == null) ...[
          SizedBox(
            height: AppSpacing.control,
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onChanged: onSearch,
              style: theme.textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: 'Rechercher par prénom ou nom…',
                filled: true,
                fillColor: p.surface,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                prefixIcon: Icon(RegIcons.search, size: 18, color: p.textMuted),
                border: border,
                enabledBorder: border,
                focusedBorder: border.copyWith(
                  borderSide: BorderSide(color: p.primary),
                ),
              ),
            ),
          ),
          if (viewModel.searchError case final message?)
            InlineMessage(message: message),
          if (viewModel.results.isNotEmpty)
            RuledGroup(
              children: [
                for (final choice in viewModel.results)
                  _TenantTile(
                    choice: choice,
                    onTap: () => viewModel.pickTenant(choice),
                  ),
              ],
            )
          else if (viewModel.searched && !viewModel.searching)
            Text('Aucun locataire trouvé', style: theme.textTheme.bodySmall),
        ] else
          DecoratedBox(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: AppRadius.field,
              border: Border.all(color: p.border),
            ),
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(tenant.name, style: theme.textTheme.titleSmall),
                  ),
                  AppIconButton(
                    icon: RegIcons.close,
                    tooltip: 'Changer de locataire',
                    onPressed: viewModel.clearTenant,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class const _TenantTile({
  required final TenantChoice choice,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Semantics(
      button: true,
      label: choice.name,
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
                CircleAvatar(
                  radius: 16,
                  backgroundColor: p.primarySoft,
                  child: Text(
                    initialsOf(choice.name),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: p.onPrimarySoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        choice.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (choice.email case final email?)
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
