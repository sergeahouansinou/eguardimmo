import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/reauth/reauth_service.dart';
import '../../../core/services/api_client.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../auth/models/app_user.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../services/account_service.dart';
import '../utils/profile_validation.dart';
import '../viewmodels/profile_edit_viewmodel.dart';
import '../widgets/planche_session_gate.dart';
import '../widgets/profile/avatar_sheet.dart';
import '../widgets/profile/email_code_sheet.dart';
import '../widgets/profile/identity_proof_sheet.dart';
import '../widgets/profile/pending_email_card.dart';
import '../widgets/profile/profile_avatar.dart';

/// Maquette 32 : « Éditer mon profil ».
class const ProfileEditScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Éditer mon profil',
      signedOutMessage: 'Connectez-vous pour modifier votre profil.',
      builder: (context, user) => ChangeNotifierProvider(
        create: (context) => ProfileEditViewModel(
          context.read<AccountService>(),
          context.read<SessionViewModel>(),
        ),
        child: _ProfileEditForm(user: user),
      ),
    );
  }
}

class const _ProfileEditForm({required final AppUser user})
    extends StatefulWidget {
  @override
  State<_ProfileEditForm> createState() => _ProfileEditFormState();
}

class _ProfileEditFormState() extends State<_ProfileEditForm> {
  late final _name = TextEditingController(text: widget.user.name);
  late final _phone = TextEditingController(text: widget.user.phone ?? '');
  late final _email = TextEditingController(text: widget.user.email);
  bool _tried = false;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  AppUser get _current => context.read<SessionViewModel>().user ?? widget.user;

  ProfileErrors get _errors => ProfileValidation.check(
    name: _name.text,
    phone: _phone.text,
    email: _email.text,
  );

  Future<GuardedOutcome> _plain(Future<AppUser> Function() action) =>
      guardedWrite<AppUser>(context, action);

  Future<GuardedOutcome> _protected(Future<AppUser> Function() action) =>
      guardedWrite<AppUser>(context, action, reauth: true);

  bool _needsProof(AppUser current) =>
      _phone.text.trim() != (current.phone ?? '') ||
      _email.text.trim().toLowerCase() != current.email.toLowerCase();

  Future<void> _save() async {
    setState(() => _tried = true);
    if (!_errors.isEmpty) return;
    final viewModel = context.read<ProfileEditViewModel>();
    if (viewModel.saving) return;
    final current = _current;
    if (_needsProof(current)) {
      final proven = await showIdentityProofSheet(
        context,
        service: ReauthService(api: context.read<ApiClient>()),
      );
      if (!proven || !mounted) return;
    }
    final result = await viewModel.save(
      current: current,
      name: _name.text,
      phone: _phone.text,
      email: _email.text,
      protect: _protected,
      plain: _plain,
    );
    if (!mounted) return;
    switch (result) {
      case ProfileSaved(:final emailRequested):
        setState(() {
          _failure = null;
          _tried = false;
          _email.text = _current.email;
        });
        showPlancheToast(
          context,
          emailRequested
              ? 'Profil enregistré. Un code de confirmation a été envoyé.'
              : 'Profil enregistré',
        );
      case ProfileSaveFailed(:final message):
        setState(() => _failure = message);
        showPlancheToast(context, message, warning: true);
      case ProfileSaveCancelled():
        break;
    }
  }

  Future<void> _cancelEmailChange() async {
    final result = await context.read<ProfileEditViewModel>().cancelEmailChange(
      current: _current,
      plain: _plain,
    );
    if (!mounted) return;
    switch (result) {
      case ProfileSaved():
        setState(() => _failure = null);
        showPlancheToast(context, 'Demande de changement d’e-mail annulée');
      case ProfileSaveFailed(:final message):
        setState(() => _failure = message);
        showPlancheToast(context, message, warning: true);
      case ProfileSaveCancelled():
        break;
    }
  }

  Future<void> _enterCode(String email) async {
    final viewModel = context.read<ProfileEditViewModel>();
    final confirmed = await showEmailCodeSheet(
      context,
      email: email,
      submit: (code) async =>
          switch (await viewModel.confirmEmail(code, _plain)) {
            ProfileSaved() => null,
            ProfileSaveFailed(:final message) => message,
            ProfileSaveCancelled() => null,
          },
    );
    if (!mounted || !confirmed) return;
    setState(() => _email.text = _current.email);
    showPlancheToast(context, 'Adresse e-mail modifiée');
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProfileEditViewModel>();
    final user = context.watch<SessionViewModel>().user ?? widget.user;
    final errors = _tried ? _errors : const ProfileErrors();
    final pending = viewModel.pendingEmail;
    final failure = _failure;
    return PlancheScaffold(
      title: 'Éditer mon profil',
      dock: PlancheDock(
        leading: [
          PlancheTextButton(
            label: 'Annuler',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
        primary: PlancheButton(
          label: 'Enregistrer',
          icon: PlancheIcons.checkmarkCircle,
          loading: viewModel.saving,
          onPressed: _save,
        ),
      ),
      children: [
        ProfileAvatar(
          name: _name.text.trim().isEmpty ? user.name : _name.text,
          avatarPath: user.avatarPath,
          onTap: () => showAvatarSheet(context, user: user),
        ),
        const Text(
          'Votre identité apparaît dans les messages, les baux et les quittances.',
          textAlign: TextAlign.center,
          style: PlancheText.t2,
        ),
        if (pending != null)
          PendingEmailCard(
            email: pending,
            onEnterCode: () => _enterCode(pending),
            onCancel: _cancelEmailChange,
          ),
        if (failure != null)
          PlancheNote(
            text: failure,
            icon: PlancheIcons.exclamationmarkTriangleFill,
            tone: PlancheTone.danger,
          ),
        PlancheFieldGroup(
          children: [
            PlancheField(
              label: 'Nom complet',
              placeholder: 'Prénom et nom',
              controller: _name,
              isRequired: true,
              icon: PlancheIcons.person,
              error: errors.name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
            PlancheField(
              label: 'Téléphone',
              placeholder: '+33 6 12 34 56 78',
              controller: _phone,
              icon: PlancheIcons.phone,
              error: errors.phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
            PlancheField(
              label: 'E-mail',
              placeholder: 'vous@exemple.fr',
              controller: _email,
              isRequired: true,
              icon: PlancheIcons.envelope,
              error: errors.email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
            ),
          ],
        ),
        const PlancheNote(
          text: 'Changer d’e-mail ou de téléphone demande votre mot de passe. Le nouvel e-mail doit être confirmé par code.',
          icon: PlancheIcons.infoCircle,
        ),
      ],
    );
  }
}
