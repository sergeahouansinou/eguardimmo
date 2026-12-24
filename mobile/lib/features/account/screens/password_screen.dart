import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';
import '../utils/password_validation.dart';
import '../viewmodels/security_viewmodel.dart';
import '../widgets/planche_session_gate.dart';
import '../widgets/proof/account_proof.dart';
import '../widgets/security/form_intro.dart';

/// Maquette 44 : « Mot de passe ».
class const PasswordScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Mot de passe',
      signedOutMessage: 'Connectez-vous pour changer votre mot de passe.',
      builder: (context, _) => const _PasswordView(),
    );
  }
}

class const _PasswordView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SecurityViewModel>();
    return PlancheScaffold(
      title: 'Mot de passe',
      body: PlancheLoadBody<SecuritySnapshot>(
        state: viewModel.state,
        onRetry: viewModel.load,
        emptyBuilder: (_) => const SizedBox.shrink(),
        builder: (context, snapshot) =>
            _PasswordForm(hasPassword: snapshot.overview.hasPassword),
      ),
    );
  }
}

class const _PasswordForm({required final bool hasPassword})
    extends StatefulWidget {
  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState() extends State<_PasswordForm> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirmation = TextEditingController();
  bool _revealed = false;
  bool _tried = false;
  bool _busy = false;
  String? _serverCurrent;
  String? _serverNext;
  String? _failure;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  PasswordErrors get _errors => PasswordValidation.check(
    requireCurrent: widget.hasPassword,
    current: _current.text,
    next: _next.text,
    confirmation: _confirmation.text,
  );

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _tried = true;
      _serverCurrent = null;
      _serverNext = null;
      _failure = null;
    });
    if (!_errors.isEmpty) return;
    final service = context.read<AccountService>();
    final current = widget.hasPassword ? _current.text : null;
    setState(() => _busy = true);
    final outcome = await AccountProof(service).run<bool>(context, () async {
      await service.changePassword(
        current: current,
        password: _next.text,
        confirmation: _confirmation.text,
      );
      return true;
    }, password: current);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (outcome) {
      case GuardedDone():
        _current.clear();
        _next.clear();
        _confirmation.clear();
        setState(() {
          _tried = false;
          _revealed = false;
        });
        showPlancheToast(
          context,
          'Mot de passe mis à jour. Les autres appareils sont déconnectés.',
        );
      case GuardedRefused(:final message, :final fieldErrors):
        setState(() {
          _serverCurrent =
              fieldErrors[AccountProof.passwordKey]?.firstOrNull ??
              fieldErrors['current_password']?.firstOrNull;
          _serverNext = fieldErrors['password']?.firstOrNull;
          if (_serverCurrent == null && _serverNext == null) _failure = message;
        });
        if (_failure != null) {
          showPlancheToast(context, _failure!, warning: true);
        }
      case GuardedCancelled():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final errors = _tried ? _errors : const PasswordErrors();
    final failure = _failure;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        PlancheLayout.edge,
        4,
        PlancheLayout.edge,
        PlancheScaffold.bottomSpace(context, hasDock: false),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PlancheLayout.gap,
        children: [
          FormIntro(
            icon: PlancheIcons.lockShield,
            title: widget.hasPassword
                ? 'Changer mon mot de passe'
                : 'Définir mon mot de passe',
            text: 'Choisissez un mot de passe unique, que vous n’utilisez nulle part ailleurs.',
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              PlancheFieldGroup(
                children: [
                  if (widget.hasPassword)
                    PlancheField(
                      label: 'Mot de passe actuel',
                      placeholder: 'Votre mot de passe actuel',
                      controller: _current,
                      isRequired: true,
                      obscure: true,
                      revealed: _revealed,
                      onToggleReveal: () =>
                          setState(() => _revealed = !_revealed),
                      error: errors.current ?? _serverCurrent,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() => _serverCurrent = null),
                    ),
                  PlancheField(
                    label: 'Nouveau mot de passe',
                    placeholder: 'Mot de passe',
                    controller: _next,
                    isRequired: true,
                    obscure: true,
                    revealed: _revealed,
                    showReveal: !widget.hasPassword,
                    onToggleReveal: () =>
                        setState(() => _revealed = !_revealed),
                    error: errors.next ?? _serverNext,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _serverNext = null),
                  ),
                  PlancheField(
                    label: 'Confirmer le nouveau mot de passe',
                    placeholder: 'Saisissez-le à nouveau',
                    controller: _confirmation,
                    isRequired: true,
                    obscure: true,
                    revealed: _revealed,
                    showReveal: false,
                    error: errors.confirmation,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _save(),
                  ),
                  if (errors.same case final message?)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(message, style: PlancheText.error),
                    ),
                ],
              ),
              if (failure != null)
                PlancheNote(
                  text: failure,
                  icon: PlancheIcons.exclamationmarkTriangleFill,
                  tone: PlancheTone.danger,
                ),
              PlancheButton(
                label: 'Mettre à jour le mot de passe',
                loading: _busy,
                expanded: true,
                onPressed: _save,
              ),
              Center(
                child: PlancheTextButton(
                  label: 'Mot de passe oublié ?',
                  onPressed: () =>
                      Navigator.of(context)
                          .pushNamed<Object?>(RouteName.forgotPassword),
                ),
              ),
            ],
          ),
          const PlancheNote(
            text: 'Après la mise à jour, vos autres appareils sont déconnectés et un e-mail de confirmation vous est envoyé.',
            icon: PlancheIcons.infoCircle,
          ),
        ],
      ),
    );
  }
}
