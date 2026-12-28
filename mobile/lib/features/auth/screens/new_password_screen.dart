import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../models/auth_validation.dart';
import '../models/password_rules.dart';
import '../viewmodels/reset_password_viewmodel.dart';
import '../widgets/auth_blocks.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_style.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_top_bar.dart';
import '../widgets/password_rules_list.dart';

class const NewPasswordScreen({super.key}) extends StatefulWidget {
  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState() extends State<NewPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _passwordError;
  String? _confirmError;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<ResetPasswordViewModel>().check());
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _toLogin() => unawaited(
    Navigator.pushNamedAndRemoveUntil<Object?>(
      context,
      RouteName.login,
      (route) => false,
    ),
  );

  void _toForgot() => unawaited(
    Navigator.pushNamedAndRemoveUntil<Object?>(
      context,
      RouteName.forgotPassword,
      (route) => false,
    ),
  );

  Future<void> _submit(ResetPasswordViewModel viewModel) async {
    final passwordError = AuthValidation.password(_password.text) != null
        ? 'Le mot de passe est requis.'
        : (PasswordRules.allMet(_password.text)
              ? null
              : 'Le mot de passe ne respecte pas les règles ci-dessous.');
    final confirmError = _confirm.text != _password.text
        ? 'La confirmation du mot de passe ne correspond pas.'
        : null;
    setState(() {
      _passwordError = passwordError;
      _confirmError = confirmError;
    });
    if (passwordError != null || confirmError != null) return;
    await viewModel.submit(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ResetPasswordViewModel>();
    return switch (viewModel.stage) {
      ResetStage.checking => AuthScaffold(
        header: AuthTopBar(onBack: _toLogin),
        centered: true,
        children: [
          Center(
            child: Semantics(
              label: 'Vérification du lien',
              child: CircularProgressIndicator(color: AuthColors.accent),
            ),
          ),
        ],
      ),
      ResetStage.expired => AuthScaffold(
        header: AuthTopBar(onBack: _toLogin),
        children: [
          AuthCenteredHeader(
            icon: AuthIcons.clockAlert,
            warning: true,
            topPadding: 24,
            title: 'Lien expiré',
            lines: const [
              AuthSubText(
                'Ce lien n’est plus valable. Demandez-en un nouveau.',
              ),
            ],
          ),
          AuthButton(label: 'Demander un nouveau lien', onPressed: _toForgot),
        ],
      ),
      ResetStage.done => AuthScaffold(
        header: const AuthTopBar(),
        children: [
          AuthCenteredHeader(
            icon: AuthIcons.checkCircle,
            topPadding: 24,
            title: 'Mot de passe modifié',
            lines: const [
              AuthSubText(
                'Vos autres appareils ont été déconnectés. Connectez-vous avec votre nouveau mot de passe.',
              ),
            ],
          ),
          AuthButton(label: 'Se connecter', onPressed: _toLogin),
        ],
      ),
      ResetStage.form => AuthScaffold(
        header: AuthTopBar(onBack: _toLogin),
        children: [
          const AuthTitleBlock(
            title: 'Nouveau mot de passe',
            subtitle: 'Choisissez un mot de passe que vous n’utilisez nulle part ailleurs.',
          ),
          AuthTextField(
            label: 'Nouveau mot de passe',
            placeholder: '${PasswordRules.minLength} caractères minimum',
            controller: _password,
            icon: AuthIcons.lock,
            password: true,
            errorText: _passwordError ?? viewModel.fieldError('password'),
            autocorrect: false,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() => _passwordError = null),
          ),
          PasswordRulesList(value: _password.text),
          AuthTextField(
            label: 'Confirmation',
            placeholder: 'Saisissez-le à nouveau',
            controller: _confirm,
            icon: AuthIcons.shieldLock,
            password: true,
            errorText: _confirmError,
            autocorrect: false,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_confirmError != null) setState(() => _confirmError = null);
            },
            onSubmitted: (_) => unawaited(_submit(viewModel)),
          ),
          if (viewModel.error != null) AuthAlert(message: viewModel.error!),
          if (viewModel.fieldError('email') != null)
            AuthAlert(message: viewModel.fieldError('email')!),
          AuthButton(
            label: 'Enregistrer',
            loading: viewModel.busy,
            onPressed: () => unawaited(_submit(viewModel)),
          ),
          Center(
            child: AuthTextButton(label: 'Connexion', onPressed: _toLogin),
          ),
        ],
      ),
    };
  }
}
