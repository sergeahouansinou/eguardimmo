import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/widgets/skeleton.dart';
import '../../../../auth/viewmodels/session_viewmodel.dart';
import '../../../../sebook/widgets/home/home_toast.dart';
import '../../../org_ui/ag_buttons.dart';
import '../../../org_ui/ag_dock.dart';
import '../../../org_ui/ag_fields.dart';
import '../../../org_ui/ag_overlays.dart';
import '../../../org_ui/ag_page.dart';
import '../../../org_ui/ag_reg.dart';
import '../../../org_ui/ag_style.dart';
import '../../models/organization_snapshot.dart';
import '../../viewmodels/organization_viewmodel.dart';
import '../viewmodels/ownership_transfer_viewmodel.dart';
import '../widgets/ag_state_block.dart';
import '../widgets/ag_warn_note.dart';
import '../widgets/transfer/transfer_agency_card.dart';
import '../widgets/transfer/transfer_pending_dock.dart';
import '../widgets/transfer/transfer_pending_panel.dart';
import '../widgets/transfer/transfer_rules.dart';

const _titleText = 'Transfert de propriété';
const _countLimit = 1000;

/// Planche 180 : transfert de la propriété de l'agence à un autre compte.
class const OwnershipTransferScreen({super.key}) extends StatelessWidget {
  static const ownerOnly =
      'Seul le titulaire de l’agence peut en transférer la propriété.';

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OrganizationViewModel>();
    final snapshot = viewModel.state.dataOrNull;
    if (snapshot == null) {
      return AgPage(
        title: _titleText,
        children: [
          AgStateBlock<OrganizationSnapshot>(
            state: viewModel.state,
            onRetry: viewModel.load,
            skeleton: SkeletonKind.detail,
          ),
        ],
      );
    }
    return _TransferBody(snapshot: snapshot);
  }
}

class const _TransferBody({required final OrganizationSnapshot snapshot})
    extends StatefulWidget {
  @override
  State<_TransferBody> createState() => _TransferBodyState();
}

class _TransferBodyState() extends State<_TransferBody> {
  final _email = TextEditingController();
  final _why = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  bool _tried = false;
  bool _revealed = false;

