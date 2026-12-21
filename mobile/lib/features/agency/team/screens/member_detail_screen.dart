import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import '../widgets/member_actions.dart';
import '../widgets/member_presentation.dart';

class const MemberDetailScreen({super.key, required final String memberId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamViewModel>();
    return SubPageScaffold(
      title: 'Membre',
      fallbackRoute: RouteName.agencyTeam,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<TeamRoster>(
          skeleton: SkeletonKind.detail,
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, roster) => switch (roster.byId(memberId)) {
            final member? => _Detail(member: member),
            null => const StateMessage(
              icon: Icons.person_off_outlined,
              title: 'Membre introuvable',
              message:
                  'Ce membre ne fait plus partie de l’équipe. Il a peut-être '
                  'été retiré.',
            ),
          },
        ),
      ),
    );
  }
}

class const _Detail({required final TeamMember member}) extends StatefulWidget {
  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState() extends State<_Detail> {
  String? _failure;

  void _report(String? failure) => setState(() => _failure = failure);

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final theme = Theme.of(context);
    final p = context.palette;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        Text(member.displayName, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(
          member.email,
          style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_failure case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        InfoCard(
          child: RuledColumn(
            children: [
              KeyValueRow(label: 'Rôle', value: member.role.label),
              KeyValueRow(
                label: 'Statut',
                value: member.status.label,
                tone: member.status.tone,
              ),
              KeyValueRow(
                label: 'Double authentification',
                value: member.twoFactor.capitalized,
                tone: member.twoFactor.tone,
              ),
              KeyValueRow(
                label: 'Accès',
                value: member.wholeAgency
                    ? 'Toute l’agence'
                    : 'Biens sélectionnés',
              ),
              if (member.jobTitle case final job?)
                KeyValueRow(label: 'Poste', value: job),
              if (member.civility case final civility?)
                KeyValueRow(label: 'Civilité', value: civility.label),
              KeyValueRow(
                label: 'Dernière connexion',
                value: member.lastLoginAt == null
                    ? 'Jamais'
                    : Formatters.dateTime(member.lastLoginAt!.toLocal()),
              ),
              if (member.invitedAt case final invited?)
                KeyValueRow(
                  label: 'Invité le',
                  value: Formatters.dateLong(invited.toLocal()),
                ),
              if (member.joinedAt case final joined?)
                KeyValueRow(
                  label: 'Membre depuis le',
                  value: Formatters.dateLong(joined.toLocal()),
                ),
            ],
          ),
        ),
        if (member.message case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          const SectionLabel(title: 'Message d’invitation'),
          Text(message, style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: AppSpacing.section),
        MemberActions(member: member, onFailure: _report),
      ],
    );
  }
}
