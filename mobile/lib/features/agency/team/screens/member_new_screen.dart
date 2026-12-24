import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../org_ui/ag_badge.dart';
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
import '../widgets/access_sheet.dart';
import '../widgets/access_summary.dart';
import '../widgets/invite_express.dart';
import '../widgets/invite_fields.dart';
import '../widgets/member_avatar.dart';
import '../widgets/plan_limit_dialog.dart';
import '../widgets/required_note.dart';
import '../widgets/rights_gate.dart';
import '../widgets/role_picker_sheet.dart';
import '../widgets/role_presentation.dart';

/// Planche 167 : nouveau collaborateur en deux étapes (identité et rôle, puis
/// accès et invitation).
class const MemberNewScreen({super.key}) extends StatefulWidget {
  @override
  State<MemberNewScreen> createState() => _MemberNewScreenState();
}

class _MemberNewScreenState() extends State<MemberNewScreen> {
  late final InviteFormController _form = InviteFormController(
    () => {
      for (final member
          in context.read<TeamViewModel>().state.dataOrNull?.members ??
              const <TeamMember>[])
        member.email.toLowerCase(),
    },
  );
  int _step = 1;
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

  void _next() {
    if (_form.validateIdentity()) setState(() => _step = 2);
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
        agToast(context, 'Invitation envoyée');
        Navigator.of(context).maybePop();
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
        setState(() => _step = 1);
      default:
        if (refusal.fieldErrors.isNotEmpty) {
          _form.showServerErrors(refusal.fieldErrors);
          if (_form.hasIdentityServerError) setState(() => _step = 1);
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
        title: 'Nouveau collaborateur',
        dock: _step == 1
            ? AgDock(
                primary: AgButton(label: 'Continuer', onPressed: _next),
              )
            : AgDock(
                leading: [
                  AgTextButton(
                    label: 'Retour',
                    onPressed: () => setState(() => _step = 1),
                  ),
                ],
                note: _form.missing > 0
                    ? RequiredNote(missing: _form.missing)
                    : null,
                primary: AgButton(
                  label: 'Envoyer l’invitation',
                  busy: _busy,
                  onPressed: _send,
                ),
              ),
        children: [
          InviteExpressBar(form: _form, members: roster?.members ?? const []),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(
                _step == 1 ? 'Identité et rôle' : 'Accès et invitation',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AgC.accentDark,
                ),
              ),
              Text(
                'Étape $_step / 2',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AgC.muted,
                ),
              ),
            ],
          ),
          if (_step == 1) ..._identity() else ..._access(),
        ],
      ),
    );
  }

  List<Widget> _identity() => [
    AgFieldSet(
      children: [
        InviteNameRow(form: _form),
        InviteEmailRow(
          form: _form,
          label: 'E-mail professionnel',
          placeholder: 'email@exemple.fr',
        ),
        InviteRoleRow(
          form: _form,
          label: 'Rôle dans l’agence',
          onPick: _pickRole,
        ),
      ],
    ),
  ];

  List<Widget> _access() {
    final role = _form.role;
    return [
      Row(
        spacing: 12,
        children: [
          MemberAvatar(initials: _form.initials),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _form.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgText.title,
                ),
                Text(
                  _form.email.text.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgText.caption,
                ),
                if (role != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: AgBadge(label: role.label, tone: role.tone),
                  ),
              ],
            ),
          ),
        ],
      ),
      const AgSection(title: 'Accès'),
      RightsGate(
        builder: (context, matrix) => AgCard(
          gap: 0,
          children: [
            AgKv(
              label: 'Droits du rôle',
              value: role == null
                  ? '—'
                  : '${matrix.accessCount(role.wire)} accès sur ${matrix.total}',
            ),
            const AgKv(
              label: 'Périmètre',
              value: 'Tous les biens',
              ruled: false,
            ),
            if (role != null)
              AgTextButton(
                label: 'Personnaliser les accès',
                icon: customizeIcon,
                expanded: true,
                onPressed: () =>
                    showAccessSheet(context, matrix: matrix, role: role),
              ),
          ],
        ),
      ),
      AgFieldSet(children: [InviteMessageRow(form: _form)]),
      AgNote(
        text:
            'Un e-mail d’invitation est envoyé à ${_form.email.text.trim()}. '
            'Il reste valable 7 jours.',
      ),
    ];
  }
}
