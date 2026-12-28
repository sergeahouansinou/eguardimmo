import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/utils/api_error_text.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../account/widgets/account_scroll.dart';
import '../../account/widgets/planche_session_gate.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../models/received_invitation.dart';
import '../viewmodels/invitations_viewmodel.dart';
import '../widgets/invitation_card.dart';
import '../widgets/owner_code_sheet.dart';
import '../widgets/two_factor_reminder.dart';

/// Maquette 33 : « Mes invitations ».
class const InvitationsScreen({super.key}) extends StatelessWidget {
  static const title = 'Mes invitations';

  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: title,
      signedOutMessage: 'Connectez-vous pour voir vos invitations.',
      builder: (context, _) => const _InvitationsView(),
    );
  }
}

class const _InvitationsView() extends StatelessWidget {
  static String _accepted(InvitationKind kind) => switch (kind) {
    InvitationKind.team => 'Invitation acceptée ! Sélectionnez l’agence dans vos espaces de travail.',
    InvitationKind.owner =>
      'Invitation acceptée ! Votre espace propriétaire est prêt.',
    InvitationKind.tenant =>
      'Invitation acceptée ! Votre espace locataire est prêt.',
  };

  /// Message pour la personne ; la liste est rechargée quand elle ne reflète
  /// plus le serveur (invitation déjà traitée ou expirée entre-temps).
  String _failure(InvitationsViewModel viewModel, ApiException error) {
    if (error.isNotFound || error.isConflict) unawaited(viewModel.load());
    return ApiErrorText.of(error);
  }

  Future<void> _accept(
    BuildContext context,
    InvitationsViewModel viewModel,
    ReceivedInvitation invitation,
  ) async {
    final profiles = context.read<ProfilesViewModel>();
    Future<String?> run(String? code) async {
      try {
        final result = await viewModel.accept(invitation, code: code);
        unawaited(profiles.load());
        if (context.mounted) showPlancheToast(context, _accepted(result.kind));
        return null;
      } on ApiException catch (error) {
        return _failure(viewModel, error);
      }
    }

    if (invitation.kind == InvitationKind.owner) {
      await showOwnerCodeSheet(
        context,
        organizationName: invitation.organizationName,
        submit: run,
      );
      return;
    }
    final failure = await run(null);
    if (failure != null && context.mounted) {
      showPlancheToast(context, failure, warning: true);
    }
  }

  Future<void> _refuse(
    BuildContext context,
    InvitationsViewModel viewModel,
    ReceivedInvitation invitation,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: 'Refuser l’invitation ?',
      message:
          'L’invitation de ${invitation.organizationName} sera refusée. '
          'Il faudra qu’elle vous en envoie une nouvelle pour rejoindre cet '
          'espace.',
      confirmLabel: 'Oui, refuser',
      keepLabel: 'Conserver',
    );
    if (!confirmed || !context.mounted) return;
    await _remove(
      context,
      viewModel,
      () => viewModel.refuse(invitation),
      'Invitation refusée.',
    );
  }

  Future<void> _remove(
    BuildContext context,
    InvitationsViewModel viewModel,
    Future<void> Function() write,
    String done,
  ) async {
    try {
      await write();
      if (context.mounted) showPlancheToast(context, done);
    } on ApiException catch (error) {
      final message = _failure(viewModel, error);
      if (context.mounted) showPlancheToast(context, message, warning: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InvitationsViewModel>();
    final now = context.read<AppClock>().now();
    return PlancheScaffold(
      title: InvitationsScreen.title,
      body: PlancheLoadBody<InvitationList>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (data) => data.isEmpty,
        emptyBuilder: (_) => _Empty(onReload: viewModel.load),
        builder: (context, data) => AccountScroll(
          onRefresh: viewModel.load,
          children: [
            if (data.needsTwoFactor) const TwoFactorReminder(),
            PlancheList(
              children: [
                for (final invitation in data.invitations)
                  InvitationCard(
                    key: ValueKey(invitation.id),
                    invitation: invitation,
                    now: now,
                    busy: viewModel.isBusy(invitation.id),
                    onAccept: () => _accept(context, viewModel, invitation),
                    onRefuse: () => _refuse(context, viewModel, invitation),
                    onDismiss: () => _remove(
                      context,
                      viewModel,
                      () => viewModel.dismiss(invitation),
                      'Invitation masquée.',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _Empty({required final Future<void> Function() onReload})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            const PlancheEmpty(
              icon: PlancheIcons.house,
              title: 'Aucune invitation en attente',
              message: 'Les invitations reçues par e-mail apparaissent ici.',
            ),
            PlancheGhostButton(
              label: 'Actualiser',
              icon: PlancheIcons.arrowCounterclockwise,
              onPressed: onReload,
            ),
          ],
        ),
      ),
    );
  }
}
