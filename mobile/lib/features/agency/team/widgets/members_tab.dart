import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/skeleton.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import 'member_presentation.dart';
import 'member_row.dart';
import 'team_sheets.dart';

class const MembersTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamViewModel>();
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: AsyncBody<TeamRoster>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (roster) => roster.members.isEmpty,
        emptyMessage: 'Aucun membre dans cette équipe.',
        builder: (context, roster) => _Members(roster: roster),
      ),
    );
  }
}

class const _Members({required final TeamRoster roster})
    extends StatelessWidget {
  Future<void> _open(
    BuildContext context,
    TeamViewModel viewModel,
    String id,
  ) async {
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyMember,
      arguments: ResourceArgs(id),
    );
    await viewModel.load();
  }

  Future<void> _editProfile(
    BuildContext context,
    TeamViewModel viewModel,
    TeamMember self,
  ) async {
    final saved = await showProfileSheet(context, viewModel, self);
    if (saved && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profil enregistré.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TeamViewModel>();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final visible = viewModel.visibleMembers;
    final self = roster.self;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (self != null) ...[
          const SectionLabel(title: 'Mon profil'),
          RuledGroup(
            children: [
              RegisterRow(
                icon: Icons.badge_outlined,
                title: 'Mon profil dans l’agence',
                subtitle: [
                  if (self.civility case final civility?) civility.label,
                  self.fullName,
                  if (self.jobTitle case final job?) '· $job',
                ].join(' '),
                onTap: () => _editProfile(context, viewModel, self),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
        ],
        const SectionLabel(title: 'Membres'),
        Text(_seats(roster), style: muted),
        if (roster.twoFactorRequired) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'La double authentification est exigée pour tous les membres.',
            style: muted,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _Filters(viewModel: viewModel),
        const SizedBox(height: AppSpacing.md),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text(
              'Aucun membre ne correspond à ce filtre.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        for (var i = 0; i < visible.length; i++)
          RuledItem(
            position: RuledPosition.of(i, visible.length),
            child: MemberRow(
              member: visible[i],
              onTap: () => _open(context, viewModel, visible[i].id),
            ),
          ),
      ],
    );
  }

  static String _seats(TeamRoster roster) {
    final members = plural(roster.members.length, 'membre', 'membres');
    final limit = roster.seatLimit;
    return limit == null
        ? '$members · sièges illimités'
        : '$members · ${plural(limit, 'siège', 'sièges')} dans votre formule';
  }
}

class const _Filters({required final TeamViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChipRow(
    children: [
      AppChoiceChip(
        label: 'Tous',
        selected: viewModel.filter == null,
        onSelected: () => viewModel.setFilter(null),
      ),
      for (final status in MemberStatus.values)
        AppChoiceChip(
          label: _label(status),
          selected: viewModel.filter == status,
          onSelected: () => viewModel.setFilter(status),
        ),
    ],
  );

  static String _label(MemberStatus status) => switch (status) {
    MemberStatus.invited => 'Invités',
    MemberStatus.active => 'Actifs',
    MemberStatus.disabled => 'Désactivés',
  };
}
