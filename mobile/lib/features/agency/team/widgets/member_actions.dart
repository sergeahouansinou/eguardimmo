import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import 'team_sheets.dart';

class const MemberActions({
  super.key,
  required final TeamMember member,
  required final ValueChanged<String?> onFailure,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final canManage =
        context.watch<TeamRightsViewModel>().state.dataOrNull?.canManageTeam ??
        false;
    final busy = context.watch<TeamViewModel>().busy;
    final viewModel = context.read<TeamViewModel>();
    final actions = _Actions(
      context: context,
      viewModel: viewModel,
      member: member,
      onFailure: onFailure,
    );
    final buttons = <Widget>[
      if (member.isSelf)
        AppButton(
          label: 'Modifier mon profil',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: busy ? null : actions.editProfile,
        ),
      if (canManage && member.canChangeRole) ...[
        AppButton(
          label: 'Changer le rôle',
          style: AppButtonStyle.outline,
          expanded: true,
          onPressed: busy ? null : actions.changeRole,
        ),
        if (member.status == MemberStatus.invited)
          AppButton(
            label: 'Renvoyer l’invitation',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: busy ? null : actions.resend,
          ),
        if (member.status == MemberStatus.active)
          AppButton(
            label: 'Désactiver l’accès',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: busy ? null : actions.deactivate,
          ),
        if (member.status == MemberStatus.disabled)
          AppButton(
            label: 'Réactiver l’accès',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: busy ? null : actions.reactivate,
          ),
        AppButton(
          label: 'Supprimer le membre',
          style: AppButtonStyle.dangerOutline,
          expanded: true,
          onPressed: busy ? null : actions.remove,
        ),
      ],
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Actions'),
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          buttons[i],
        ],
      ],
    );
  }
}

class const _Actions({
  required final BuildContext context,
  required final TeamViewModel viewModel,
  required final TeamMember member,
  required final ValueChanged<String?> onFailure,
}) {
  void _announce(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _run<T extends Object>(
    Future<T> Function() action,
    String success,
  ) async {
    onFailure(null);
    final outcome = await guardedWrite<T>(context, action);
    if (!context.mounted) return;
    switch (outcome) {
      case GuardedDone():
        _announce(success);
      case GuardedRefused(:final message):
        onFailure(message);
      case GuardedCancelled():
        break;
    }
  }

  Future<void> editProfile() async {
    if (await showProfileSheet(context, viewModel, member) && context.mounted) {
      _announce('Profil enregistré.');
    }
  }

  Future<void> changeRole() async {
    onFailure(null);
    if (await showRoleSheet(context, viewModel, member) && context.mounted) {
      _announce('Rôle modifié.');
    }
  }

  Future<void> resend() =>
      _run(() => viewModel.resendInvitation(member), 'Invitation renvoyée.');

  Future<void> reactivate() =>
      _run(() => viewModel.reactivate(member), 'Accès réactivé.');

  Future<void> deactivate() async {
    final confirmed = await confirmAction(
      context,
      title: 'Désactiver cet accès ?',
      message:
          '${member.fullName} ne pourra plus se connecter à l’agence tant que '
          'vous ne l’aurez pas réactivé.',
      confirmLabel: 'Désactiver',
      keepLabel: 'Annuler',
    );
    if (!confirmed || !context.mounted) return;
    await _run(() => viewModel.deactivate(member), 'Accès désactivé.');
  }

  Future<void> remove() async {
    final invited = member.status == MemberStatus.invited;
    final confirmed = await confirmAction(
      context,
      title: invited ? 'Annuler cette invitation ?' : 'Supprimer ce membre ?',
      message: invited
          ? 'L’invitation envoyée à ${member.email} est annulée.'
          : '${member.fullName} perd immédiatement l’accès à l’agence. '
                'Cette action est définitive.',
      confirmLabel: invited ? 'Annuler l’invitation' : 'Supprimer',
      keepLabel: 'Conserver',
    );
    if (!confirmed || !context.mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    onFailure(null);
    final outcome = await guardedWrite<bool>(context, () async {
      await viewModel.remove(member);
      return true;
    });
    switch (outcome) {
      case GuardedDone():
        if (messenger.mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                invited ? 'Invitation annulée.' : 'Membre supprimé.',
              ),
            ),
          );
        }
        if (!navigator.mounted) return;
        if (navigator.canPop()) {
          navigator.pop();
        } else {
          await navigator.pushReplacementNamed<Object?, Object?>(
            RouteName.agencyTeam,
          );
        }
      case GuardedRefused(:final message):
        onFailure(message);
      case GuardedCancelled():
        break;
    }
  }
}