  @override
  void dispose() {
    _email.dispose();
    _why.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _ownEmail => context.read<SessionViewModel>().user?.email ?? '';

  String get _agencyName => widget.snapshot.organization.name;

  String? get _emailError =>
      TransferRules.email(_email.text, ownEmail: _ownEmail);

  String? get _nameError =>
      TransferRules.agencyName(_name.text, agencyName: _agencyName);

  String? get _passwordError => TransferRules.password(_password.text);

  Future<void> _send() async {
    final viewModel = context.read<OwnershipTransferViewModel>()
      ..clearFailure();
    setState(() => _tried = true);
    if (_emailError != null || _nameError != null || _passwordError != null) {
      return;
    }
    final confirmed = await showAgConfirm(
      context,
      title: 'Transférer la propriété ?',
      message:
          'L’invitation sera envoyée à ${TransferRules.normalize(_email.text)}. Une fois acceptée, vous ne serez plus propriétaire de « $_agencyName ».',
      confirmLabel: 'Envoyer l’invitation',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    viewModel.send();
    _password.clear();
    _report(viewModel);
  }

  void _report(OwnershipTransferViewModel viewModel) {
    final message = viewModel.failure;
    if (message == null) return;
    showHomeToast(
      context,
      message,
      warning: true,
      duration: const Duration(seconds: 6),
    );
  }

  void _resend() {
    final viewModel = context.read<OwnershipTransferViewModel>()..resend();
    _report(viewModel);
  }

  Future<void> _cancel() async {
    final viewModel = context.read<OwnershipTransferViewModel>();
    final confirmed = await showAgConfirm(
      context,
      title: 'Annuler le transfert ?',
      message: 'Le futur propriétaire ne pourra plus accepter l’invitation et vous resterez propriétaire.',
      confirmLabel: 'Annuler le transfert',
      cancelLabel: 'Non, conserver',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    viewModel.cancel();
    _report(viewModel);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OwnershipTransferViewModel>();
    final snapshot = widget.snapshot;
    final user = context.watch<SessionViewModel>().user;
    final organization = snapshot.organization;
    final pending = viewModel.pending;
    final isOwner = snapshot.role == 'owner';
    return AgPage(
      title: _titleText,
      dock: !isOwner
          ? null
          : pending == null
          ? AgDock(
              primary: AgButton(
                label: 'Envoyer l’invitation',
                onPressed: _send,
              ),
            )
          : TransferPendingDock(onResend: _resend, onCancel: _cancel),
      children: [
        TransferAgencyCard(
          organization: organization.id,
          name: organization.name,
          logoVersion: organization.logoVersion,
          ownerName: user?.name ?? '',
          ownerEmail: user?.email ?? '',
          pending: pending != null,
        ),
        if (viewModel.failure case final message?) AgWarnNote(message: message),
        if (!isOwner)
          const AgWarnNote(
            message: OwnershipTransferScreen.ownerOnly,
            icon: AgIcons.lock,
          )
        else if (pending != null)
          TransferPendingPanel(transfer: pending)
        else ...[
          const AgWarnNote(
            message: 'Le nouveau propriétaire dispose de 7 jours pour accepter. Après acceptation, vous restez administrateur mais n’êtes plus propriétaire. Action irréversible une fois acceptée.',
          ),
          AgCard(
            gap: 10,
            children: [
              const _CardTitle('Futur propriétaire'),
              AgFieldSet(
                children: [
                  AgFieldRow(
                    label: 'E-mail du nouveau propriétaire',
                    required: true,
                    error: _tried ? _emailError : null,
                    child: AgTextInput(
                      key: const ValueKey('transfer-email'),
                      controller: _email,
                      placeholder: 'owner@example.com',
                      semanticLabel: 'E-mail du nouveau propriétaire',
                      keyboardType: TextInputType.emailAddress,
                      invalid: _tried && _emailError != null,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  _ReasonField(
                    controller: _why,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ],
          ),
          AgCard(
            gap: 10,
            children: [
              const _CardTitle('Confirmation'),
              AgFieldSet(
                children: [
                  AgFieldRow(
                    label: 'Saisissez le nom de l’agence : $_agencyName',
                    required: true,
                    error: _tried ? _nameError : null,
                    child: AgTextInput(
                      key: const ValueKey('transfer-name'),
                      controller: _name,
                      placeholder: _agencyName,
                      semanticLabel: 'Nom de l’agence',
                      invalid: _tried && _nameError != null,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  AgFieldRow(
                    label: 'Mot de passe (confirmation)',
                    required: true,
                    error: _tried ? _passwordError : null,
                    child: AgTextInput(
                      key: const ValueKey('transfer-password'),
                      controller: _password,
                      placeholder: '••••••••',
                      semanticLabel: 'Mot de passe',
                      obscure: !_revealed,
                      invalid: _tried && _passwordError != null,
                      onChanged: (_) => setState(() {}),
                      suffix: AgIconButton(
                        icon: _revealed ? AgIcons.eyeOff : AgIcons.eye,
                        label: _revealed
                            ? 'Masquer le mot de passe'
                            : 'Afficher le mot de passe',
                        onPressed: () => setState(() => _revealed = !_revealed),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class const _CardTitle(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 11,
      height: 16 / 11,
      fontWeight: FontWeight.w600,
      color: AgC.muted,
    ),
  );
}

class const _ReasonField({
  required final TextEditingController controller,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Raison (optionnel)', style: AgText.label),
              ),
              Text(
                '${controller.text.length} / $_countLimit',
                style: AgText.tiny,
              ),
            ],
          ),
          AgTextInput(
            key: const ValueKey('transfer-why'),
            controller: controller,
            placeholder: 'Ex : départ à la retraite, cession…',
            semanticLabel: 'Raison du transfert',
            maxLength: _countLimit,
            maxLines: 4,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
