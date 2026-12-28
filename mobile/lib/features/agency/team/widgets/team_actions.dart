import 'package:flutter/material.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../org_ui/ag_overlays.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';
import 'role_picker_sheet.dart';

const resendTooSoonCode = 'member_invitation_resend_too_soon';
const resendTooSoonText =
    'Cette invitation vient d’être envoyée. Patientez avant de la renvoyer.';

String refusalText(GuardedRefused refusal) =>
    refusal.code == resendTooSoonCode ? resendTooSoonText : refusal.message;

/// Ouvre un écran de l'équipe puis recharge la liste au retour : chaque écran
/// a son propre état, la liste doit refléter ses écritures.
Future<void> openTeamRoute(
  BuildContext context,
  TeamViewModel viewModel,
  String name, {
  Object? arguments,
}) async {
  await Navigator.pushNamed<Object?>(context, name, arguments: arguments);
  await viewModel.load();
}

/// Écritures de l'équipe déclenchées depuis un écran : confirmation, appel
/// serveur, puis message bref de succès ou de refus (jamais de faux succès).
class const TeamActions(
  final BuildContext context,
  final TeamViewModel viewModel,
) {
  Future<bool> _run<T extends Object>(
    Future<T> Function() action,
    String success,
  ) async {
    final outcome = await guardedWrite<T>(context, action);
    if (!context.mounted) return false;
    switch (outcome) {
      case GuardedDone():
        agToast(context, success);
        return true;
      case final GuardedRefused refusal:
        agToast(context, refusalText(refusal), warning: true);
        return false;
      case GuardedCancelled():
        return false;
    }
  }

  Future<bool> changeRole(TeamMember member) async {
    final role = await showRolePicker(context, current: member.role);
    if (role == null || role == member.role || !context.mounted) return false;
    return _run(
      () => viewModel.changeRole(member, role),
      'Rôle modifié : ${role.label}',
    );
  }

  Future<bool> remove(TeamMember member) async {
    final confirmed = await showAgConfirm(
      context,
      title: 'Attention',
      message:
          'Vous êtes sur le point de supprimer ce collaborateur de votre '
          'agence, souhaitez-vous continuer ?',
      confirmLabel: 'Oui, continuer',
      danger: true,
    );
    if (!confirmed || !context.mounted) return false;
    return _run<bool>(() async {
      await viewModel.remove(member);
      return true;
    }, 'Collaborateur retiré de l’agence');
  }

  Future<bool> cancelInvitation(TeamMember member) async {
    final confirmed = await showAgConfirm(
      context,
      title: 'Annuler l’invitation',
      message: 'Annuler l’invitation envoyée à ${member.email} ?',
      confirmLabel: 'Oui, annuler',
      cancelLabel: 'Non',
      danger: true,
    );
    if (!confirmed || !context.mounted) return false;
    return _run<bool>(() async {
      await viewModel.remove(member);
      return true;
    }, 'Invitation annulée');
  }

  Future<bool> resend(TeamMember member) async {
    final confirmed = await showAgConfirm(
      context,
      title: 'Renvoyer l’invitation',
      message: 'Renvoyer l’e-mail d’invitation à ${member.email} ?',
      confirmLabel: 'Oui, renvoyer',
      cancelLabel: 'Non',
    );
    if (!confirmed || !context.mounted) return false;
    return _run(
      () => viewModel.resendInvitation(member),
      'Invitation renvoyée',
    );
  }

  Future<bool> deactivate(TeamMember member) async {
    final confirmed = await showAgConfirm(
      context,
      title: 'Désactiver le collaborateur',
      message:
          '${member.fullName} n’aura plus accès à l’espace de l’agence. '
          'Vous pourrez réactiver cet accès.',
      confirmLabel: 'Désactiver',
      danger: true,
    );
    if (!confirmed || !context.mounted) return false;
    return _run(() => viewModel.deactivate(member), 'Collaborateur désactivé');
  }

  Future<bool> reactivate(TeamMember member) =>
      _run(() => viewModel.reactivate(member), 'Collaborateur réactivé');
}
