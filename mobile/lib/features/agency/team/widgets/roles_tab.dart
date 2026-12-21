import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/role_matrix.dart';
import '../models/team_enums.dart';
import '../viewmodels/team_viewmodel.dart';

class const RolesTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamRightsViewModel>();
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: AsyncBody<RoleMatrix>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (matrix) => matrix.domains.isEmpty,
        emptyMessage: 'Aucun droit à afficher pour le moment.',
        builder: (context, matrix) => _Matrix(matrix: matrix),
      ),
    );
  }
}

class const _Matrix({required final RoleMatrix matrix}) extends StatefulWidget {
  @override
  State<_Matrix> createState() => _MatrixState();
}

class _MatrixState() extends State<_Matrix> {
  String? _picked;

  String get _role => _picked ?? widget.matrix.currentRole;

  @override
  Widget build(BuildContext context) {
    final matrix = widget.matrix;
    final theme = Theme.of(context);
    final domains = matrix.domains;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        InlineMessage(
          message: 'Votre rôle : ${matrix.currentRoleLabel}.',
          tone: PillTone.info,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Droits du rôle', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        ChipRow(
          children: [
            for (final role in MemberRole.values)
              AppChoiceChip(
                label: role.wire == matrix.currentRole
                    ? '${role.label} · vous'
                    : role.label,
                selected: role.wire == _role,
                onSelected: () => setState(() => _picked = role.wire),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          MemberRole.tryParse(_role)?.summary ?? '',
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < domains.length; i++)
          RuledItem(
            position: RuledPosition.of(i, domains.length),
            child: RegisterRow(
              title: domains[i].label,
              status: _LevelPill(level: domains[i].levelFor(_role)),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Pour les droits avec double authentification, un code vous est '
          'demandé avant l’action.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.palette.textMuted,
          ),
        ),
      ],
    );
  }
}

class const _LevelPill({required final String level}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StatusPill(
    label: AccessLevel.labelOf(level),
    tone: switch (AccessLevel.tryParse(level)) {
      AccessLevel.none || null => PillTone.neutral,
      AccessLevel.read => PillTone.info,
      AccessLevel.prepare => PillTone.warning,
      AccessLevel.write || AccessLevel.writeTwoFactor => PillTone.success,
    },
  );
}
