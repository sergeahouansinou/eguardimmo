import 'package:flutter/material.dart';

import '../../../../core/media/org_logo.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/organization.dart';

class const OrganizationHeader({
  super.key,
  required final Organization organization,
}) extends StatelessWidget {
  static const logoSize = 72.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        OrgLogo(
          name: organization.name,
          organization: organization.id,
          logoVersion: organization.logoVersion,
          size: logoSize,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          organization.name,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Le nom de l’agence est fixé à la création : il ne se modifie pas. La raison sociale des documents se règle plus bas.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
      ],
    );
  }
}
