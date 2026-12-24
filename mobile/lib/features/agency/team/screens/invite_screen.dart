import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_dock.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_page.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_member.dart';
import '../viewmodels/invite_form.dart';
import '../viewmodels/team_viewmodel.dart';
import '../widgets/info_box.dart';
import '../widgets/invite_express.dart';
import '../widgets/invite_fields.dart';
import '../widgets/member_presentation.dart';
import '../widgets/plan_limit_dialog.dart';
import '../widgets/required_note.dart';
import '../widgets/role_picker_sheet.dart';

/// Planche 169 : invitation d'un collaborateur par e-mail.
class const InviteScreen({super.key}) extends StatefulWidget {
  @override
  State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState() extends State<InviteScreen> {
  late final InviteFormController _form = InviteFormController(
    () => {
      for (final member
          in context.read<TeamViewModel>().state.dataOrNull?.members ??
              const <TeamMember>[])
        member.email.toLowerCase(),
    },
  );
  bool _busy = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _pickRole() async {
    final role = await showRolePicker(context, current: _form.role);
    if (role != null) _form.pickRole(role);
  }

  Future<void> _send() async {
    if (_busy || !_form.validate()) return;
    final viewModel = context.read<TeamViewModel>();
    setState(() => _busy = true);
    final outcome = await guardedWrite<TeamMember>(
      context,
      () => viewModel.invite(_form.command()),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (outcome) {
      case GuardedDone():
        _form.reset();
        agToast(context, 'Invitation envoyée');
      case GuardedCancelled():
        break;
      case final GuardedRefused refusal:
        await _refused(refusal, viewModel);
    }
  }

  Future<void> _refused(GuardedRefused refusal, TeamViewModel viewModel) async {
    switch (refusal.code) {
      case 'plan_quota_reached':
        await showPlanLimitDialog(
          context,
          seatLimit: viewModel.state.dataOrNull?.seatLimit,
        );
      case 'already_member':
        _form.markAlreadyMember();
      default:
        if (refusal.fieldErrors.isNotEmpty) {
          _form.showServerErrors(refusal.fieldErrors);
        } else {
          agToast(context, refusal.message, warning: true);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roster = context.watch<TeamViewModel>().state.dataOrNull;
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) => AgPage(
        title: 'Inviter',
        dock: AgDock(
          primary: AgButton(
            label: 'Envoyer l’invitation',
            busy: _busy,
            onPressed: _send,
          ),
          note: _form.missing > 0 ? RequiredNote(missing: _form.missing) : null,
        ),
        children: [
          InviteExpressBar(form: _form, members: roster?.members ?? const []),
          const InfoBox(
            text:
                'Un e-mail d’invitation sera envoyé. Le collaborateur a 7 '
                'jours pour l’accepter et créer son accès.',
          ),
          AgFieldSet(
            children: [
              InviteEmailRow(
                form: _form,
                label: 'Adresse e-mail',
                placeholder: 'collaborateur@exemple.fr',
              ),
              InviteNameRow(form: _form),
              InviteRoleRow(form: _form, label: 'Rôle', onPick: _pickRole),
              InviteMessageRow(form: _form, counter: true),
            ],
          ),
          AgNote(
            icon: AgIcons.lock,
            text:
                'Périmètre : tous les biens. '
                '${roster == null ? '' : seatsUsedSentence(roster)}',
          ),
        ],
      ),
    );
  }
}
